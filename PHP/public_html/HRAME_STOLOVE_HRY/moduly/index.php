<?php
declare(strict_types=1);

require __DIR__ . '/../../../data/HRAME_STOLOVE_HRY/src/zaklad.php';

use Hsh\Jadro\Db;
use Hsh\Jadro\DbChyba;
use Hsh\Jadro\Hlaska;
use Hsh\Jadro\Relacia;
use Hsh\Jadro\Sablona;
use Hsh\Jadro\Texty;
use Hsh\Pouzivatelia\Prava;

// Správa modulov: zatiaľ len hlavný modul (jeho nastavenia). Právo na zobrazenie stráži procedúra.
$id = Relacia::vyzadujPrihlasenie();
try {
    $nastavenia = Db::vola('sp_nastavenia_zoznam', [$id]);
} catch (DbChyba) {
    Sablona::vykresli('chyba', ['nadpis' => Texty::text('jadro.chyba.bez_opravnenia_nadpis'), 'sprava' => Texty::text('jadro.chyba.bez_opravnenia_sprava')], 403);
    exit;
}
Sablona::vykresli('moduly', [
    'nadpis' => Texty::text('jadro.menu.moduly'),
    'nastavenia' => $nastavenia,
    'hlaska' => Hlaska::vezmi(),
    'chyba' => null,
    'otvorene' => 0,
    'moze_menit' => \in_array('nastavenia.spravovat', Prava::moje($id), true),
]);
