<?php
declare(strict_types=1);

require __DIR__ . '/../../data/HRAME_STOLOVE_HRY/src/zaklad.php';

use Hsh\Jadro\Csrf;
use Hsh\Jadro\Hlaska;
use Hsh\Jadro\Relacia;
use Hsh\Jadro\Sablona;
use Hsh\Pouzivatelia\Prihlasenia;

// „Ponechať" alebo „Odhlásiť ostatné"; len cez POST s platným CSRF tokenom
$id = Relacia::vyzadujPrihlasenie();
$spat = '/HRAME_STOLOVE_HRY/index.php';
if (($_SERVER['REQUEST_METHOD'] ?? '') === 'POST' && Csrf::over()) {
    unset($_SESSION['hlas_inde']);
    if (($_POST['akcia'] ?? '') === 'odhlasit') {
        if (Prihlasenia::zrusOstatne($id)) {
            Hlaska::nastav('prihlasenie.odhlasene');
        }
        $spat = '/HRAME_STOLOVE_HRY/profil.php?cast=zabezpecenie';
    }
}
Sablona::presmeruj($spat);
