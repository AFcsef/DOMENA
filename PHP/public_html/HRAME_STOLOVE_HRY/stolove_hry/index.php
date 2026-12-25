<?php
declare(strict_types=1);

// hlavná stránka hier; rovnaký súbor zobrazí aj úvod webu prihlásenému (vtedy sú pridané upozornenia k účtu)
require_once __DIR__ . '/../../../data/HRAME_STOLOVE_HRY/src/zaklad.php';

use Hsh\Jadro\Db;
use Hsh\Jadro\DbChyba;
use Hsh\Jadro\Hlaska;
use Hsh\Jadro\Sablona;
use Hsh\Jadro\Strankovanie;
use Hsh\Jadro\Texty;
use Hsh\Pouzivatelia\Prava;
use Hsh\StoloveHry\Hra;

$id = Hra::divak();
$adresa = '/HRAME_STOLOVE_HRY/stolove_hry/index.php';
$hladaj = \is_string($_GET['hladaj'] ?? null) ? \mb_substr(\trim($_GET['hladaj']), 0, 100) : '';
// zoznam čísel z adresy (viac volieb naraz), najviac 100
$cisla = static function (string $nazov): array {
    $vysledok = [];
    foreach (\array_slice((array)($_GET[$nazov] ?? []), 0, 100) as $v) {
        if (\is_string($v) && \preg_match('/^[1-9][0-9]{0,8}$/', $v) === 1) {
            $vysledok[(int)$v] = (int)$v;
        }
    }
    return \array_values($vysledok);
};
$druhyVybrane = $cisla('druh');
// počet hráčov od - do; od 1 bez maxima znamená bez obmedzenia
$hraci = \min(999, Hra::idZAdresy('hraci'));
$hraciMax = \min(999, Hra::idZAdresy('hraci_max'));
if ($hraci === 1) {
    $hraci = 0;
}
if ($hraciMax !== 0 && $hraciMax < $hraci) {
    $hraciMax = $hraci;
}
$minuty = Hra::idZAdresy('minuty');
$vek = Hra::idZAdresy('vek');
$nahoda = Hra::idZAdresy('nahoda');
$vyber = \in_array($_GET['vyber'] ?? '', ['navrhy', 'koncepty'], true) ? (string)$_GET['vyber'] : '';
// prepínače Mám a Chcem (staršie adresy s vyber=mam/chcem platia ďalej)
$mam = ($_GET['mam'] ?? '') === '1' || ($_GET['vyber'] ?? '') === 'mam';
$chcem = ($_GET['chcem'] ?? '') === '1' || ($_GET['vyber'] ?? '') === 'chcem';
// bez voľby len základné hry; pri rozpracovaných a návrhoch aj rozšírenia, aby sa nestratili
$predvolene = \in_array($vyber, ['navrhy', 'koncepty'], true) ? 3 : 1;
$polozky = Hra::idZAdresy('polozky');
$polozky = \in_array($polozky, [1, 3], true) ? $polozky : $predvolene;
$vlastnici = $cisla('vlastnik');
$prava = $id === null ? [] : Prava::moje($id);
// verejnosť nemá osobné voľby ani filter vlastníkov
if ($id === null) {
    $vyber = '';
    $mam = $chcem = false;
    $vlastnici = [];
}
// bez práva na filter vlastníkov ostane len voľba „Len moje hry“ (kontroluje to aj databáza)
$smieVlastnikov = \in_array('stolove_hry.filter_vlastnikov', $prava, true);
if (!$smieVlastnikov) {
    $vlastnici = $id !== null && \in_array($id, $vlastnici, true) ? [$id] : [];
}
$vsetci = $vlastnici !== [] && ($_GET['vsetci'] ?? '') === '1' ? 1 : 0;
$strana = \max(1, \min(100000, (int)($_GET['strana'] ?? 1)));
// všetky zvolené podmienky sa prenášajú spolu (aj pri stránkovaní)
$filter = \array_filter(['hladaj' => $hladaj, 'hraci' => $hraci ?: '', 'hraci_max' => $hraciMax ?: '', 'minuty' => $minuty ?: '', 'vek' => $vek ?: '', 'nahoda' => $nahoda ?: '',
    'polozky' => $polozky === $predvolene ? '' : $polozky, 'vyber' => $vyber, 'mam' => $mam ? 1 : '', 'chcem' => $chcem ? 1 : '', 'vsetci' => $vsetci ?: ''], static fn($v): bool => (string)$v !== '');
