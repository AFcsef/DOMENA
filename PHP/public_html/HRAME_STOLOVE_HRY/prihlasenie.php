<?php
declare(strict_types=1);

require __DIR__ . '/../../data/HRAME_STOLOVE_HRY/src/zaklad.php';

use Hsh\Jadro\Csrf;
use Hsh\Jadro\DbChyba;
use Hsh\Jadro\Hlaska;
use Hsh\Jadro\Relacia;
use Hsh\Jadro\Sablona;
use Hsh\Jadro\Texty;
use Hsh\Pouzivatelia\Prihlasenie;

if (Relacia::id() !== null) {
    Sablona::presmeruj('/HRAME_STOLOVE_HRY/index.php');
}
$vseobecna = Texty::text('prihlasenie.chyba_vseobecna');
$chyba = null;
$stav = 200;

if (($_SERVER['REQUEST_METHOD'] ?? '') === 'POST') {
    if (!Csrf::over()) {
        $chyba = Texty::text('jadro.chyba.csrf');
        $stav = 400;
    } else {
        $meno = \is_string($_POST['meno'] ?? null) ? $_POST['meno'] : '';
        $heslo = \is_string($_POST['heslo'] ?? null) ? $_POST['heslo'] : '';
        try {
            $vysledok = Prihlasenie::spracuj($meno, $heslo, (string)($_SERVER['REMOTE_ADDR'] ?? ''),
                ($_POST['zostat'] ?? '') === '1', (string)($_SERVER['HTTP_USER_AGENT'] ?? ''));
        } catch (DbChyba) {
            $vysledok = Prihlasenie::ZLYHALO;
        }
        if ($vysledok === Prihlasenie::OK) {
            Sablona::presmeruj(Prihlasenie::ciel());
        }
        if ($vysledok === Prihlasenie::DVOJFAKTOR) {
            Sablona::presmeruj('/HRAME_STOLOVE_HRY/dvojfaktor.php');
        }
        $chyba = $vysledok === Prihlasenie::LIMIT ? Texty::text('jadro.chyba.prilis_pokusov') : $vseobecna;
        $stav = $vysledok === Prihlasenie::LIMIT ? 429 : 200;
    }
}
Sablona::vykresli('prihlasenie', ['nadpis' => Texty::text('prihlasenie.nadpis'), 'chyba' => $chyba, 'hlaska' => Hlaska::vezmi()], $stav);
