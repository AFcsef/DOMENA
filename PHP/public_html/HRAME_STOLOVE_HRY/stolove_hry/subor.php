<?php
declare(strict_types=1);

require __DIR__ . '/../../../data/HRAME_STOLOVE_HRY/src/zaklad.php';

use Hsh\Jadro\Db;
use Hsh\Jadro\DbChyba;
use Hsh\StoloveHry\Hra;
use Hsh\StoloveHry\Subory;

$id = Hra::divak();
$s = \is_string($_GET['s'] ?? null) ? $_GET['s'] : '';
$cesta = Subory::cesta($s);
try {
    $r = $cesta === null ? null : (Db::vola('sp_stolove_hry_subor', [$id, Subory::ADRESA . $s])[0] ?? null);
} catch (DbChyba) {
    $r = null;
}
if ($r === null) {
    Hra::nenajdena();
}
$typ = \pathinfo($s, PATHINFO_EXTENSION);
// n=1: zmenšený náhľad pre zoznamy (prístup sa overil vyššie rovnako ako pri origináli)
if (($_GET['n'] ?? '') === '1') {
    $cesta = Subory::nahlad($s) ?? $cesta;
}
\session_write_close();
if ($typ === 'pdf') {
    // prehliadač PDF sa pod prísnou politikou stránky nezobrazí; typ je pevný a nosniff ostáva
    \header_remove('Content-Security-Policy');
}
\header('Content-Type: ' . Subory::TYPY[$typ]);
\header('Content-Length: ' . \filesize($cesta));
\header("Content-Disposition: inline; filename*=UTF-8''" . \rawurlencode(\preg_replace('~\.' . $typ . '$~i', '', (string)$r['nazov']) . '.' . $typ));
\header('Cache-Control: private, max-age=86400');
while (\ob_get_level() > 0) {
    \ob_end_clean();
}
\readfile($cesta);
