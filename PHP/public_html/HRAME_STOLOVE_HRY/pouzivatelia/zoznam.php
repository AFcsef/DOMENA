<?php
declare(strict_types=1);

require __DIR__ . '/../../../data/HRAME_STOLOVE_HRY/src/zaklad.php';

use Hsh\Jadro\Db;
use Hsh\Jadro\DbChyba;
use Hsh\Jadro\Relacia;
use Hsh\Jadro\Sablona;
use Hsh\Jadro\Texty;
use Hsh\Pouzivatelia\Prava;

$id = Relacia::vyzadujPrihlasenie();

$hladaj = \is_string($_GET['hladaj'] ?? null) ? \mb_substr(\trim($_GET['hladaj']), 0, 100) : '';
$aktivnyText = ($_GET['aktivny'] ?? '') === '1' ? '1' : (($_GET['aktivny'] ?? '') === '0' ? '0' : '');
$strana = \max(1, \min(100000, (int)($_GET['strana'] ?? 1)));
$naStranu = \Hsh\Jadro\Strankovanie::naStranu($id);
$adresa = '/HRAME_STOLOVE_HRY/pouzivatelia/zoznam.php';
$filter = \array_filter(['hladaj' => $hladaj, 'aktivny' => $aktivnyText], static fn(string $v): bool => $v !== '');
\Hsh\Jadro\Strankovanie::spracuj($id, $adresa . ($filter !== [] ? '?' . \http_build_query($filter) : ''));

try {
    $riadky = Db::vola('sp_pouzivatelia_zoznam', [$id, $hladaj, $aktivnyText === '' ? null : (int)$aktivnyText, $strana, $naStranu]);
} catch (DbChyba) {
    Sablona::vykresli('chyba', ['nadpis' => Texty::text('jadro.chyba.bez_opravnenia_nadpis'), 'sprava' => Texty::text('jadro.chyba.bez_opravnenia_sprava')], 403);
    exit;
}
// strana za koncom (napr. po zmene filtra) vedie na prvú
if ($riadky === [] && $strana > 1) {
    Sablona::presmeruj($adresa . ($filter !== [] ? '?' . \http_build_query($filter) : ''));
}
Sablona::vykresli('zoznam', [
    'str' => ['celkom' => $riadky === [] ? 0 : (int)$riadky[0]['celkom'], 'strana' => $strana, 'na_stranu' => $naStranu, 'adresa' => $adresa, 'filter' => $filter, 'param' => 'strana'],
    'hlaska' => \Hsh\Jadro\Hlaska::vezmi(),
    'nadpis' => Texty::text('jadro.menu.pouzivatelia'),
    'riadky' => $riadky,
    'celkom' => $riadky === [] ? 0 : (int)$riadky[0]['celkom'],
    'strana' => $strana,
    'na_stranu' => $naStranu,
    'hladaj' => $hladaj,
    'aktivny_text' => $aktivnyText,
    'moze_zobrazit' => \in_array('pouzivatelia.zobrazit', Prava::moje($id), true),
]);
