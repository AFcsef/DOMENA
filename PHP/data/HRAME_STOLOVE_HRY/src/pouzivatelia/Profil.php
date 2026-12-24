<?php
declare(strict_types=1);

namespace Hsh\Pouzivatelia;

use Hsh\Jadro\Db;
use Hsh\Jadro\DbChyba;
use Hsh\Jadro\Posta;
use Hsh\Jadro\Texty;

/** Zmeny vlastného účtu. Metódy vracajú null pri úspechu, inak text chyby. */
final class Profil
{
    public static function zmenMeno(int $id, string $meno): ?string
    {
        try {
            Db::zmena('sp_profil_zmen', [$id, $meno]);
        } catch (DbChyba $e) {
            return Texty::text($e->kod() === 'NEPLATNA_HODNOTA' ? 'profil.chyba_meno' : 'heslo.chyba_zmena_zlyhala');
        }
        return null;
    }

    public static function zmenEmail(int $id, string $heslo, string $email, string $kod, string $ip): ?string
    {
        $email = \strtolower(\trim($email));
        if (\strlen($email) > 190 || \filter_var($email, FILTER_VALIDATE_EMAIL) === false) {
            return Texty::text('pozvanky.chyba_email');
        }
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
        $token = Overenie::nahodnyToken();
        try {
            $vysledok = (int)(Db::zmena('sp_pouzivatelia_email_zmen_ziadost', [$id, $email, Overenie::hashTokenu($token), $krok])[0] ?? 0);
        } catch (DbChyba $e) {
            return $e->kod() === 'OVERENIE_2FA' ? self::zlyKod($id, $u['profil'], $ip) : Texty::text('heslo.chyba_zmena_zlyhala');
        }
        return Email::vybavZiadost($vysledok, $email, 'email.zmena_emailu.telo', $token, (string)$u['profil']['email'], 'email.zmena_emailu_oznam');
    }

    /** Vypnutie 2FA kódom z aplikácie alebo záložným kódom; či sa smie, rozhoduje databáza podľa rolí. */
    public static function vypni2fa(int $id, string $heslo, string $kod, string $ip): ?string
    {
        $u = Overenie::overSucasneHeslo($id, $heslo, $ip);
        if ($u['chyba'] !== null) {
            return $u['chyba'];
        }
        $krok = Cerstve2fa::krok($id, $kod);
        $zalozny = $krok === null ? Dvojfaktor::normalizujZalozny($kod) : null;
        if ($krok === null && $zalozny === null) {
            return self::zlyKod($id, $u['profil'], $ip);
        }
        try {
            Db::zmena('sp_dvojfaktor_vypni', [$id, $krok, $zalozny === null ? null : Dvojfaktor::hashZalozneho($zalozny)]);
        } catch (DbChyba $e) {
            return match ($e->kod()) {
                'DVOJFAKTOR_POVINNY' => Texty::text('nastavenie_2fa.chyba_povinne'),
                'OVERENIE_2FA' => self::zlyKod($id, $u['profil'], $ip),
                default => Texty::text('heslo.chyba_zmena_zlyhala'),
            };
        }
        Posta::posli((string)$u['profil']['email'], Texty::text('email.dvojfaktor_vypnuty.predmet'), Texty::text('email.dvojfaktor_vypnuty.telo'));
        Prihlasenia::potvrdZmenu($id);
        return null;
    }

    /**
     * Zmena telefónu, krok 1: heslo a terajší kód (z aplikácie alebo záložný). Po úspechu smie relácia 15 minút
     * prejsť sprievodcom s novým QR kódom; dovtedy platí pôvodný telefón.
     */
    public static function zmenTelefon(int $id, string $heslo, string $kod, string $ip): ?string
    {
        $u = Overenie::overSucasneHeslo($id, $heslo, $ip);
        if ($u['chyba'] !== null) {
            return $u['chyba'];
        }
        $krok = Cerstve2fa::krok($id, $kod);
        $zalozny = $krok === null ? Dvojfaktor::normalizujZalozny($kod) : null;
        if ($krok === null && $zalozny === null) {
            return self::zlyKod($id, $u['profil'], $ip);
        }
        try {
            Db::zmena('sp_dvojfaktor_zmen_over', [$id, $krok, $zalozny === null ? null : Dvojfaktor::hashZalozneho($zalozny)]);
        } catch (DbChyba $e) {
            return $e->kod() === 'OVERENIE_2FA' ? self::zlyKod($id, $u['profil'], $ip) : Texty::text('heslo.chyba_zmena_zlyhala');
        }
        unset($_SESSION['nastavenie_2fa']);
        $_SESSION['zmena_2fa'] = ['id' => $id, 'do' => \time() + 900];
        return null;
    }

    /** Či prihlásený práve prešiel krokom 1 zmeny telefónu. */
    public static function menitTelefon(int $id): bool
    {
        $z = $_SESSION['zmena_2fa'] ?? null;
        return \is_array($z) && ($z['id'] ?? null) === $id && (int)($z['do'] ?? 0) >= \time();
    }

    /** @param array<string,mixed> $profil */
    private static function zlyKod(int $id, array $profil, string $ip): string
    {
        Prihlasenie::zaznamenajZlyhanie($id, (string)$profil['prihlasovacie_meno'], $ip);
        return Texty::text('dvojfaktor.chyba_kod');
    }
}
