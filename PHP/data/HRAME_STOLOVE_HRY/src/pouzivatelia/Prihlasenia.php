<?php
declare(strict_types=1);

namespace Hsh\Pouzivatelia;

use Hsh\Jadro\Db;
use Hsh\Jadro\DbChyba;
use Hsh\Jadro\Hlavicky;
use Hsh\Jadro\Konfiguracia;
use Hsh\Jadro\Relacia;

/**
 * Evidencia prihlásení (zariadení) a „Zostať prihlásený". V cookie je náhodný token, v databáze len jeho hash.
 * Platnosť určujú procedúry; token sa pri každom obnovení vymení. Odhlásenie, zmena hesla či dvojfaktora
 * a deaktivácia trvalé prihlásenie zneplatnia.
 */
final class Prihlasenia
{
    private static function nazovCookie(): string
    {
        return Hlavicky::jeHttps() ? '__Host-hsh_trvale' : 'hsh_trvale';
    }

    private static function novyToken(): string
    {
        return \rtrim(\strtr(\base64_encode(\random_bytes(32)), '+/', '-_'), '=');
    }

    private static function hashTokenu(string $token): string
    {
        $kluc = \base64_decode((string)Konfiguracia::daj('kluce.hmac'), true);
        if ($kluc === false || \strlen($kluc) < 32) {
            throw new \RuntimeException('Neplatny HMAC kluc');
        }
        return \hash_hmac('sha256', 'prihlasenie|' . $token, $kluc);
    }

    private static function cookie(string $token, int $do): void
    {
        \setcookie(self::nazovCookie(), $token, [
            'expires'  => $do,
            'path'     => '/',
            'domain'   => '',
            'secure'   => Hlavicky::jeHttps(),
            'httponly' => true,
            'samesite' => 'Strict',
        ]);
    }

    /** Krátky popis zariadenia z hlavičky prehliadača: „systém – prehliadač". */
    private static function popis(string $userAgent): string
    {
        $najdi = static function (array $vzory) use ($userAgent): string {
            foreach ($vzory as $cast => $nazov) {
                if (\stripos($userAgent, $cast) !== false) {
                    return $nazov;
                }
            }
            return '';
        };
        $system = $najdi(['iPhone' => 'iPhone', 'iPad' => 'iPad', 'Android' => 'Android', 'Windows' => 'Windows', 'Mac OS' => 'Mac', 'Linux' => 'Linux']);
        $prehliadac = $najdi(['Edg' => 'Edge', 'OPR/' => 'Opera', 'SamsungBrowser' => 'Samsung Internet', 'Firefox' => 'Firefox', 'FxiOS' => 'Firefox', 'CriOS' => 'Chrome', 'Chrome' => 'Chrome', 'Safari' => 'Safari']);
        return \implode(' – ', \array_filter([$system, $prehliadac]));
    }

    /** Po dokončenom prihlásení. Chyba zápisu nesmie zablokovať prihlásenie. */
    public static function zaznamenaj(int $id, string $userAgent, bool $trvale): void
    {
        $token = self::novyToken();
        try {
            $r = Db::vola('sp_prihlasenie_pridaj', [$id, self::hashTokenu($token), self::popis($userAgent), $trvale ? 1 : 0])[0] ?? null;
        } catch (DbChyba) {
            return;
        }
        if (\is_array($r)) {
            $_SESSION['prihlasenie'] = (int)$r['id_zaznamu'];
            $_SESSION['trvale'] = $trvale;
            if ($trvale) {
                self::cookie($token, (int)$r['platne_do']);
            }
        }
    }

    /** Bez prihlásenej relácie: ak má prehliadač platný token, prihlási používateľa znova. */
    public static function obnov(): void
    {
        $token = $_COOKIE[self::nazovCookie()] ?? null;
        if (!\is_string($token) || \preg_match('/^[A-Za-z0-9_-]{43}$/', $token) !== 1) {
            return;
        }
        $novy = self::novyToken();
        try {
            $r = Db::vola('sp_prihlasenie_obnov', [self::hashTokenu($token), self::hashTokenu($novy)])[0] ?? null;
        } catch (DbChyba) {
            return;
        }
        if (!\is_array($r)) {
            self::cookie('', \time() - 3600);
            return;
        }
        Relacia::prihlas((int)$r['id_pouzivatelia']);
        $_SESSION['prihlasenie'] = (int)$r['id_zaznamu'];
        $_SESSION['trvale'] = true;
        // pri súbežnej požiadavke token nevymenila táto, cookie preto neprepisuje
        if ((int)$r['vymeneny'] === 1) {
            self::cookie($novy, (int)$r['platne_do']);
        }
    }

    /** Platí ešte prihlásenie tejto relácie? (odhlásenie z iného zariadenia, deaktivácia, uplynutie doby) */
    public static function platne(int $zaznam, int $id): bool
    {
        try {
            return (int)(Db::vola('sp_prihlasenie_platne', [$zaznam, $id])[0]['platne_do'] ?? 0) > \time();
        } catch (DbChyba) {
            return false;
        }
    }

    private static function aktualne(): ?int
    {
        return \is_int($_SESSION['prihlasenie'] ?? null) ? $_SESSION['prihlasenie'] : null;
    }

    /** @return list<array<string,mixed>> */
    public static function zoznam(int $id): array
    {
        try {
            return Db::vola('sp_prihlasenia_zoznam', [$id, self::aktualne()]);
        } catch (DbChyba) {
            return [];
        }
    }

    /** Zoznam na upozornenie „prihlásený aj inde“: len ak pribudlo prihlásenie, ktoré používateľ ešte neponechal. */
    public static function nove(int $id): array
    {
        $zoznam = self::zoznam($id);
        $cudzie = \array_column(\array_filter($zoznam, static fn(array $z): bool => (int)$z['aktualne'] !== 1), 'id');
        return \array_diff($cudzie, $_SESSION['inde_videne'] ?? []) === [] ? [] : $zoznam;
    }

    public static function ponechaj(int $id): void
    {
        $_SESSION['inde_videne'] = \array_column(self::zoznam($id), 'id');
    }

    public static function zrusOstatne(int $id): bool
    {
        $zaznam = self::aktualne();
        if ($zaznam === null) {
            return false;
        }
        try {
            Db::vola('sp_prihlasenia_zrus_ostatne', [$id, $zaznam]);
        } catch (DbChyba) {
            return false;
        }
        return true;
    }

    /** Po vlastnej zmene hesla alebo dvojfaktora ostane toto zariadenie prihlásené. */
    public static function potvrdZmenu(int $id): void
    {
        $zaznam = self::aktualne();
        if ($zaznam !== null) {
            try {
                Db::vola('sp_prihlasenie_otlacok', [$zaznam, $id]);
            } catch (DbChyba) {
            }
        }
    }

    /** Pri odhlásení: zruší prihlásenie tohto zariadenia a zmaže cookie. */
    public static function zrusToto(): void
    {
        $id = Relacia::id();
        $zaznam = self::aktualne();
        if ($id !== null && $zaznam !== null) {
            try {
                Db::vola('sp_prihlasenie_zrus', [$zaznam, $id]);
            } catch (DbChyba) {
            }
        }
        if (isset($_COOKIE[self::nazovCookie()])) {
            self::cookie('', \time() - 3600);
        }
    }
}
