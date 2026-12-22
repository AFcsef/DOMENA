<?php
declare(strict_types=1);

namespace Hsh\Jadro;

/** Ochrana proti CSRF: token na reláciu, kontrola Origin a hash_equals. */
final class Csrf
{
    public static function token(): string
    {
        if (!isset($_SESSION['csrf']) || !\is_string($_SESSION['csrf'])) {
            self::obnov();
        }
        return $_SESSION['csrf'];
    }

    public static function obnov(): void
    {
        $_SESSION['csrf'] = \bin2hex(\random_bytes(32));
    }

    public static function pole(): string
    {
        return '<input type="hidden" name="csrf" value="' . Sablona::e(self::token()) . '">';
    }

    /** Overí POST požiadavku. Pri chybe vráti false (volajúci zobrazí všeobecnú chybu). */
    public static function over(): bool
    {
        if (($_SERVER['REQUEST_METHOD'] ?? '') !== 'POST') {
            return false;
        }
        $poslany = $_POST['csrf'] ?? null;
        $mame = $_SESSION['csrf'] ?? null;
        if (!\is_string($poslany) || !\is_string($mame) || !\hash_equals($mame, $poslany)) {
            return false;
        }
        $origin = $_SERVER['HTTP_ORIGIN'] ?? null;
        if (\is_string($origin) && $origin !== '') {
            $host = \parse_url($origin, PHP_URL_HOST);
            $povolene = Konfiguracia::daj('povolene_hosty');
            if (!\is_string($host) || !\is_array($povolene) || !\in_array(\strtolower($host), $povolene, true)) {
                return false;
            }
        }
        return true;
    }
}
