<?php
declare(strict_types=1);

namespace Hsh\Pouzivatelia;

use Hsh\Jadro\Db;
use Hsh\Jadro\DbChyba;
use Hsh\Jadro\Konfiguracia;
use Hsh\Jadro\Posta;
use Hsh\Jadro\Relacia;
use Hsh\Jadro\Texty;

/**
 * Registrácia z pozvánky, overenie e-mailu, nový odkaz, zabudnuté a zmena hesla.
 * Tokeny sa generujú náhodne (32 bajtov), v odkaze ide token a v databáze je len jeho HMAC hash.
 * Všetko ide cez uložené procedúry. Odpovede pri žiadosti o odkaz sú vždy rovnaké.
 */
final class Overenie
{
    public static function nahodnyToken(): string
    {
        return \bin2hex(\random_bytes(32));
    }

    public static function formatTokenu(string $token): bool
    {
        return \preg_match('/^[0-9a-f]{64}$/', $token) === 1;
    }

    public static function hashTokenu(string $token): string
    {
        $kluc = \base64_decode((string)Konfiguracia::daj('kluce.hmac'), true);
        if ($kluc === false || \strlen($kluc) < 32) {
            throw new \RuntimeException('Neplatny HMAC kluc');
        }
        return \hash_hmac('sha256', 'token|' . $token, $kluc);
    }

    /**
     * Registrácia z pozvánky. Vráti null pri úspechu, inak text chyby pre používateľa.
     */
    public static function zaregistruj(string $tokenPozvanky, string $meno, string $heslo, string $heslo2, string $ip, bool $chce2fa): ?string
    {
        $meno = \trim($meno);
        if (!self::formatTokenu($tokenPozvanky)) {
            return Texty::text('registracia.chyba_pozvanka');
        }
        if (\preg_match('/^[A-Za-z0-9._-]{3,50}$/', $meno) !== 1) {
            return Texty::text('registracia.chyba_meno_format');
        }
        // najprv pozvánka a obsadenosť (lacné), až potom heslo; bez platnej pozvánky sa o účtoch nič neprezradí
        try {
            $volne = Db::vola('sp_registracia_over', [self::hashTokenu($tokenPozvanky), $meno])[0] ?? [];
        } catch (DbChyba) {
            Prihlasenie::zaznamenajPokus($ip, $meno);
            return Texty::text('registracia.chyba_pozvanka');
        }
        if ((int)($volne['email_volny'] ?? 0) !== 1) {
            return Texty::text('registracia.chyba_email_existuje');
        }
        if ((int)($volne['meno_volne'] ?? 0) !== 1) {
            Prihlasenie::zaznamenajPokus($ip, $meno); // brzda proti skúšaniu mien
            return Texty::text('registracia.chyba_meno_obsadene');
        }
        if ($heslo !== $heslo2) {
            return Texty::text('heslo.chyba_nezhoduju');
        }
        $problem = Heslo::skontroluj($heslo, $meno);
        if ($problem !== null) {
            return $problem;
        }
        $overovaci = self::nahodnyToken();
        try {
            $id = (int)Db::transakcia(static function () use ($tokenPozvanky, $meno, $heslo, $overovaci, $chce2fa): int {
                return (int)(Db::volaOut('sp_pozvanky_prijmi', [
                    self::hashTokenu($tokenPozvanky), $meno, Heslo::hashuj($heslo), self::hashTokenu($overovaci), $chce2fa ? 1 : 0,
                ])[0] ?? 0);
            });
        } catch (DbChyba $e) {
            if ($e->kod() === 'POZVANKA_NEPLATNA') {
                Prihlasenie::zaznamenajPokus($ip, $meno);
            }
            return match ($e->kod()) {
                'POUZIVATEL_EXISTUJE' => Texty::text('registracia.chyba_pouzivatel_existuje'),
                'NEPLATNE_MENO' => Texty::text('registracia.chyba_meno_neplatne'),
                default => Texty::text('registracia.chyba_pozvanka'),
            };
        }
        $email = (string)(Db::vola('sp_pouzivatelia_vyber_podla_id', [$id, $id])[0]['email'] ?? '');
        if ($email !== '') {
            Posta::posli(
                $email,
                Texty::text('email.overenie_emailu.predmet'),
                Texty::text('email.registracia.telo', ['odkaz' => Posta::odkaz('overenie.php', $overovaci)])
            );
        }
        return null;
    }

    /** Overí token z e-mailu (registrácia, zmena e-mailu). True pri úspechu. */
    public static function potvrd(string $token): bool
    {
        if (!self::formatTokenu($token)) {
            return false;
        }
        try {
            Db::transakcia(static function () use ($token): void {
                Db::volaOut('sp_overovacie_tokeny_over', [self::hashTokenu($token)]);
            });
            return true;
        } catch (DbChyba) {
            return false;
        }
    }

