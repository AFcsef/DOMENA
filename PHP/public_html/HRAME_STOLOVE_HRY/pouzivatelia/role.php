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
$adresa = '/HRAME_STOLOVE_HRY/pouzivatelia/role.php';
\Hsh\Jadro\Strankovanie::spracuj($id, $adresa);
$naStranu = \Hsh\Jadro\Strankovanie::naStranu($id);
$celkom = \count($role);
$strana = \max(1, \min((int)\max(1, \ceil($celkom / $naStranu)), (int)($_GET['strana'] ?? 1)));
Sablona::vykresli('role_zoznam', [
    'str' => ['celkom' => $celkom, 'strana' => $strana, 'na_stranu' => $naStranu, 'adresa' => $adresa, 'filter' => [], 'param' => 'strana'],
    'nadpis' => Texty::text('jadro.menu.roly'),
    'role' => \array_slice($role, ($strana - 1) * $naStranu, $naStranu),
    'hlaska' => Hlaska::vezmi(),
    'moze_simulovat' => \Hsh\Pouzivatelia\Simulacia::smie($id),
    'simulovana' => \Hsh\Pouzivatelia\Simulacia::aktualna()['rola'] ?? 0,
    'moze_spravovat' => \in_array('pouzivatelia.spravovat', Prava::moje($id), true),
]);