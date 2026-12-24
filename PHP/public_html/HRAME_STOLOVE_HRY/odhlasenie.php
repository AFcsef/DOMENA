<?php
declare(strict_types=1);

require __DIR__ . '/../../data/HRAME_STOLOVE_HRY/src/zaklad.php';

use Hsh\Jadro\Csrf;
use Hsh\Jadro\Relacia;
use Hsh\Jadro\Sablona;

// odhlásenie len cez POST s platným CSRF tokenom
if (($_SERVER['REQUEST_METHOD'] ?? '') === 'POST' && Csrf::over()) {
    // simulácia končí s reláciou; do auditu sa zapíše aj jej koniec
    try {
        \Hsh\Pouzivatelia\Simulacia::ukonci();
    } catch (\Throwable) {
    }
    \Hsh\Pouzivatelia\Prihlasenia::zrusToto();
    Relacia::znic();
}
Sablona::presmeruj('/HRAME_STOLOVE_HRY/prihlasenie.php');
