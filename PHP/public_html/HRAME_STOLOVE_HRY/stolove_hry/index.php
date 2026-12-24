<?php
declare(strict_types=1);

require __DIR__ . '/../../../data/HRAME_STOLOVE_HRY/src/zaklad.php';

use Hsh\Jadro\Db;
use Hsh\Jadro\DbChyba;
use Hsh\Jadro\Hlaska;
use Hsh\Jadro\Sablona;
use Hsh\Jadro\Strankovanie;
use Hsh\Jadro\Texty;
use Hsh\Pouzivatelia\Prava;
use Hsh\StoloveHry\Hra;

$id = Hra::prihlaseny();
$adresa = '/HRAME_STOLOVE_HRY/stolove_hry/index.php';
$hladaj = \is_string($_GET['hladaj'] ?? null) ? \mb_substr(\trim($_GET['hladaj']), 0, 100) : '';
$druh = Hra::idZAdresy('druh');
$hraci = Hra::idZAdresy('hraci');
$vyber = \in_array($_GET['vyber'] ?? '', ['mam', 'chcem', 'navrhy', 'koncepty'], true) ? (string)$_GET['vyber'] : '';
// vybraní vlastníci: len čísla, najviac 100; pri dvoch a viac sa dá žiadať, aby hru mali všetci
$vlastnici = [];
foreach (\array_slice((array)($_GET['vlastnik'] ?? []), 0, 100) as $v) {
    if (\is_string($v) && \preg_match('/^[1-9][0-9]{0,8}$/', $v) === 1) {
        $vlastnici[(int)$v] = (int)$v;
    }
}
$vlastnici = \array_values($vlastnici);
$prava = Prava::moje($id);
// bez práva na filter vlastníkov ostane len voľba „Len moje hry“ (kontroluje to aj databáza)
$smieVlastnikov = \in_array('stolove_hry.filter_vlastnikov', $prava, true);
if (!$smieVlastnikov) {
    $vlastnici = \in_array($id, $vlastnici, true) ? [$id] : [];
}
$vsetci = $vlastnici !== [] && ($_GET['vsetci'] ?? '') === '1' ? 1 : 0;
$strana = \max(1, \min(100000, (int)($_GET['strana'] ?? 1)));
$filter = \array_filter(['hladaj' => $hladaj, 'druh' => $druh ?: '', 'hraci' => $hraci ?: '', 'vyber' => $vyber, 'vsetci' => $vsetci ?: ''], static fn($v): bool => (string)$v !== '');
if ($vlastnici !== []) {
    $filter['vlastnik'] = $vlastnici;
}
$spat = $adresa . ($filter !== [] ? '?' . \http_build_query($filter) : '');
Strankovanie::spracuj($id, $spat);
$naStranu = Strankovanie::naStranu($id);

try {
    $hry = Db::vola('sp_stolove_hry_zoznam', [$id, $hladaj, $druh ?: null, $hraci ?: null, $vyber, $strana, $naStranu, $vlastnici === [] ? null : \json_encode($vlastnici), $vsetci]);
    $ponukaVlastnikov = $smieVlastnikov ? Db::vola('sp_stolove_hry_vlastnici', [$id]) : [];
    $druhy = Db::vola('sp_stolove_hry_druhy', [$id]);
} catch (DbChyba) {
    Sablona::vykresli('chyba', ['nadpis' => Texty::text('jadro.chyba.bez_opravnenia_nadpis'), 'sprava' => Texty::text('jadro.chyba.bez_opravnenia_sprava')], 403);
    exit;
}
if ($hry === [] && $strana > 1) {
    Sablona::presmeruj($spat);
}
Sablona::vykresli('stolove_hry_zoznam', [
    'nadpis' => Texty::text('stolove_hry.menu'),
    'hry' => $hry, 'druhy' => $druhy, 'hladaj' => $hladaj, 'druh' => $druh, 'hraci' => $hraci, 'vyber' => $vyber,
    'vlastnici' => $vlastnici, 'vsetci' => $vsetci, 'ponuka_vlastnikov' => $ponukaVlastnikov, 'smie_vlastnikov' => $smieVlastnikov, 'ja' => $id,
    'moze_pridat' => \array_intersect(['stolove_hry.navrhnut', 'stolove_hry.upravit'], $prava) !== [],
    'str' => ['celkom' => $hry === [] ? 0 : (int)$hry[0]['celkom'], 'strana' => $strana, 'na_stranu' => $naStranu, 'adresa' => $adresa, 'filter' => $filter, 'param' => 'strana'],
    'oznamenia' => Db::vola('sp_stolove_hry_oznamenia', [$id]),
    'hlaska' => Hlaska::vezmi(),
]);