<?php
declare(strict_types=1);

require __DIR__ . '/../../../data/HRAME_STOLOVE_HRY/src/zaklad.php';

use Hsh\Jadro\Csrf;
use Hsh\Jadro\DbChyba;
use Hsh\Jadro\Hlaska;
use Hsh\Jadro\Relacia;
use Hsh\Jadro\Sablona;
use Hsh\Jadro\Texty;
use Hsh\Pouzivatelia\Simulacia;

$id = Relacia::vyzadujPrihlasenie();
$zakaz = static function (string $sprava, int $stav): never {
    Sablona::vykresli('chyba', ['nadpis' => Texty::text('jadro.chyba.bez_opravnenia_nadpis'), 'sprava' => Texty::text($sprava)], $stav);
    exit;
};
if (($_SERVER['REQUEST_METHOD'] ?? '') !== 'POST') {
    Sablona::presmeruj('/HRAME_STOLOVE_HRY/pouzivatelia/role.php');
}
if (!Csrf::over()) {
    $zakaz('jadro.chyba.csrf', 400);
}
if (($_POST['akcia'] ?? '') === 'ukonci') {
    Simulacia::ukonci();
    Hlaska::nastav('simulacia.ukoncena');
    Sablona::presmeruj('/HRAME_STOLOVE_HRY/pouzivatelia/role.php');
}
$rola = \is_string($_POST['rola'] ?? null) && \preg_match('/^[0-9]{1,10}$/', $_POST['rola']) === 1 ? (int)$_POST['rola'] : 0;
try {
    $vidiRoly = Simulacia::zacni($id, $rola);
} catch (DbChyba) {
    $zakaz('jadro.chyba.bez_opravnenia_sprava', 403);
}
Hlaska::nastav('simulacia.zapnuta');
Sablona::presmeruj('/HRAME_STOLOVE_HRY/' . ($vidiRoly ? 'pouzivatelia/role.php' : 'profil.php'));
