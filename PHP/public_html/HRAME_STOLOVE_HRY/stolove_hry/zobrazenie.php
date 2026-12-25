<?php
declare(strict_types=1);

// uloženie veľkosti obrázkov v zozname hier: prihlásenému do databázy, inak do cookie prehliadača
require __DIR__ . '/../../../data/HRAME_STOLOVE_HRY/src/zaklad.php';

use Hsh\Jadro\Csrf;
use Hsh\Jadro\Db;
use Hsh\Jadro\DbChyba;
use Hsh\Jadro\Sablona;
use Hsh\StoloveHry\Hra;

$id = Hra::divak();
// návrat len na adresu tohto webu
$spat = Hra::post('spat');
if (\preg_match('#^/HRAME_STOLOVE_HRY/[A-Za-z0-9_\-./?=&%+]*$#D', $spat) !== 1 || \str_contains($spat, '..')) {
    $spat = '/HRAME_STOLOVE_HRY/stolove_hry/index.php';
}
if (($_SERVER['REQUEST_METHOD'] ?? '') !== 'POST' || !Csrf::over()) {
    Sablona::presmeruj($spat);
}
$velkost = \preg_match('/^[1-3]$/D', Hra::post('velkost')) === 1 ? (int)Hra::post('velkost') : null;
$stlpce = \preg_match('/^[12]$/D', Hra::post('stlpce')) === 1 ? (int)Hra::post('stlpce') : null;
if ($id !== null) {
    try {
        Db::zmena('sp_stolove_hry_zobrazenie_uloz', [$id, $velkost, $stlpce]);
    } catch (DbChyba) {
        // zobrazenie nie je dôležitý údaj: pri odmietnutí ostane pôvodné
    }
} else {
    $stare = \preg_match('/^([1-3]?)\.([12]?)$/', (string)($_COOKIE['sh_zobrazenie'] ?? ''), $m) === 1 ? [$m[1], $m[2]] : ['', ''];
    \setcookie('sh_zobrazenie', ($velkost ?? $stare[0]) . '.' . ($stlpce ?? $stare[1]), [
        'expires' => \time() + 31536000, 'path' => '/HRAME_STOLOVE_HRY/', 'httponly' => true, 'samesite' => 'Lax',
        'secure' => !empty($_SERVER['HTTPS']) && $_SERVER['HTTPS'] !== 'off',
    ]);
}
Sablona::presmeruj($spat);