if ($druhyVybrane !== []) {
    $filter['druh'] = $druhyVybrane;
}
if ($vlastnici !== []) {
    $filter['vlastnik'] = $vlastnici;
}
// podmienka pre databázu: stav (rozpracované, na schválenie) má prednosť pred prepínačmi
$podmienka = $vyber !== '' ? $vyber : ($mam && $chcem ? 'mam_chcem' : ($mam ? 'mam' : ($chcem ? 'chcem' : '')));
$spat = $adresa . ($filter !== [] ? '?' . \http_build_query($filter) : '');
if ($id !== null) {
    Strankovanie::spracuj($id, $spat);
}
$naStranu = $id === null ? Strankovanie::PREDVOLENE : Strankovanie::naStranu($id);
$json = static fn(array $a): ?string => $a === [] ? null : (string)\json_encode($a);

try {
    // hodnota nad najdlhšou ponúkanou dĺžkou znamená „aspoň toľko“
    $ponuky = Hra::ponuky($id);
    $minutyNad = $minuty > \max($ponuky['filter_minuty']);
    // pri voľbe hry aj rozšírenia sa stránkuje po hrách a ku každej sa doplnia jej rozšírenia
    $vBlokoch = $polozky === 3 && $podmienka === '';
    $hry = Db::vola('sp_stolove_hry_zoznam', [$id, $hladaj, $json($druhyVybrane), $hraci ?: null, $podmienka, $strana, $naStranu, $json($vlastnici), $vsetci,
        $minuty ?: null, $vek ?: null, $nahoda ?: null, $vBlokoch ? 1 : $polozky, 1, $hraciMax ?: null, $minutyNad ? 1 : 0]);
    $skupiny = null;
    if ($vBlokoch) {
        $skupiny = [];
        foreach ($hry as $r) {
            $vazby = Db::vola('sp_stolove_hry_casti', [$id, (int)$r['id'], 'vazby']);
            $skupiny[(int)$r['id']] = \array_values(\array_filter($vazby, static fn(array $v): bool => (int)$v['smer'] === 1));
        }
    }
    $ponukaVlastnikov = $smieVlastnikov ? Db::vola('sp_stolove_hry_vlastnici', [$id]) : [];
    $druhy = Db::vola('sp_stolove_hry_druhy', [$id]);
    $pocty = Db::vola('sp_stolove_hry_pocty', [$id])[0] ?? ['hry' => 0, 'rozsirenia' => 0];
} catch (DbChyba) {
    if ($id === null) {
        // modul je vypnutý: verejnosť vidí čistý úvod
        Sablona::vykresli('uvod', ['nadpis' => Texty::text('jadro.menu.uvod')]);
        exit;
    }
    Sablona::vykresli('chyba', ['nadpis' => Texty::text('jadro.chyba.bez_opravnenia_nadpis'), 'sprava' => Texty::text('jadro.chyba.bez_opravnenia_sprava')], 403);
    exit;
}
if ($hry === [] && $strana > 1) {
    Sablona::presmeruj($spat);
}
Sablona::vykresli('stolove_hry_zoznam', [
    'nadpis' => Texty::text('stolove_hry.menu'),
    'ponuky' => $ponuky,
    'pocty' => $pocty,
    'skupiny' => $skupiny, 'hry' => $hry, 'druhy' => $druhy, 'hladaj' => $hladaj, 'druhy_vybrane' => $druhyVybrane,
    'hraci' => $hraci, 'hraci_max' => $hraciMax, 'minuty' => $minuty, 'vek' => $vek, 'nahoda' => $nahoda, 'polozky' => $polozky, 'vyber' => $vyber, 'mam' => $mam, 'chcem' => $chcem, 'smie_schvalit' => \in_array('stolove_hry.schvalit', $prava, true), 'filtrovane' => $filter !== [],
    'verejnost' => $id === null,
    'vlastnici' => $vlastnici, 'vsetci' => $vsetci, 'ponuka_vlastnikov' => $ponukaVlastnikov, 'smie_vlastnikov' => $smieVlastnikov, 'ja' => $id,
    'moze_pridat' => \array_intersect(['stolove_hry.navrhnut', 'stolove_hry.upravit'], $prava) !== [],
    'str' => ['celkom' => $hry === [] ? 0 : (int)$hry[0]['celkom'], 'strana' => $strana, 'na_stranu' => $naStranu, 'adresa' => $adresa, 'filter' => $filter, 'param' => 'strana', 'bez_volby' => $id === null],
    'oznamenia' => $id === null ? [] : Db::vola('sp_stolove_hry_oznamenia', [$id]),
    'hlaska' => Hlaska::vezmi(),
    'uvod' => $uvod ?? null,
]);