    /**
     * Žiadosť o nový odkaz (ucel 'registracia') alebo reset hesla (ucel 'reset_hesla').
     * Nič nevracia: odpoveď pre používateľa je vždy rovnaká, nech e-mail existuje alebo nie.
     */
    public static function posliOdkaz(string $email, string $ucel): void
    {
        $email = \strtolower(\trim($email));
        if (!\in_array($ucel, ['registracia', 'reset_hesla'], true) || \strlen($email) > 190
            || \filter_var($email, FILTER_VALIDATE_EMAIL) === false) {
            return;
        }
        $token = self::nahodnyToken();
        try {
            $id = Db::volaOut('sp_overovacie_tokeny_poziadaj', [$email, $ucel, self::hashTokenu($token)])[0] ?? null;
        } catch (DbChyba) {
            return;
        }
        if ($id === null) {
            return;
        }
        if ($ucel === 'registracia') {
            Posta::posli($email, Texty::text('email.overenie_emailu.predmet'), Texty::text('email.novy_odkaz.telo', ['odkaz' => Posta::odkaz('overenie.php', $token)]));
        } else {
            Posta::posli($email, Texty::text('email.reset_hesla.predmet'), Texty::text('email.reset_hesla.telo', ['odkaz' => Posta::odkaz('reset_hesla.php', $token)]));
        }
    }

    /** Nové heslo cez token z e-mailu. Null pri úspechu, inak text chyby. */
    public static function resetuj(string $token, string $heslo, string $heslo2, string $ip): ?string
    {
        if (!self::formatTokenu($token)) {
            return Texty::text('overenie.chyba_odkaz');
        }
        if ($heslo !== $heslo2) {
            return Texty::text('heslo.chyba_nezhoduju');
        }
        $problem = Heslo::skontroluj($heslo);
        if ($problem !== null) {
            return $problem;
        }
        try {
            Db::transakcia(static function () use ($token, $heslo): void {
                Db::vola('sp_pouzivatelia_heslo_reset', [self::hashTokenu($token), Heslo::hashuj($heslo)]);
            });
        } catch (DbChyba) {
            Prihlasenie::zaznamenajPokus($ip, '');
            return Texty::text('overenie.chyba_odkaz');
        }
        return null;
    }

    /**
     * Overí súčasné heslo prihláseného používateľa pred citlivou zmenou účtu.
     * @return array{chyba:?string,profil:array<string,mixed>,hash:string}
     */
    public static function overSucasneHeslo(int $id, string $heslo, string $ip): array
    {
        $zle = static fn(string $kluc): array => ['chyba' => Texty::text($kluc), 'profil' => [], 'hash' => ''];
        $profil = Db::vola('sp_pouzivatelia_vyber_podla_id', [$id, $id])[0] ?? null;
        if (!\is_array($profil)) {
            return $zle('heslo.chyba_zmena_zlyhala');
        }
        $meno = (string)$profil['prihlasovacie_meno'];
        $riadok = Db::vola('sp_pouzivatelia_vyber_podla_mena', [$meno])[0] ?? null;
        if (\is_array($riadok) && $riadok['zamknuty_do'] !== null && \strtotime((string)$riadok['zamknuty_do']) > \time()) {
            return $zle('jadro.chyba.prilis_pokusov'); // zamknutý účet: ani v prihlásenej relácii sa heslo neskúša ďalej
        }
        if (!\is_array($riadok) || $heslo === '' || \strlen($heslo) > 1024 || !Heslo::over($heslo, (string)$riadok['heslo_hash'])) {
            // zlé heslo sa počíta do ochrany proti hádaniu (aj pri ukradnutej relácii)
            Prihlasenie::zaznamenajZlyhanie($id, $meno, $ip);
            return $zle('heslo.chyba_sucasne');
        }
        return ['chyba' => null, 'profil' => $profil, 'hash' => (string)$riadok['heslo_hash']];
    }

    /** Zmena hesla prihláseným používateľom. Null pri úspechu, inak text chyby. */
    public static function zmenHeslo(int $id, string $stare, string $nove, string $nove2, string $ip): ?string
    {
        if ($nove !== $nove2) {
            return Texty::text('heslo.chyba_nove_nezhoduju');
        }
        $u = self::overSucasneHeslo($id, $stare, $ip);
        if ($u['chyba'] !== null) {
            return $u['chyba'];
        }
        $email = (string)$u['profil']['email'];
        $problem = Heslo::skontroluj($nove, (string)$u['profil']['prihlasovacie_meno'], $email);
        if ($problem !== null) {
            return $problem;
        }
        if (Heslo::over($nove, $u['hash'])) {
            return Texty::text('heslo.chyba_nove_ine');
        }
        try {
            Db::zmena('sp_pouzivatelia_heslo_zmen', [$id, Heslo::hashuj($nove)]);
        } catch (DbChyba) {
            return Texty::text('heslo.chyba_zmena_zlyhala');
        }
        Posta::posli($email, Texty::text('email.heslo_zmenene.predmet'), Texty::text('email.heslo_zmenene.telo'));
        Relacia::prihlas($id); // táto relácia ostane platná, ostatné zariadenia sa odhlásia
        Prihlasenia::potvrdZmenu($id);
        return null;
    }
}