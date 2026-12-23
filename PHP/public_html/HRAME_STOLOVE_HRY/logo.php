<?php
declare(strict_types=1);

// Logo webu z databázy. Uložené je len PNG poskladané nanovo (Vzhlad::vycistiPng).
\define('HSH_BEZ_RELACIE', true);
require __DIR__ . '/../../data/HRAME_STOLOVE_HRY/src/zaklad.php';

use Hsh\Jadro\Vzhlad;

$logo = Vzhlad::logo();
if ($logo === null) {
    \http_response_code(404);
    \header('Content-Type: text/plain; charset=UTF-8');
    exit;
}
\header('Content-Type: image/png');
\header('Cache-Control: no-cache');
\header('Content-Length: ' . \strlen($logo));
echo $logo;
