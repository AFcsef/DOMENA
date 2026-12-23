<?php
declare(strict_types=1);

// Spoločný základ: automatické načítanie tried, spracovanie chýb, bezpečnostné hlavičky, relácia.
// Tento súbor je mimo verejného priečinka; verejné stránky ho len načítajú.

namespace Hsh;

use Hsh\Jadro\Hlavicky;
use Hsh\Jadro\Relacia;
use Hsh\Jadro\Zaznam;

\define('HSH_DATA', \dirname(__DIR__));

\spl_autoload_register(static function (string $trieda): void {
    if (!\preg_match('/^Hsh(\\\\[A-Za-z][A-Za-z0-9]*)+$/', $trieda)) {
        return;
    }
    $casti = \explode('\\', $trieda);
    \array_shift($casti);
    $nazov = \array_pop($casti);
    $cesta = HSH_DATA . '/src/' . ($casti === [] ? '' : \strtolower(\implode('/', $casti)) . '/') . $nazov . '.php';
    if (\is_file($cesta)) {
        require $cesta;
    }
});

\ini_set('display_errors', '0');
\ini_set('log_errors', '0');
\error_reporting(E_ALL);
\mb_internal_encoding('UTF-8');

\set_error_handler(static function (int $cislo, string $sprava, string $subor, int $riadok): bool {
    throw new \ErrorException($sprava, 0, $cislo, $subor, $riadok);
});

\set_exception_handler(static function (\Throwable $e): void {
    try {
        Zaznam::chyba($e);
    } catch (\Throwable) {
        // log sa nepodarilo, nič ďalšie nevypisujeme
    }
    if (!\headers_sent()) {
        \http_response_code(500);
        \header('Content-Type: text/html; charset=UTF-8');
        \header('Cache-Control: no-store');
    }
    echo '<!DOCTYPE html><html lang="sk"><head><meta charset="utf-8"><title>Chyba</title></head>'
        . '<body><main><h1>Nastala chyba</h1><p>Požiadavku sa nepodarilo spracovať. Skúste to neskôr.</p></main></body></html>';
    exit;
});

Hlavicky::posli();
// štýlový súbor farby.php reláciu nepotrebuje
if (!\defined('HSH_BEZ_RELACIE')) {
    Relacia::zacni();
}
Jadro\Vstup::vyzadujPlatny();
