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

// Osobný vzhľad: každý prihlásený mení len svoje nastavenie (identita je z relácie, nie z formulára).
$id = Relacia::vyzadujPrihlasenie();

$chyba = null;
$stav = 200;
$otvorene = '';
$text = static fn(string $k): string => \is_string($_POST[$k] ?? null) ? \trim($_POST[$k]) : '';

if (($_SERVER['REQUEST_METHOD'] ?? '') === 'POST') {
    // úprava jedného riadku: ostatné voľby sa doplnia z uložených
    $otvorene = $text('pole');
    if ($otvorene !== '') {
        $akt = Vzhlad::osobne($id);
        foreach ([...Vzhlad::OSOBNE, 'farba'] as $pole) {
            if ($pole !== $otvorene) {
                $_POST[$pole] = (string)$akt[$pole];
            }
        }
        if ($otvorene !== 'animacie') {
            $_POST['animacie'] = $akt['animacie'] ? '1' : '0';
        }
        if ($otvorene !== 'odkazy') {
            $_POST['odkazy'] = $akt['odkazy_nova_karta'] ? '1' : '0';
        }
    }
    $predvolene = isset($_POST['povodne']);
    $hodnota = static fn(string $k): ?string => $predvolene || $text($k) === '' ? null : $text($k);
    if (!Csrf::over()) {
        $chyba = Texty::text('jadro.chyba.csrf');
        $stav = 400;
    } else {
        try {
            // povolené hodnoty a farby overuje databáza
            Db::zmena('sp_vzhlad_osobny_zmen', [$id, $hodnota('rezim'), $hodnota('velkost'), $hodnota('hustota'), $hodnota('farba'),
                $predvolene || $text('animacie') !== '0' ? 1 : 0,
                $predvolene || $text('odkazy') !== '0' ? 1 : 0]);
            Hlaska::nastav('role.ulozene');
            Sablona::presmeruj('/HRAME_STOLOVE_HRY/vzhlad/moj.php');
        } catch (DbChyba $e) {
            $chyba = Texty::text(match ($e->kod()) {
                'PRISTUP_ZAMIETNUTY' => 'jadro.chyba.bez_opravnenia_sprava',
                'NEPLATNA_HODNOTA' => 'vzhlad.chyba_neplatna',
                default => 'jadro.chyba.server_sprava',
            });
        }
    }
}

Sablona::vykresli('vzhlad_moj', [
    'nadpis' => Texty::text('profil.menu_vzhlad'),
    'osobne' => Vzhlad::osobne($id),
    'web' => Vzhlad::nacitaj(),
    'otvorene' => $chyba !== null ? $otvorene : '',
    'chyba' => $chyba,
    'hlaska' => Hlaska::vezmi(),
], $stav);
