<?php
declare(strict_types=1);

require __DIR__ . '/../../data/HRAME_STOLOVE_HRY/src/zaklad.php';

use Hsh\Jadro\Relacia;
use Hsh\Jadro\Sablona;
use Hsh\Jadro\Texty;

// hlavná stránka je verejná a čistá; prihlásený na nej vidí len upozornenia k svojmu účtu
if (Relacia::id() === null) {
    // verejnosti sa zobrazí modul, ktorý je hlavnou stránkou a má verejný pohľad
    $zapnute = \array_column(\Hsh\Jadro\Db::vola('sp_komponenty_aktivne'), 'kod');
    foreach (\glob(HSH_DATA . '/src/*/menu.php') ?: [] as $subor) {
        $m = require $subor;
        if (!empty($m['domov']) && !empty($m['verejne']) && \in_array($m['kod'], $zapnute, true)) {
            require __DIR__ . '/' . $m['cesta'];
            exit;
        }
    }
    Sablona::vykresli('uvod', ['nadpis' => Texty::text('jadro.menu.uvod')]);
    exit;
}
$id = Relacia::vyzadujPrihlasenie();
$profil = \Hsh\Jadro\Db::vola('sp_pouzivatelia_vyber_podla_id', [$id, $id])[0] ?? [];
$uvod = [
    'dvojfaktor_zapnuty' => (int)($profil['dvojfaktor_zapnuty'] ?? 0) === 1,
    'cakajuce_roly' => \Hsh\Pouzivatelia\StavOverenia::cakajuceRoly($id),
    'predchadzajuce_prihlasenie' => \is_string($_SESSION['predchadzajuce_prihlasenie'] ?? null) ? $_SESSION['predchadzajuce_prihlasenie'] : null,
];

// modul, ktorý je hlavnou stránkou (v menu.php má "domov"), sa zobrazí priamo na úvode; upozornenia k účtu ostanú navrchu
foreach (\glob(HSH_DATA . '/src/*/menu.php') ?: [] as $subor) {
    $m = require $subor;
    if (!empty($m['domov']) && \in_array($m['pravo'], \Hsh\Pouzivatelia\Prava::moje($id), true)) {
        require __DIR__ . '/' . $m['cesta'];
        exit;
    }
}
Sablona::vykresli('uvod', ['nadpis' => Texty::text('jadro.menu.uvod')] + $uvod);
