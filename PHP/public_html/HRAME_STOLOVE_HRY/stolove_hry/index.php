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
// hviezdička vo filtri vlastníkov (posiela ju skript); právo overuje databáza
if ($id !== null && ($_SERVER['REQUEST_METHOD'] ?? '') === 'POST' && \in_array($_POST['akcia'] ?? '', ['oblubeny', 'skupina'], true)) {
    $ok = false;
    $chyba = '';
    if (\Hsh\Jadro\Csrf::over()) {
        try {
            if (Hra::post('akcia') === 'oblubeny') {
                Db::zmena('sp_stolove_hry_oblubeny_uloz', [$id, Hra::postId('id'), Hra::post('zapnute') === '1' ? 1 : 0]);
            } else {
                $clenovia = \array_slice(\array_values(\array_filter(\array_map('intval', \explode(',', Hra::post('clenovia'))))), 0, 200);
                Db::zmena('sp_stolove_hry_skupina_uloz', [$id, null, \mb_substr(Hra::post('nazov'), 0, 100), (string)\json_encode($clenovia)]);
            }
            $ok = true;
        } catch (DbChyba $e) {
            $chyba = Hra::chyba($e);
        }
    }    \http_response_code($ok ? 200 : 400);
    \header('Content-Type: application/json');
    echo \json_encode(['ok' => $ok, 'chyba' => $chyba]);
    exit;
}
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
// zapnutá môže byť len jedna voľba
$chcem = $chcem && !$mam;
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
// predvolene hry, ktoré majú všetci vybraní; vsetci=0 znamená „aspoň jeden“
$vsetci = ($_GET['vsetci'] ?? '1') === '0' ? 0 : 1;
$strana = \max(1, \min(100000, (int)($_GET['strana'] ?? 1)));
// všetky zvolené podmienky sa prenášajú spolu (aj pri stránkovaní)
$filter = \array_filter(['hladaj' => $hladaj, 'hraci' => $hraci ?: '', 'hraci_max' => $hraciMax ?: '', 'minuty' => $minuty ?: '', 'vek' => $vek ?: '', 'nahoda' => $nahoda ?: '',
    'polozky' => $polozky === $predvolene ? '' : $polozky, 'vyber' => $vyber, 'mam' => $mam ? 1 : '', 'chcem' => $chcem ? 1 : '', 'vsetci' => $vlastnici !== [] && $vsetci === 0 ? '0' : ''], static fn($v): bool => (string)$v !== '');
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
// zoradenie: nepatrí medzi filtre (neráta sa do ich počtu), ale prenáša sa v adrese spolu s nimi
$zorad = \in_array($_GET['zorad'] ?? '', ['rok', 'hraci', 'dlzka', 'vek', 'nahoda', 'vydavatel', 'pridane'], true) ? (string)$_GET['zorad'] : 'nazov';
$opacne = ($_GET['smer'] ?? '') === 'z' ? 1 : 0;
$filtrovane = $filter !== [];
$filter += \array_filter(['zorad' => $zorad === 'nazov' ? '' : $zorad, 'smer' => $opacne === 1 ? 'z' : '']);
$spat = $adresa . ($filter !== [] ? '?' . \http_build_query($filter) : '');
$json = static fn(array $a): ?string => $a === [] ? null : (string)\json_encode($a);

try {
    // hodnota nad najdlhšou ponúkanou dĺžkou znamená „aspoň toľko“
    $ponuky = Hra::ponuky($id);
    $minutyNad = $minuty > \max($ponuky['filter_minuty']);
    // pri voľbe hry aj rozšírenia sa stránkuje po hrách a ku každej sa doplnia jej rozšírenia
    $vBlokoch = $polozky === 3 && $podmienka === '';
    $hry = Db::vola('sp_stolove_hry_zoznam', [$id, $hladaj, $json($druhyVybrane), $hraci ?: null, $podmienka, $strana, $naStranu, $json($vlastnici), $vsetci,
        $minuty ?: null, $vek ?: null, $nahoda ?: null, $vBlokoch ? 1 : $polozky, 1, $hraciMax ?: null, $minutyNad ? 1 : 0, $zorad, $opacne]);
    $skupiny = null;
    if ($vBlokoch) {
        $skupiny = [];
        foreach ($hry as $r) {
            $vazby = Db::vola('sp_stolove_hry_casti', [$id, (int)$r['id'], 'vazby']);
            // rozšírenie sa zobrazí rovnakou kartou ako hra
            $skupiny[(int)$r['id']] = \array_values(\array_map(
                static fn(array $v): array => \array_merge($v, ['id' => (int)$v['id_hry'], 'zaklad' => (string)$r['nazov'], 'rozsireni' => 0, 'moje_rozsireni' => 0, 's_rozsirenim' => '', 'najdene' => '', 'stav' => 2, 'mam' => 0, 'chcem' => 0]),
                \array_filter($vazby, static fn(array $v): bool => (int)$v['smer'] === 1 && (int)$v['typ'] !== 4)
            ));
        }
    }
    // veľkosť obrázkov: voľba používateľa (u neprihláseného z cookie), inak predvolená zo správy
    if ($id === null) {
        $zobrazenie = \preg_match('/^([1-3]?)\.([12]?)$/', (string)($_COOKIE['sh_zobrazenie'] ?? ''), $m) === 1 ? ['velkost' => $m[1], 'stlpce' => $m[2]] : [];
    } else {
        $zobrazenie = Db::vola('sp_stolove_hry_zobrazenie', [$id])[0] ?? [];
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
    'hraci' => $hraci, 'hraci_max' => $hraciMax, 'minuty' => $minuty, 'vek' => $vek, 'nahoda' => $nahoda, 'polozky' => $polozky, 'vyber' => $vyber, 'mam' => $mam, 'chcem' => $chcem, 'smie_schvalit' => \in_array('stolove_hry.schvalit', $prava, true), 'filtrovane' => $filtrovane, 'zorad' => $zorad, 'opacne' => $opacne,
    'verejnost' => $id === null,
    'velkost' => (int)($zobrazenie['velkost'] ?? 0) ?: (int)$ponuky['nahlady_velkost'],
    'stlpce' => (int)($zobrazenie['stlpce'] ?? 0) ?: (int)$ponuky['nahlady_stlpce'],
    'spat' => $strana > 1 ? $adresa . '?' . \http_build_query($filter + ['strana' => $strana]) : $spat,
    'vlastnici' => $vlastnici, 'vsetci' => $vsetci, 'ponuka_vlastnikov' => $ponukaVlastnikov, 'smie_vlastnikov' => $smieVlastnikov, 'ja' => $id,
    'moze_zmazat' => \in_array('stolove_hry.zmazat', $prava, true),
    'moze_pridat' => \array_intersect(['stolove_hry.navrhnut', 'stolove_hry.upravit'], $prava) !== [],
    'str' => ['celkom' => $hry === [] ? 0 : (int)$hry[0]['celkom'], 'strana' => $strana, 'na_stranu' => $naStranu, 'adresa' => $adresa, 'filter' => $filter, 'param' => 'strana', 'bez_volby' => $id === null],
    'moje_skupiny' => $smieVlastnikov ? Hra::skupinyLudi($id) : [],
    'oznamenia' => $id === null ? [] : Db::vola('sp_stolove_hry_oznamenia', [$id]),
    'hlaska' => Hlaska::vezmi(),
    'uvod' => $uvod ?? null,
]);
