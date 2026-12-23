<?php
declare(strict_types=1);

namespace Hsh\Pouzivatelia;

use Hsh\Jadro\Db;
use Hsh\Jadro\DbChyba;
use Hsh\Jadro\Posta;
use Hsh\Jadro\Texty;

/**
 * Zmena e-mailu správcom a záložný e-mail. Práva, 2FA a obsadenosť adries stráži databáza.
 * Metódy vracajú null pri úspechu, inak text chyby.
 */
final class Email
{
    private static function uprav(string $email): ?string
    {
        $email = \strtolower(\trim($email));
        return \strlen($email) > 190 || \filter_var($email, FILTER_VALIDATE_EMAIL) === false ? null : $email;
    }

    /** Záložná adresa prihláseného (prázdny reťazec = žiadna). */
    public static function zalozny(int $id): string
    {
        return (string)(Db::vola('sp_zalozny_email_nacitaj', [$id])[0]['email'] ?? '');
    }

    /** Správca zadá inému používateľovi novú adresu; platí až po jeho potvrdení z odkazu. */
    public static function zmenSpravcom(int $idSpravcu, int $idPouz, string $email, string $kod): ?string
    {
        $email = self::uprav($email);
        if ($email === null) {
            return Texty::text('pozvanky.chyba_email');
        }
        $profil = Db::vola('sp_pouzivatelia_vyber_podla_id', [$idSpravcu, $idPouz])[0] ?? null;
        $token = Overenie::nahodnyToken();
        try {
            $krok = Cerstve2fa::krok($idSpravcu, $kod);
            Db::zmena('sp_pouzivatelia_email_zmen_spravca', [$idSpravcu, $idPouz, $email, Overenie::hashTokenu($token), $krok]);
        } catch (DbChyba $e) {
            return Texty::text(match ($e->kod()) {
                'PRISTUP_ZAMIETNUTY' => 'jadro.chyba.bez_opravnenia_sprava',
                'VLASTNA_ZMENA' => 'jadro.chyba.bez_opravnenia_sprava',
                'POUZIVATEL_NEEXISTUJE' => 'detail.chyba_pouzivatel',
                'DVOJFAKTOR_POTREBNY' => 'role.chyba_2fa_potrebne',
                'OVERENIE_2FA' => 'nastavenie_2fa.chyba_kod',
                'EMAIL_OBSADENY' => 'detail.chyba_email_obsadeny',
                'EMAIL_LIMIT' => 'detail.chyba_email_limit',
                default => 'jadro.chyba.server_sprava',
            });
        }
        Posta::posli($email, Texty::text('email.overenie_emailu.predmet'), Texty::text('email.zmena_emailu_spravca.telo', ['odkaz' => Posta::odkaz('overenie.php', $token)]));
        $oznam = [(string)($profil['email'] ?? '')];
        foreach (\array_filter($oznam) as $komu) {
            Posta::posli($komu, Texty::text('email.zmena_emailu_oznam.predmet'), Texty::text('email.zmena_emailu_spravca_oznam.telo'));
        }
        return null;
    }

    /** Žiadosť o záložnú adresu (heslo a pri zapnutej 2FA aj kód z aplikácie). */
    public static function pridajZalozny(int $id, string $heslo, string $email, string $kod, string $ip): ?string
    {
        $email = self::uprav($email);
        if ($email === null) {
            return Texty::text('pozvanky.chyba_email');
        }
        $u = Overenie::overSucasneHeslo($id, $heslo, $ip);
        if ($u['chyba'] !== null) {
            return $u['chyba'];
        }
        if ($email === \strtolower((string)$u['profil']['email'])) {
            return Texty::text('profil.chyba_zalozny_rovnaky');
        }
        $krok = null;
        if ((int)$u['profil']['dvojfaktor_zapnuty'] === 1) {
            $krok = Cerstve2fa::krok($id, $kod);
            if ($krok === null) {
                return self::zlyKod($id, $u['profil'], $ip);
            }
        }
        $token = Overenie::nahodnyToken();
        try {
            $vytvorene = (int)(Db::zmena('sp_zalozny_email_ziadost', [$id, $email, Overenie::hashTokenu($token), $krok])[0] ?? 0) === 1;
        } catch (DbChyba $e) {
            return $e->kod() === 'OVERENIE_2FA' ? self::zlyKod($id, $u['profil'], $ip) : Texty::text('heslo.chyba_zmena_zlyhala');
        }
        // obsadená adresa alebo limit: navonok rovnaká odpoveď
        if ($vytvorene) {
            Posta::posli($email, Texty::text('email.overenie_emailu.predmet'), Texty::text('email.zalozny_email.telo', ['odkaz' => Posta::odkaz('overenie.php', $token)]));
            Posta::posli((string)$u['profil']['email'], Texty::text('email.zalozny_email_oznam.predmet'), Texty::text('email.zalozny_email_oznam.telo'));
        }
        return null;
    }

    public static function odstranZalozny(int $id, string $heslo, string $kod, string $ip): ?string
    {
        $u = Overenie::overSucasneHeslo($id, $heslo, $ip);
        if ($u['chyba'] !== null) {
            return $u['chyba'];
        }
        $krok = null;
        if ((int)$u['profil']['dvojfaktor_zapnuty'] === 1) {
            $krok = Cerstve2fa::krok($id, $kod);
            if ($krok === null) {
                return self::zlyKod($id, $u['profil'], $ip);
            }
        }
        try {
            Db::zmena('sp_zalozny_email_odstran', [$id, $krok]);
        } catch (DbChyba $e) {
            return $e->kod() === 'OVERENIE_2FA' ? self::zlyKod($id, $u['profil'], $ip) : Texty::text('heslo.chyba_zmena_zlyhala');
        }
        Posta::posli((string)$u['profil']['email'], Texty::text('email.zalozny_email_oznam.predmet'), Texty::text('email.zalozny_email_oznam.telo'));
        return null;
    }

    /** @param array<string,mixed> $profil */
    private static function zlyKod(int $id, array $profil, string $ip): string
    {
        Prihlasenie::zaznamenajZlyhanie($id, (string)$profil['prihlasovacie_meno'], $ip);
        return Texty::text('dvojfaktor.chyba_kod');
    }
}
