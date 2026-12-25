<?php
declare(strict_types=1);

require __DIR__ . '/../../../data/HRAME_STOLOVE_HRY/src/zaklad.php';

use Hsh\Jadro\Csrf;
use Hsh\Jadro\Db;
use Hsh\Jadro\DbChyba;
use Hsh\Jadro\Hlaska;
use Hsh\Jadro\Sablona;
use Hsh\Jadro\Texty;
use Hsh\Pouzivatelia\Cerstve2fa;
use Hsh\StoloveHry\Hra;

$id = Hra::divak();
// zmeny len po prihlásení
if ($id === null && ($_SERVER['REQUEST_METHOD'] ?? '') === 'POST') {
    Sablona::presmeruj('/HRAME_STOLOVE_HRY/prihlasenie.php');
}
$idHry = Hra::idZAdresy();
if (Hra::nacitaj($id, $idHry) === null) {
    Hra::nenajdena();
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
            // práva (aj čerstvý kód pri mazaní) overuje databáza
            if ($akcia === 'mam_chcem') {
                Db::zmena('sp_stolove_hry_mam_chcem', [$id, $idHry, Hra::post('mam') === '1' ? 1 : 0, Hra::post('chcem') === '1' ? 1 : 0]);
            } elseif ($akcia === 'navrhnut_upravu') {
                $kopia = (int)Db::zmena('sp_stolove_hry_kopia', [$id, $idHry])[0];
                Sablona::presmeruj('/HRAME_STOLOVE_HRY/stolove_hry/uprava.php?id=' . $kopia);
            } elseif ($akcia === 'stav') {
                $novy = (int)Hra::post('stav');
                Hra::oznamAutorovi(Db::zmena('sp_stolove_hry_stav', [$id, $idHry, $novy, \mb_substr(Hra::post('poznamka'), 0, 500)])[0] ?? null);
                Hlaska::nastav($novy === 1 ? 'stolove_hry.poslana' : 'role.ulozene');
                // vrátenú hru už schvaľovateľ nevidí
                if ($novy === 0) {
                    Sablona::presmeruj('/HRAME_STOLOVE_HRY/stolove_hry/index.php');
                }
            } elseif ($akcia === 'zmazat') {
                Db::zmena('sp_stolove_hry_zmaz', [$id, $idHry, Cerstve2fa::krok($id, Hra::post('kod2fa'))]);
                Hlaska::nastav('stolove_hry.zmazana');
                Sablona::presmeruj('/HRAME_STOLOVE_HRY/stolove_hry/index.php');
            }
            Sablona::presmeruj('/HRAME_STOLOVE_HRY/stolove_hry/hra.php?id=' . $idHry);
        } catch (DbChyba $e) {
            $chyba = Hra::chyba($e);
        }
    }
}
$data = Hra::nacitaj($id, $idHry) ?? Hra::nenajdena();
// autor si informáciu o zverejnení alebo vrátení otvorením hry prečítal
if ($id !== null) {
    Db::zmena('sp_stolove_hry_precitane', [$id, $idHry]);
}
// bočný stĺpec: pri rozšírení základná hra a jej rozšírenia, inak rozšírenia tejto hry
$smer = static fn(array $vazby, int $s): array => \array_values(\array_filter($vazby, static fn(array $r): bool => (int)$r['smer'] === $s));
$zaklad = $smer($data['vazby'], 0)[0] ?? null;
$rozsirenia = $smer($data['vazby'], 1);
if ($zaklad !== null) {
    try {
        $rozsirenia = $smer(\Hsh\Jadro\Db::vola('sp_stolove_hry_casti', [$id, (int)$zaklad['id_hry'], 'vazby']), 1);
    } catch (\Hsh\Jadro\DbChyba) {
        $rozsirenia = [];
    }
}
Sablona::vykresli('stolove_hry_hra', [
    'zbierky' => $id === null ? [] : Db::vola('sp_stolove_hry_zbierky', [$id, $idHry]),
    'zaklad' => $zaklad,
    'smie_navrhnut' => $id !== null && \array_intersect(['stolove_hry.navrhnut', 'stolove_hry.upravit'], \Hsh\Pouzivatelia\Prava::moje($id)) !== [],
    'verzie' => $id === null ? [] : Db::vola('sp_stolove_hry_verzie', [$id, $idHry]),
    'rozsirenia' => $rozsirenia,
    'nadpis' => (string)$data['hra']['nazov'],
    'data' => $data,
    'chyba' => $chyba,
    'hlaska' => Hlaska::vezmi(),
], $stav);