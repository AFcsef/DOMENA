<?php
declare(strict_types=1);

namespace Hsh\Jadro;

/**
 * Konfigurácia sa číta zo súboru mimo verejného priečinka (na serveri /conf/HRAME_STOLOVE_HRY/konfiguracia.php).
 * Hodnoty sa nikdy nevypisujú ani neukladajú do logov.
 */
final class Konfiguracia
{
    private static ?array $hodnoty = null;

    public static function cesta(): string
    {
        $env = \getenv('HRAME_KONFIGURACIA');
        if (\is_string($env) && $env !== '') {
            return $env;
        }
        return \dirname(HSH_DATA, 2) . '/conf/HRAME_STOLOVE_HRY/konfiguracia.php';
    }

    public static function nacitaj(): array
    {
        if (self::$hodnoty === null) {
            $cesta = self::cesta();
            if (!\is_file($cesta)) {
                throw new \RuntimeException('Konfiguracia chyba');
            }
            $data = require $cesta;
            if (!\is_array($data)) {
                throw new \RuntimeException('Konfiguracia je neplatna');
            }
            self::$hodnoty = $data;
        }
        return self::$hodnoty;
    }

    /** Hodnota podľa cesty typu "db.host". Chýbajúci kľúč je chyba, nie ticho prázdna hodnota. */
    public static function daj(string $kluc): mixed
    {
        $cur = self::nacitaj();
        foreach (\explode('.', $kluc) as $cast) {
            if (!\is_array($cur) || !\array_key_exists($cast, $cur)) {
                throw new \RuntimeException('Chyba konfiguracny kluc');
            }
            $cur = $cur[$cast];
        }
        return $cur;
    }

    /** Spojenie len z lokálnej slučky môže bežať bez HTTPS (lokálny vývoj). */
    public static function lokalnyVyvoj(): bool
    {
        $ip = $_SERVER['REMOTE_ADDR'] ?? '';
        return ($ip === '127.0.0.1' || $ip === '::1') && ((bool)(self::nacitaj()['vyvoj_bez_https'] ?? false));
    }
}
