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
$idRole = \preg_match('/^[0-9]{1,10}$/', (string)($_GET['id'] ?? '')) === 1 ? (int)$_GET['id'] : 0;
$chyba = null;
$stav = 200;
if (($_SERVER['REQUEST_METHOD'] ?? '') === 'POST') {
    if (!Csrf::over()) {
        $chyba = Texty::text('jadro.chyba.csrf');
        $stav = 400;
    } else {
        $prava = [];
        foreach (\is_array($_POST['prava'] ?? null) ? $_POST['prava'] : [] as $p) {
            if (\is_string($p) && \preg_match('/^[0-9]{1,10}$/', $p) === 1) {
                $prava[(int)$p] = (int)$p;
            }
        }
        $verzia = \is_string($_POST['verzia'] ?? null) && \preg_match('/^[0-9]{1,10}$/', $_POST['verzia']) === 1 ? (int)$_POST['verzia'] : 0;
        $kod = \is_string($_POST['kod2fa'] ?? null) ? $_POST['kod2fa'] : '';
        try {
            Db::zmena('sp_role_prava_uloz', [$id, $idRole, \implode(',', $prava), $verzia, Cerstve2fa::krok($id, $kod)]);
            Hlaska::nastav('role.ulozene');
            Sablona::presmeruj('/HRAME_STOLOVE_HRY/pouzivatelia/rola_prava.php?id=' . $idRole);
        } catch (DbChyba $e) {
            $chyba = Texty::text(Role::chybaKluc($e->kod()));
        }
    }
}
try {
    $riadky = Db::vola('sp_matica_nacitaj', [$id, $idRole]);
    $rola = Role::najdi($id, $idRole);
} catch (DbChyba $e) {
    $kluc = $e->kod() === 'ROLA_NEEXISTUJE' ? 'role.chyba_neexistuje' : 'jadro.chyba.bez_opravnenia_sprava';
    Sablona::vykresli('chyba', ['nadpis' => Texty::text('jadro.menu.roly'), 'sprava' => Texty::text($kluc)], $e->kod() === 'ROLA_NEEXISTUJE' ? 404 : 403);
    exit;
}
Sablona::vykresli('matica', [
    'nadpis' => Texty::text('matica.nadpis', ['rola' => (string)($rola['nazov'] ?? '')]),
    'riadky' => $riadky,
    'id_role' => $idRole,
    'rola_nazov' => (string)($rola['nazov'] ?? ''),
    'verzia_role' => (int)($riadky[0]['verzia_role'] ?? 0),
    'chyba' => $chyba,
    'hlaska' => Hlaska::vezmi(),
], $stav);