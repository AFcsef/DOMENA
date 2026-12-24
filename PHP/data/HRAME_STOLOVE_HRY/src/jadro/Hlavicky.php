<?php
declare(strict_types=1);

namespace Hsh\Jadro;

/** Bezpečnostné hlavičky odpovede. */
final class Hlavicky
{
    public static function posli(bool $ajaxNaTentoWeb = false): void
    {
        if (\headers_sent()) {
            return;
        }
        \header_remove('X-Powered-By');
        \header("Content-Security-Policy: default-src 'none'; style-src 'self'; script-src 'self'; img-src 'self' data:; "
            . "form-action 'self'; frame-ancestors 'none'; base-uri 'none'" . ($ajaxNaTentoWeb ? "; connect-src 'self'" : ''));
        \header('X-Content-Type-Options: nosniff');
        \header('Referrer-Policy: same-origin');
        \header('Permissions-Policy: accelerometer=(), camera=(), geolocation=(), gyroscope=(), microphone=(), payment=(), usb=()');
        \header('Cross-Origin-Opener-Policy: same-origin');
        \header('Cross-Origin-Resource-Policy: same-origin');
        \header('X-Frame-Options: DENY');
        \header('Cache-Control: no-store');
        \header('Content-Type: text/html; charset=UTF-8');
        if (self::jeHttps()) {
            // najprv krátka platnosť, bez includeSubDomains (pod rodina-ml.com beží aj starý web)
            \header('Strict-Transport-Security: max-age=' . self::hstsSekundy());
        }
    }

    public static function jeHttps(): bool
    {
        return (!empty($_SERVER['HTTPS']) && \strtolower((string)$_SERVER['HTTPS']) !== 'off')
            || ((int)($_SERVER['SERVER_PORT'] ?? 0) === 443);
    }

    private static function hstsSekundy(): int
    {
        $v = Konfiguracia::nacitaj()['hsts_sekundy'] ?? 300;
        return \is_int($v) && $v >= 0 ? $v : 300;
    }
}
