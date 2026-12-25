<?php
declare(strict_types=1);

require __DIR__ . '/../../../data/HRAME_STOLOVE_HRY/src/zaklad.php';

use Hsh\Jadro\Csrf;
use Hsh\Jadro\Db;
use Hsh\Jadro\DbChyba;
use Hsh\Jadro\Hlaska;
use Hsh\Jadro\Sablona;
use Hsh\Jadro\Texty;
use Hsh\Pouzivatelia\Prava;
use Hsh\StoloveHry\Hra;

$id = Hra::prihlaseny();
$adresa = '/HRAME_STOLOVE_HRY/stolove_hry/ludia.php';
if (!\in_array('stolove_hry.filter_vlastnikov', Prava::moje($id), true)) {
    Sablona::vykresli('chyba', ['nadpis' => Texty::text('jadro.chyba.bez_opravnenia_nadpis'), 'sprava' => Texty::text('jadro.chyba.bez_opravnenia_sprava')], 403);
    exit;
}
$chyba = null;
$stav = 200;
if (($_SERVER['REQUEST_METHOD'] ?? '') === 'POST') {
    $akcia = Hra::post('akcia');
    if (!Csrf::over()) {
        $chyba = Texty::text('jadro.chyba.csrf');
        $stav = 400;
    } else {
        try {
            if ($akcia === 'uloz') {
                $clenovia = \array_slice(\array_values(\array_map('intval', \array_filter((array)($_POST['clenovia'] ?? []), 'is_string'))), 0, 200);
                Db::zmena('sp_stolove_hry_skupina_uloz', [$id, Hra::postId('id'), \mb_substr(Hra::post('nazov'), 0, 100), (string)\json_encode($clenovia)]);
                Hlaska::nastav('role.ulozene');
            } elseif ($akcia === 'zmaz') {
                Db::zmena('sp_stolove_hry_skupina_zmaz', [$id, Hra::postId('id')]);
                Hlaska::nastav('role.ulozene');
            } elseif ($akcia === 'poradie') {
                $ids = \array_slice(\array_values(\array_filter(\array_map('intval', \explode(',', Hra::post('poradie'))))), 0, 30);
                Db::zmena('sp_stolove_hry_skupiny_poradie', [$id, (string)\json_encode($ids)]);
            }
            Sablona::presmeruj($adresa);
        } catch (DbChyba $e) {
            $chyba = Hra::chyba($e);
        }
    }
}
Sablona::vykresli('stolove_hry_ludia', [
    'nadpis' => Texty::text('stolove_hry.ludia_nadpis'),
    'ludia' => Db::vola('sp_stolove_hry_vlastnici', [$id]),
    'skupiny' => Hra::skupinyLudi($id),
    'chyba' => $chyba,
    'hlaska' => Hlaska::vezmi(),
], $stav);