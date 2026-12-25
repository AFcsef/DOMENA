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
$prava = Prava::moje($id);
$smieSchvalit = \in_array('stolove_hry.schvalit', $prava, true);
$smieNavrhnut = \array_intersect(['stolove_hry.navrhnut', 'stolove_hry.upravit'], $prava) !== [];
$cast = \in_array($_GET['cast'] ?? '', ['cakajuce', 'upravy'], true) ? (string)$_GET['cast'] : ($smieSchvalit && ($_GET['cast'] ?? '') !== '' ? 'schvalit' : '');
$idHry = Hra::idZAdresy();
// odkaz z upozornenia má len číslo hry: schvaľovateľ cudziu žiadosť rozhoduje, autor svoju vidí medzi čakajúcimi
if ($cast === '') {
    $moja = $idHry !== 0 ? (int)(Hra::nacitaj($id, $idHry)['hra']['moja'] ?? 0) === 1 : false;
    $cast = $smieSchvalit && !$moja ? 'schvalit' : 'cakajuce';
}
if (($cast === 'schvalit' && !$smieSchvalit) || !$smieNavrhnut && !$smieSchvalit) {
    Sablona::vykresli('chyba', ['nadpis' => Texty::text('jadro.chyba.bez_opravnenia_nadpis'), 'sprava' => Texty::text('jadro.chyba.bez_opravnenia_sprava')], 403);
    exit;
}
$adresa = '/HRAME_STOLOVE_HRY/stolove_hry/ziadosti.php?cast=' . $cast;
$chyba = null;
$stav = 200;
$subeh = false;
if (($_SERVER['REQUEST_METHOD'] ?? '') === 'POST') {
    $akcia = Hra::post('akcia');
    if (!Csrf::over()) {
        $chyba = Texty::text('jadro.chyba.csrf');
        $stav = 400;
    } else {
        try {
            if ($akcia === 'stiahnut') {
                Db::zmena('sp_stolove_hry_stav', [$id, $idHry, 0, '']);
                Hlaska::nastav('role.ulozene');
            } elseif ($akcia === 'schvalit' || $akcia === 'vratit') {
                $nova = Hra::nacitaj($id, $idHry);
                $povodna = $nova !== null && $nova['hra']['povodna'] !== null ? Hra::nacitaj($id, (int)$nova['hra']['povodna']) : null;
                $zmeny = $povodna === null ? null : Hra::zmenyNaZapis(Hra::zmeny($povodna, $nova));
                $mail = Db::zmena('sp_stolove_hry_rozhodni', [$id, $idHry, (int)Hra::post('verzia'), $akcia === 'schvalit' ? 2 : 0,
                    \mb_substr(Hra::post('poznamka'), 0, 500), Hra::post('aj_subeh') === '1' ? 1 : 0, $zmeny])[0] ?? null;
                if ($akcia === 'schvalit' && $povodna !== null) {
                    \Hsh\StoloveHry\Subory::zmazVolne($id, \array_column($povodna['prilohy'], 'cesta'));
                }
                if (Hra::post('email') === '1') {
                    Hra::oznamAutorovi($mail);
                }
                Hlaska::nastav('role.ulozene');
            }
            Sablona::presmeruj($adresa);
        } catch (DbChyba $e) {
            $chyba = Hra::chyba($e);
            $subeh = $e->kod() === 'SUBEH';
        }
    }
}
$zoznam = [];
$detail = null;
if ($cast === 'upravy') {
    $zoznam = [...Db::vola('sp_stolove_hry_nazvy', [$id, 'zaklady']), ...Db::vola('sp_stolove_hry_nazvy', [$id, 'rozsirenia'])];
    \usort($zoznam, static fn(array $a, array $b): int => \strcoll((string)$a['nazov'], (string)$b['nazov']));
} else {
    $zoznam = Db::vola('sp_stolove_hry_ziadosti', [$id, $cast]);
    $vybrana = null;
    foreach ($zoznam as $r) {
        if ((int)$r['id'] === $idHry || $vybrana === null) {
            $vybrana = $r;
        }
        if ((int)$r['id'] === $idHry) {
            break;
        }
    }
    if ($vybrana !== null && ($nova = Hra::nacitaj($id, (int)$vybrana['id'])) !== null) {
        $povodna = $nova['hra']['povodna'] !== null ? Hra::nacitaj($id, (int)$nova['hra']['povodna']) : null;
        $detail = $vybrana + [
            'zmeny' => $povodna === null ? [] : Hra::zmeny($povodna, $nova),
            'bloky' => $povodna === null ? \array_filter(Hra::bloky($nova)) : [],
            'subeh' => $povodna !== null && (int)$povodna['hra']['verzia'] !== (int)$nova['hra']['povodna_verzia'],
            'priebeh' => Db::vola('sp_stolove_hry_priebeh', [$id, (int)$vybrana['id']]),
        ];
    }
}
Sablona::vykresli('stolove_hry_ziadosti', [
    'nadpis' => Texty::text(['schvalit' => 'stolove_hry.stav.navrhy', 'cakajuce' => 'stolove_hry.cakajuce', 'upravy' => 'stolove_hry.upravy_hier'][$cast]),
    'cast' => $cast,
    'priamo' => \in_array('stolove_hry.upravit', $prava, true),
    'zoznam' => $zoznam,
    'detail' => $detail,
    'subeh' => $subeh,
    'chyba' => $chyba,
    'hlaska' => Hlaska::vezmi(),
], $stav);