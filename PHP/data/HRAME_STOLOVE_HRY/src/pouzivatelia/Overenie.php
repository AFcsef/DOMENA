<?php
declare(strict_types=1);

namespace Hsh\Pouzivatelia;

use Hsh\Jadro\Db;
use Hsh\Jadro\DbChyba;
use Hsh\Jadro\Konfiguracia;
use Hsh\Jadro\Posta;
use Hsh\Jadro\Relacia;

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
    public static function zaregistruj(string $tokenPozvanky, string $meno, string $heslo, string $heslo2): ?string
    {
        $meno = \trim($meno);
        if (!self::formatTokenu($tokenPozvanky)) {
            return 'Pozvánka je neplatná alebo už bola použitá.';
        }
        if (\preg_match('/^[A-Za-z0-9._-]{3,50}$/', $meno) !== 1) {
            return 'Prihlasovacie meno má mať 3 až 50 znakov: písmená bez diakritiky, číslice, bodku, podčiarkovník alebo pomlčku.';
        }
        if ($heslo !== $heslo2) {
            return 'Heslá sa nezhodujú.';
        }
        $problem = Heslo::skontroluj($heslo, $meno);
        if ($problem !== null) {
            return $problem;
        }
        $overovaci = self::nahodnyToken();
        try {
            $id = (int)Db::transakcia(static function () use ($tokenPozvanky, $meno, $heslo, $overovaci): int {
                return (int)(Db::volaOut('sp_pozvanky_prijmi', [
                    self::hashTokenu($tokenPozvanky), $meno, Heslo::hashuj($heslo), self::hashTokenu($overovaci),
                ])[0] ?? 0);
            });
        } catch (DbChyba $e) {
            return match ($e->kod()) {
                'POUZIVATEL_EXISTUJE' => 'Toto prihlasovacie meno alebo e-mail už existuje. Zvoľte iné meno.',
                'NEPLATNE_MENO' => 'Prihlasovacie meno nie je platné.',
                default => 'Pozvánka je neplatná alebo už bola použitá.',
            };
        }
        $email = (string)(Db::vola('sp_pouzivatelia_vyber_podla_id', [$id, $id])[0]['email'] ?? '');
        if ($email !== '') {
            Posta::posli(
                $email,
                'Overte svoj e-mail',
                "Dobrý deň,\n\nvaša registrácia bola prijatá. Svoj e-mail overíte na tomto odkaze (platí 24 hodín):\n"
                . Posta::odkaz('overenie.php', $overovaci)
                . "\n\nAk ste sa neregistrovali, tento e-mail ignorujte.\n"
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
            Posta::posli($email, 'Overte svoj e-mail',
                "Dobrý deň,\n\nnový odkaz na overenie e-mailu (platí 24 hodín):\n" . Posta::odkaz('overenie.php', $token)
                . "\n\nAk ste o odkaz nežiadali, e-mail ignorujte.\n");
        } else {
            Posta::posli($email, 'Obnovenie hesla',
                "Dobrý deň,\n\nheslo obnovíte na tomto odkaze (platí 30 minút, použiť ho možno raz):\n" . Posta::odkaz('reset_hesla.php', $token)
                . "\n\nAk ste o obnovenie nežiadali, e-mail ignorujte, vaše heslo sa nezmenilo.\n");
        }
    }

    /** Nové heslo cez token z e-mailu. Null pri úspechu, inak text chyby. */
    public static function resetuj(string $token, string $heslo, string $heslo2): ?string
    {
        if (!self::formatTokenu($token)) {
            return 'Odkaz je neplatný alebo už vypršal.';
        }
        if ($heslo !== $heslo2) {
            return 'Heslá sa nezhodujú.';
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
            return 'Odkaz je neplatný alebo už vypršal.';
        }
        return null;
    }

    /** Zmena hesla prihláseným používateľom. Null pri úspechu, inak text chyby. */
    public static function zmenHeslo(int $id, string $stare, string $nove, string $nove2, string $ip): ?string
    {
        if ($nove !== $nove2) {
            return 'Nové heslá sa nezhodujú.';
        }
        $profil = Db::vola('sp_pouzivatelia_vyber_podla_id', [$id, $id])[0] ?? null;
        if (!\is_array($profil)) {
            return 'Zmenu sa nepodarilo vykonať.';
        }
        $meno = (string)$profil['prihlasovacie_meno'];
        $riadok = Db::vola('sp_pouzivatelia_vyber_podla_mena', [$meno])[0] ?? null;
        if (!\is_array($riadok) || $stare === '' || \strlen($stare) > 1024 || !Heslo::over($stare, (string)$riadok['heslo_hash'])) {
            // zlé súčasné heslo sa počíta do ochrany proti hádaniu hesla (aj pri ukradnutej relácii)
            try {
                Db::vola('sp_pouzivatelia_prihlasenie_zlyhalo', [$id, Prihlasenie::hashIp($ip), Prihlasenie::hashMena($meno)]);
            } catch (DbChyba) {
            }
            return 'Súčasné heslo nie je správne.';
        }
        $problem = Heslo::skontroluj($nove, $meno, (string)$profil['email']);
        if ($problem !== null) {
            return $problem;
        }
        if (Heslo::over($nove, (string)$riadok['heslo_hash'])) {
            return 'Nové heslo musí byť iné ako súčasné.';
        }
        try {
            Db::vola('sp_pouzivatelia_heslo_zmen', [$id, Heslo::hashuj($nove)]);
        } catch (DbChyba) {
            return 'Zmenu sa nepodarilo vykonať.';
        }
        Relacia::prihlas($id); // táto relácia ostane platná, ostatné zariadenia sa odhlásia
        return null;
    }
}
