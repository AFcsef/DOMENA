<?php
declare(strict_types=1);

require __DIR__ . '/../../../data/HRAME_STOLOVE_HRY/src/zaklad.php';

use Hsh\Jadro\Db;
use Hsh\Jadro\Hlaska;
use Hsh\Jadro\Relacia;
use Hsh\Jadro\Sablona;
use Hsh\Jadro\Texty;
use Hsh\Pouzivatelia\Prava;

// Rozloženie hlavnej stránky (podpoložka správy modulov). Ukladá zobrazenie.php, právo stráži aj procedúra.
$id = Relacia::vyzadujPrihlasenie();
if (!\in_array('nastavenia.rozlozenie', Prava::moje($id), true)) {
    Sablona::vykresli('chyba', ['nadpis' => Texty::text('jadro.chyba.bez_opravnenia_nadpis'), 'sprava' => Texty::text('jadro.chyba.bez_opravnenia_sprava')], 403);
    exit;
}
Sablona::vykresli('rozlozenie', [
    'nadpis' => Texty::text('jadro.menu.rozlozenie'),
    'moduly' => Db::vola('sp_komponenty_moduly', [$id]),
    'prazdne' => Db::vola('sp_prazdne_zalozky_zoznam', [$id]),
    'hlaska' => Hlaska::vezmi(),
]);