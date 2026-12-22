<?php
declare(strict_types=1);

require __DIR__ . '/../../data/HRAME_STOLOVE_HRY/src/zaklad.php';

use Hsh\Jadro\Csrf;
use Hsh\Jadro\DbChyba;
use Hsh\Jadro\Relacia;
use Hsh\Jadro\Sablona;
use Hsh\Pouzivatelia\Prihlasenie;

if (Relacia::cakanie2fa() === null) {
    Sablona::presmeruj('/HRAME_STOLOVE_HRY/prihlasenie.php');
}
$chyba = null;
$stav = 200;
if (($_SERVER['REQUEST_METHOD'] ?? '') === 'POST') {
    if (!Csrf::over()) {
        $chyba = 'Požiadavku sa nepodarilo overiť. Skúste to znova.';
        $stav = 400;
    } else {
        $kod = \is_string($_POST['kod'] ?? null) ? \trim($_POST['kod']) : '';
        try {
            $vysledok = Prihlasenie::overDvojfaktor(
                $kod,
                (string)($_SERVER['REMOTE_ADDR'] ?? ''),
                ($_POST['zapamataj'] ?? '') === '1',
                (string)($_SERVER['HTTP_USER_AGENT'] ?? '')
            );
        } catch (DbChyba) {
            $vysledok = Prihlasenie::ZLYHALO;
        }
        if ($vysledok === Prihlasenie::OK) {
            Sablona::presmeruj('/HRAME_STOLOVE_HRY/index.php');
        }
        if (Relacia::cakanie2fa() === null) {
            Sablona::presmeruj('/HRAME_STOLOVE_HRY/prihlasenie.php');
        }
        $chyba = $vysledok === Prihlasenie::LIMIT ? 'Príliš veľa pokusov. Skúste to neskôr.' : 'Kód nie je správny.';
        $stav = $vysledok === Prihlasenie::LIMIT ? 429 : 200;
    }
}
Sablona::vykresli('dvojfaktor', ['nadpis' => 'Overenie kódom', 'chyba' => $chyba], $stav);
