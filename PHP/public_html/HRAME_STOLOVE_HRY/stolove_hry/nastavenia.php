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

// ponuky hodnôt vo filtri a editore; meniť ich smie len ten, kto má osobitné právo (stráži aj databáza)
$id = Hra::prihlaseny();
$adresa = '/HRAME_STOLOVE_HRY/stolove_hry/nastavenia.php';
if (!\in_array('stolove_hry.upravit_rozsahy', Prava::moje($id), true)) {
    Sablona::vykresli('chyba', ['nadpis' => Texty::text('jadro.chyba.bez_opravnenia_nadpis'), 'sprava' => Texty::text('jadro.chyba.bez_opravnenia_sprava')], 403);
    exit;
}

$chyba = null;
$otvorene = '';
$stav = 200;
if (($_SERVER['REQUEST_METHOD'] ?? '') === 'POST') {
    $otvorene = Hra::post('kluc');
    if (!Csrf::over()) {
        $chyba = Texty::text('jadro.chyba.csrf');
        $stav = 400;
    } else {
        try {
            Db::zmena('sp_stolove_hry_rozsah_uloz', [$id, \mb_substr($otvorene, 0, 30), \mb_substr(Hra::post('hodnota'), 0, 400), Hra::postId('verzia') ?? 0]);
            Hlaska::nastav('role.ulozene');
            Sablona::presmeruj($adresa);
        } catch (DbChyba $e) {
            $chyba = $e->kod() === 'NEPLATNA_HODNOTA' ? null : Hra::chyba($e);
            if ($chyba === null) {
                foreach (Db::vola('sp_stolove_hry_rozsahy', [$id]) as $r) {
                    if ($r['kluc'] === $otvorene) {
                        $chyba = Texty::text('stolove_hry.rozsah_chyba', ['min' => $r['min_hodnota'], 'max' => $r['max_hodnota']]);
                    }
                }
                $chyba ??= Texty::text('stolove_hry.chyba_neplatne');
            }
        }
    }
}
Sablona::vykresli('stolove_hry_nastavenia', [
    'nadpis' => Texty::text('stolove_hry.nastavenia'),
    'rozsahy' => Db::vola('sp_stolove_hry_rozsahy', [$id]),
    'hlaska' => Hlaska::vezmi(),
    'chyba' => $chyba,
    'otvorene' => $otvorene,
], $stav);
