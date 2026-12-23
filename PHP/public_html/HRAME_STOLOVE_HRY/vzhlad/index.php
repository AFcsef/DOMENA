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
use Hsh\Jadro\Vzhlad;
use Hsh\Pouzivatelia\Prava;

$id = Relacia::vyzadujPrihlasenie();
if (!\in_array('vzhlad.upravit', Prava::moje($id), true)) {
    Sablona::vykresli('chyba', ['nadpis' => Texty::text('jadro.chyba.bez_opravnenia_nadpis'), 'sprava' => Texty::text('jadro.chyba.bez_opravnenia_sprava')], 403);
    exit;
}

$chyba = null;
$stav = 200;
$text = static fn(string $k): string => \is_string($_POST[$k] ?? null) ? \trim($_POST[$k]) : '';
if (($_SERVER['REQUEST_METHOD'] ?? '') === 'POST') {
    $farba = isset($_POST['povodna']) ? Vzhlad::POVODNA : \strtolower($text('farba'));
    if (!Csrf::over()) {
        $chyba = Texty::text('jadro.chyba.csrf');
        $stav = 400;
    } elseif (!Vzhlad::jeTvar($farba)) {
        $chyba = Texty::text('vzhlad.chyba_neplatna');
    } elseif (!Vzhlad::jeCitatelna($farba)) {
        $chyba = Texty::text('vzhlad.chyba_svetla');
    } else {
        $verzia = \preg_match('/^[0-9]{1,10}$/', $text('verzia')) === 1 ? (int)$text('verzia') : 0;
        try {
            // právo a súbeh overuje databáza
            Db::zmena('sp_vzhlad_zmen', [$id, $farba, $verzia]);
            Hlaska::nastav('role.ulozene');
            Sablona::presmeruj('/HRAME_STOLOVE_HRY/vzhlad/index.php');
        } catch (DbChyba $e) {
            $chyba = Texty::text(match ($e->kod()) {
                'PRISTUP_ZAMIETNUTY' => 'jadro.chyba.bez_opravnenia_sprava',
                'NEPLATNA_HODNOTA' => 'vzhlad.chyba_neplatna',
                'KONFLIKT_ZMENY' => 'nastavenia.chyba_konflikt',
                default => 'jadro.chyba.server_sprava',
            });
        }
    }
}
Sablona::vykresli('vzhlad', [
    'nadpis' => Texty::text('jadro.menu.vzhlad'),
    'vzhlad' => Vzhlad::nacitaj(),
    'chyba' => $chyba,
    'hlaska' => Hlaska::vezmi(),
], $stav);
