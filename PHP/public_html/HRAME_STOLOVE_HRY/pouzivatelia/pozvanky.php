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
use Hsh\Pouzivatelia\Pozvanky;
use Hsh\Pouzivatelia\Prava;

$id = Relacia::vyzadujPrihlasenie();
$strana = \max(1, \min(100000, (int)($_GET['strana'] ?? 1)));
$naStranu = \Hsh\Jadro\Strankovanie::naStranu($id);
$adresa = '/HRAME_STOLOVE_HRY/pouzivatelia/pozvanky.php';
\Hsh\Jadro\Strankovanie::spracuj($id, $adresa);
$chyba = null;
$stav = 200;
$hodnoty = ['email' => '', 'meno' => '', 'uvod' => null];

if (($_SERVER['REQUEST_METHOD'] ?? '') === 'POST') {
    if (!Csrf::over()) {
        $chyba = Texty::text('jadro.chyba.csrf');
        $stav = 400;
    } else {
        $text = static fn(string $k): string => \is_string($_POST[$k] ?? null) ? \trim($_POST[$k]) : '';
        try {
            if ($text('akcia') === 'zrus') {
                $idPozvanky = \preg_match('/^[0-9]{1,10}$/', $text('id')) === 1 ? (int)$text('id') : 0;
                Db::zmena('sp_pozvanky_zrus', [$id, $idPozvanky]);
                Hlaska::nastav('pozvanky.zrusena');
            } else {
                // text pozvánky ostáva len v tejto požiadavke (pri chybe sa vráti do formulára)
                $hodnoty = ['email' => $text('email'), 'meno' => $text('meno'), 'uvod' => $text('uvod')];
                Pozvanky::posli($id, $hodnoty['email'], $hodnoty['meno'], $hodnoty['uvod']);
                Hlaska::nastav('pozvanky.odoslana');
            }
            Sablona::presmeruj('/HRAME_STOLOVE_HRY/pouzivatelia/pozvanky.php');
        } catch (DbChyba $e) {
            $chyba = Texty::text(Pozvanky::chybaKluc($e->kod()));
        }
    }
}
try {
    $riadky = Db::vola('sp_pozvanky_zoznam', [$id, $strana, $naStranu]);
} catch (DbChyba) {
    Sablona::vykresli('chyba', ['nadpis' => Texty::text('jadro.chyba.bez_opravnenia_nadpis'), 'sprava' => Texty::text('jadro.chyba.bez_opravnenia_sprava')], 403);
    exit;
}
if ($riadky === [] && $strana > 1) {
    Sablona::presmeruj($adresa);
}
Sablona::vykresli('pozvanky', [
    'str' => ['celkom' => $riadky === [] ? 0 : (int)$riadky[0]['celkom'], 'strana' => $strana, 'na_stranu' => $naStranu, 'adresa' => $adresa, 'filter' => [], 'param' => 'strana'],
    'nadpis' => Texty::text('jadro.menu.pozvanky'),
    'riadky' => $riadky,
    'celkom' => $riadky === [] ? 0 : (int)$riadky[0]['celkom'],
    'strana' => $strana,
    'na_stranu' => $naStranu,
    'hodnoty' => $hodnoty,
    'moze_vytvorit' => \in_array('pouzivatelia.pozyvat', Prava::moje($id), true),
    'chyba' => $chyba,
    'hlaska' => Hlaska::vezmi(),
], $stav);
