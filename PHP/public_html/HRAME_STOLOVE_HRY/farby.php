<?php
declare(strict_types=1);

// Štýlový súbor s farbou zvýraznenia z databázy (CSP nedovoľuje štýly priamo v stránke).
\define('HSH_BEZ_RELACIE', true);
require __DIR__ . '/../../data/HRAME_STOLOVE_HRY/src/zaklad.php';

use Hsh\Jadro\Vzhlad;

\header('Content-Type: text/css; charset=UTF-8');
\header('Cache-Control: no-cache');
try {
    echo ':root { --akcent: ' . Vzhlad::nacitaj()['farba'] . "; }\n";
} catch (\Throwable) {
    // bez databázy ostane pôvodná farba zo styl.css
}
