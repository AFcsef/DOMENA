<?php
declare(strict_types=1);

require __DIR__ . '/../../../data/HRAME_STOLOVE_HRY/src/zaklad.php';

use Hsh\Jadro\Csrf;
use Hsh\Jadro\Db;
use Hsh\Jadro\DbChyba;
use Hsh\Jadro\Hlaska;
use Hsh\Jadro\Relacia;
use Hsh\Jadro\Sablona;
use Hsh\Jadro\Texty;
use Hsh\Pouzivatelia\Cerstve2fa;
use Hsh\Pouzivatelia\Prava;
use Hsh\Pouzivatelia\Role;
$id = Relacia::vyzadujPrihlasenie();
try {
    $role = Db::vola('sp_role_zoznam', [$id]);
} catch (DbChyba) {
    Sablona::vykresli('chyba', ['nadpis' => Texty::text('jadro.chyba.bez_opravnenia_nadpis'), 'sprava' => Texty::text('jadro.chyba.bez_opravnenia_sprava')], 403);
    exit;
}
Sablona::vykresli('role_zoznam', [
    'nadpis' => Texty::text('jadro.menu.roly'),
    'role' => $role,
    'hlaska' => Hlaska::vezmi(),
    'moze_simulovat' => \Hsh\Pouzivatelia\Simulacia::smie($id),
    'simulovana' => \Hsh\Pouzivatelia\Simulacia::aktualna()['rola'] ?? 0,
    'moze_spravovat' => \in_array('pouzivatelia.spravovat', Prava::moje($id), true),
]);