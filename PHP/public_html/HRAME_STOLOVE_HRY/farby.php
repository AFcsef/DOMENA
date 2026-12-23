<?php
declare(strict_types=1);

// Štýlový súbor s farbami z databázy (CSP nedovoľuje štýly priamo v stránke). Ostatné voľby vzhľadu sú v styl.css.
\define('HSH_BEZ_RELACIE', true);
require __DIR__ . '/../../data/HRAME_STOLOVE_HRY/src/zaklad.php';

use Hsh\Jadro\Vzhlad;

\header('Content-Type: text/css; charset=UTF-8');
\header('Cache-Control: no-cache');
try {
    $v = Vzhlad::nacitaj();
    echo ':root { --akcent: ' . $v['farba'] . '; --pozadie-stranky: ' . $v['pozadie'] . "; }\n";
} catch (\Throwable) {
    // bez databázy ostanú pôvodné farby zo styl.css
}
