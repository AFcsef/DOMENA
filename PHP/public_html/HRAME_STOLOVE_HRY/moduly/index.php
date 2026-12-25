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
use Hsh\Pouzivatelia\Prava;

// Správa modulov: nastavenia hlavného modulu a zapnutie ostatných. Práva strážia procedúry.
$id = Relacia::vyzadujPrihlasenie();
$chyba = null;
$otvoreny = '';
if (($_SERVER['REQUEST_METHOD'] ?? '') === 'POST') {
    $kod = \is_string($_POST['modul'] ?? null) ? $_POST['modul'] : '';
    if (!Csrf::over()) {
        $chyba = Texty::text('jadro.chyba.csrf');
    } else {
        try {
            Db::zmena('sp_komponenty_nastav_aktivny', [$id, $kod, ($_POST['aktivny'] ?? '') === '1' ? 1 : 0]);
            Hlaska::nastav('role.ulozene');
            Sablona::presmeruj('/HRAME_STOLOVE_HRY/moduly/index.php?modul=' . \rawurlencode($kod));
        } catch (DbChyba) {
            $chyba = Texty::text('jadro.chyba.bez_opravnenia_sprava');
        }
    }
} elseif (\is_string($_GET['modul'] ?? null)) {
    $otvoreny = $_GET['modul'];
}
try {
    $nastavenia = Db::vola('sp_nastavenia_zoznam', [$id]);
} catch (DbChyba) {
    Sablona::vykresli('chyba', ['nadpis' => Texty::text('jadro.chyba.bez_opravnenia_nadpis'), 'sprava' => Texty::text('jadro.chyba.bez_opravnenia_sprava')], 403);
    exit;
}
Sablona::vykresli('moduly', [
    'nadpis' => Texty::text('jadro.menu.moduly'),
    'nastavenia' => $nastavenia,
    'moduly' => Db::vola('sp_komponenty_moduly', [$id]),
    'otvoreny' => $otvoreny,
    'hlaska' => Hlaska::vezmi(),
    'chyba' => $chyba,
    'otvorene' => 0,
    'moze_menit' => \in_array('nastavenia.spravovat', Prava::moje($id), true),
]);
