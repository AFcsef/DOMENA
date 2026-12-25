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

// Zobrazenie modulu (záložka, súčasť iného modulu, na stránke pred/za ním). Hodnoty a právo stráži procedúra.
$id = Relacia::vyzadujPrihlasenie();
if (($_SERVER['REQUEST_METHOD'] ?? '') !== 'POST') {
    Sablona::presmeruj('/HRAME_STOLOVE_HRY/moduly/index.php');
}
$pole = static fn(string $n): string => \is_string($_POST[$n] ?? null) ? \mb_substr($_POST[$n], 0, 100) : '';
$kod = $pole('modul');
$chyba = 'jadro.chyba.csrf';
if (Csrf::over()) {
    try {
        Db::zmena('sp_komponenty_nastav_zobrazenie', [$id, $kod, $pole('zobrazenie'), $pole('hostitel'), $pole('nazov'), \max(-1, \min(1, (int)$pole('posun'))), $pole('pred') === '' ? null : $pole('pred')]);
        Hlaska::nastav('role.ulozene');
        Sablona::presmeruj('/HRAME_STOLOVE_HRY/moduly/rozlozenie.php');
    } catch (DbChyba) {
        $chyba = 'jadro.chyba.bez_opravnenia_sprava';
    }
}
Sablona::vykresli('chyba', ['nadpis' => Texty::text('jadro.chyba.bez_opravnenia_nadpis'), 'sprava' => Texty::text($chyba)], 403);
