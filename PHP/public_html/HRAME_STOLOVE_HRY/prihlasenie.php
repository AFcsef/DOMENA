<?php
declare(strict_types=1);

require __DIR__ . '/../../data/HRAME_STOLOVE_HRY/src/zaklad.php';

use Hsh\Jadro\Csrf;
use Hsh\Jadro\DbChyba;
use Hsh\Jadro\Relacia;
use Hsh\Jadro\Sablona;
use Hsh\Pouzivatelia\Prihlasenie;

if (Relacia::id() !== null) {
    Sablona::presmeruj('/HRAME_STOLOVE_HRY/index.php');
}
$vseobecna = 'Prihlásenie sa nepodarilo. Skontrolujte údaje a skúste to znova.';
$chyba = null;
$stav = 200;

if (($_SERVER['REQUEST_METHOD'] ?? '') === 'POST') {
    if (!Csrf::over()) {
        $chyba = 'Požiadavku sa nepodarilo overiť. Skúste to znova.';
        $stav = 400;
    } else {
        $meno = \is_string($_POST['meno'] ?? null) ? $_POST['meno'] : '';
        $heslo = \is_string($_POST['heslo'] ?? null) ? $_POST['heslo'] : '';
        try {
            $vysledok = Prihlasenie::spracuj($meno, $heslo, (string)($_SERVER['REMOTE_ADDR'] ?? ''));
        } catch (DbChyba) {
            $vysledok = Prihlasenie::ZLYHALO;
        }
        if ($vysledok === Prihlasenie::OK) {
            Sablona::presmeruj('/HRAME_STOLOVE_HRY/index.php');
        }
        if ($vysledok === Prihlasenie::DVOJFAKTOR) {
            Sablona::presmeruj('/HRAME_STOLOVE_HRY/dvojfaktor.php');
        }
        $chyba = $vysledok === Prihlasenie::LIMIT ? 'Príliš veľa pokusov. Skúste to neskôr.' : $vseobecna;
        $stav = $vysledok === Prihlasenie::LIMIT ? 429 : 200;
    }
}
Sablona::vykresli('prihlasenie', ['nadpis' => 'Prihlásenie', 'chyba' => $chyba], $stav);
