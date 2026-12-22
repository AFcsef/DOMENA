<?php
declare(strict_types=1);

namespace Hsh\Pouzivatelia;

use Hsh\Jadro\Db;
use Hsh\Jadro\DbChyba;
use Hsh\Jadro\Hlavicky;
use Hsh\Jadro\Konfiguracia;

/**
 * „Zapamätať toto zariadenie": po správnom kóde 2FA sa do cookie uloží náhodný token, v databáze je len jeho hash.
 * Platnosť určuje databáza (nastavenia: bežný používateľ 30 dní, administrátor 7 dní). Zmena hesla, vypnutie 2FA,
 * deaktivácia účtu aj ručné zrušenie zariadenie zneplatnia. Citlivé akcie vyžadujú čerstvý kód aj tak.
 */
final class ZapamatanieZariadenia
{
    private const MAX_DNI_COOKIE = 30;

    private static function nazovCookie(): string
    {
        return Hlavicky::jeHttps() ? '__Host-hsh_2fa' : 'hsh_2fa';
    }

    public static function hashTokenu(string $token): string
    {
        $kluc = \base64_decode((string)Konfiguracia::daj('kluce.hmac'), true);
        if ($kluc === false || \strlen($kluc) < 32) {
            throw new \RuntimeException('Neplatny HMAC kluc');
        }
        return \hash_hmac('sha256', 'zariadenie|' . $token, $kluc);
    }

    /** Je toto zariadenie pre daného používateľa zapamätané a platné? */
    public static function jePlatne(int $id): bool
    {
        $token = $_COOKIE[self::nazovCookie()] ?? null;
        if (!\is_string($token) || \preg_match('/^[A-Za-z0-9_-]{43}$/', $token) !== 1) {
            return false;
        }
        try {
            return (int)(Db::volaOut('sp_dovercive_zariadenie_over', [$id, self::hashTokenu($token)])[0] ?? 0) === 1;
        } catch (DbChyba) {
            return false; // pri chybe sa 2FA pýta (bezpečnejšia možnosť)
        }
    }

    /** Zapamätá zariadenie po úspešnom overení 2FA. Chyba zápisu nesmie zablokovať prihlásenie. */
    public static function zapamataj(int $id, string $userAgent): void
    {
        $token = \rtrim(\strtr(\base64_encode(\random_bytes(32)), '+/', '-_'), '=');
        $popis = \mb_substr(\preg_replace('/[^\p{L}\p{N} ._()\/;,-]/u', '', $userAgent) ?? '', 0, 80);
        try {
            Db::vola('sp_dovercive_zariadenie_pridaj', [$id, self::hashTokenu($token), $popis]);
        } catch (DbChyba) {
            return;
        }
        \setcookie(self::nazovCookie(), $token, [
            'expires'  => \time() + self::MAX_DNI_COOKIE * 86400,
            'path'     => '/',
            'domain'   => '',
            'secure'   => Hlavicky::jeHttps(),
            'httponly' => true,
            'samesite' => 'Strict',
        ]);
    }

    /** Zruší všetky zapamätané zariadenia používateľa a zmaže cookie na tomto zariadení. */
    public static function zrusVsetky(int $id): void
    {
        Db::vola('sp_dovercive_zariadenia_zrus', [$id]);
        \setcookie(self::nazovCookie(), '', [
            'expires'  => \time() - 3600,
            'path'     => '/',
            'domain'   => '',
            'secure'   => Hlavicky::jeHttps(),
            'httponly' => true,
            'samesite' => 'Strict',
        ]);
    }
}
