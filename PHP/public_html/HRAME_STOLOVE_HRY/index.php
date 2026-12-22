<?php
declare(strict_types=1);

require __DIR__ . '/../../data/HRAME_STOLOVE_HRY/src/zaklad.php';

use Hsh\Jadro\Relacia;
use Hsh\Jadro\Sablona;
use Hsh\Jadro\Texty;
use Hsh\Pouzivatelia\Prava;

$id = Relacia::vyzadujPrihlasenie();
$prava = Prava::moje($id);
$profil = \Hsh\Jadro\Db::vola('sp_pouzivatelia_vyber_podla_id', [$id, $id])[0] ?? [];
Sablona::vykresli('uvod', [
    'nadpis' => Texty::text('jadro.menu.uvod'),
    'prava' => $prava,
    'dvojfaktor_zapnuty' => (int)($profil['dvojfaktor_zapnuty'] ?? 0) === 1,
    'cakajuce_roly' => \Hsh\Pouzivatelia\StavOverenia::cakajuceRoly($id),
    'predchadzajuce_prihlasenie' => \is_string($_SESSION['predchadzajuce_prihlasenie'] ?? null) ? $_SESSION['predchadzajuce_prihlasenie'] : null,
    'moze_zobrazit' => \in_array('pouzivatelia.zobrazit', $prava, true),
]);
