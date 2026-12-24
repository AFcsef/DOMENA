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
$strana = \max(1, \min(100000, (int)($_GET['strana'] ?? 1)));
$filter = \array_filter(['hladaj' => $hladaj, 'druh' => $druh ?: '', 'hraci' => $hraci ?: '', 'vyber' => $vyber], static fn($v): bool => (string)$v !== '');
$spat = $adresa . ($filter !== [] ? '?' . \http_build_query($filter) : '');
Strankovanie::spracuj($id, $spat);
$naStranu = Strankovanie::naStranu($id);

try {
    $hry = Db::vola('sp_stolove_hry_zoznam', [$id, $hladaj, $druh ?: null, $hraci ?: null, $vyber, $strana, $naStranu]);
    $druhy = Db::vola('sp_stolove_hry_druhy', [$id]);
} catch (DbChyba) {
    Sablona::vykresli('chyba', ['nadpis' => Texty::text('jadro.chyba.bez_opravnenia_nadpis'), 'sprava' => Texty::text('jadro.chyba.bez_opravnenia_sprava')], 403);
    exit;
}
if ($hry === [] && $strana > 1) {
    Sablona::presmeruj($spat);
}
$prava = Prava::moje($id);
Sablona::vykresli('stolove_hry_zoznam', [
    'nadpis' => Texty::text('stolove_hry.menu'),
    'hry' => $hry, 'druhy' => $druhy, 'hladaj' => $hladaj, 'druh' => $druh, 'hraci' => $hraci, 'vyber' => $vyber,
    'moze_pridat' => \array_intersect(['stolove_hry.navrhnut', 'stolove_hry.upravit'], $prava) !== [],
    'str' => ['celkom' => $hry === [] ? 0 : (int)$hry[0]['celkom'], 'strana' => $strana, 'na_stranu' => $naStranu, 'adresa' => $adresa, 'filter' => $filter, 'param' => 'strana'],
    'oznamenia' => Db::vola('sp_stolove_hry_oznamenia', [$id]),
    'hlaska' => Hlaska::vezmi(),
]);