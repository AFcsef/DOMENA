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
$zadane = null; // pri chybe ostanú vo formulári vybrané hodnoty
$text = static fn(string $k): string => \is_string($_POST[$k] ?? null) ? \trim($_POST[$k]) : '';

$otvorene = '';
if (($_SERVER['REQUEST_METHOD'] ?? '') === 'POST') {
    // úprava jedného riadku: ostatné hodnoty sa doplnia z uložených
    $otvorene = $text('pole');
    if ($otvorene !== '') {
        $akt = Vzhlad::nacitaj();
        foreach (\array_keys(Vzhlad::PREDVOLENE) as $pole) {
            if ($pole !== $otvorene) {
                $_POST[$pole] = $akt[$pole];
            }
        }
        if ($otvorene !== 'nazov') {
            $_POST['nazov'] = Texty::text('jadro.web.nazov');
        }
        if ($otvorene !== 'povolene') {
            $_POST['povolene'] = $akt['povolene_farby'];
        }
        if ($otvorene !== 'logo') {
            unset($_FILES['logo'], $_POST['logo_odstranit']);
        }
    }
    $predvolene = isset($_POST['povodne']);
    $zadane = [];
    foreach (Vzhlad::PREDVOLENE as $pole => $hodnota) {
        $zadane[$pole] = $predvolene ? $hodnota : \strtolower($text($pole));
    }
    $nazov = $predvolene ? Texty::text('jadro.web.nazov') : $text('nazov');
    $vybrane = \is_array($_POST['povolene'] ?? null) ? \array_filter($_POST['povolene'], 'is_string') : [];
    $povolene = \implode(',', $predvolene ? \array_keys(Vzhlad::PALETA) : \array_intersect(\array_keys(Vzhlad::PALETA), $vybrane));
    $logoAkcia = 0;
    $logo = null;
    $subor = $_FILES['logo'] ?? null;
    $maSubor = !$predvolene && \is_array($subor) && ($subor['error'] ?? null) !== UPLOAD_ERR_NO_FILE;
    if (!$predvolene && isset($_POST['logo_odstranit'])) {
        $logoAkcia = 2;
    }
    if ($maSubor) {
        $png = null;
        if (($subor['error'] ?? null) === UPLOAD_ERR_OK && \is_string($subor['tmp_name'] ?? null) && \is_uploaded_file($subor['tmp_name'])) {
            $data = \file_get_contents($subor['tmp_name'], false, null, 0, Vzhlad::LOGO_MAX_BAJTOV + 1);
            $png = \is_string($data) ? Vzhlad::vycistiPng($data) : null;
        }
        $logoAkcia = 1;
        $logo = $png === null ? null : \base64_encode($png);
    }

    if (!Csrf::over()) {
        $chyba = Texty::text('jadro.chyba.csrf');
        $stav = 400;
    } elseif (!Vzhlad::jeTvar($zadane['farba']) || !Vzhlad::jeTvar($zadane['pozadie'])
        || \array_filter(Vzhlad::VOLBY, static fn(array $volby, string $pole): bool => !isset($volby[$zadane[$pole]]), ARRAY_FILTER_USE_BOTH) !== []) {
        $chyba = Texty::text('vzhlad.chyba_neplatna');
    } elseif (!Vzhlad::jeCitatelna($zadane['farba'])) {
        $chyba = Texty::text('vzhlad.chyba_svetla');
    } elseif (!Vzhlad::jeSvetlePozadie($zadane['pozadie'])) {
        $chyba = Texty::text('vzhlad.chyba_pozadie');
    } elseif (\mb_strlen($nazov) < 2 || \mb_strlen($nazov) > 60 || \preg_match('/[<>{}\p{C}]/u', $nazov) !== 0) {
        $chyba = Texty::text('vzhlad.chyba_nazov');
    } elseif ($logoAkcia === 1 && $logo === null) {
        $chyba = Texty::text('vzhlad.chyba_logo');
    } else {
        $verzia = \preg_match('/^[0-9]{1,10}$/', $text('verzia')) === 1 ? (int)$text('verzia') : 0;
        try {
            // právo, povolené voľby a súbeh overuje databáza
            Db::transakcia(static function () use ($id, $zadane, $nazov, $logoAkcia, $logo, $verzia, $povolene): void {
                Db::vola('sp_vzhlad_zmen', [$id, $zadane['farba'], $zadane['pozadie'], $zadane['rezim'], $zadane['pismo'], $zadane['velkost'],
                    $zadane['zaoblenie'], $zadane['hustota'], $nazov, $logoAkcia, $logo, $verzia]);
                Db::vola('sp_vzhlad_farby_povol', [$id, $povolene]);
            });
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

$vzhlad = Vzhlad::nacitaj();
$hodnoty = $vzhlad;
if ($zadane !== null) {
    foreach ($zadane as $pole => $h) {
        if (isset(Vzhlad::VOLBY[$pole]) ? isset(Vzhlad::VOLBY[$pole][$h]) : Vzhlad::jeTvar($h)) {
            $hodnoty[$pole] = $h;
        }
    }
}
if ($zadane !== null) {
    $hodnoty['povolene_farby'] = $povolene === '' ? [] : \explode(',', $povolene);
}
Sablona::vykresli('vzhlad', [
    'ulozene' => $vzhlad,
    'nazov_zadany' => $zadane !== null ? $nazov : Texty::text('jadro.web.nazov'),
    'otvorene' => $chyba !== null ? $otvorene : '',
    'nadpis' => Texty::text('jadro.menu.vzhlad'),
    'hodnoty' => $hodnoty,
    'nazov_webu' => Texty::text('jadro.web.nazov'),
    'chyba' => $chyba,
    'hlaska' => Hlaska::vezmi(),
], $stav);
