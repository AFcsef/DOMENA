<?php
declare(strict_types=1);

require __DIR__ . '/../../data/HRAME_STOLOVE_HRY/src/zaklad.php';

use Hsh\Jadro\Csrf;
use Hsh\Jadro\DbChyba;
use Hsh\Jadro\Relacia;
use Hsh\Jadro\Sablona;
use Hsh\Jadro\Texty;
use Hsh\Pouzivatelia\Prihlasenie;

if (Relacia::cakanie2fa() === null) {
    Sablona::presmeruj('/HRAME_STOLOVE_HRY/prihlasenie.php');
}
$chyba = null;
$stav = 200;
if (($_SERVER['REQUEST_METHOD'] ?? '') === 'POST') {
    if (!Csrf::over()) {
        $chyba = Texty::text('jadro.chyba.csrf');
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
        $chyba = $vysledok === Prihlasenie::LIMIT ? Texty::text('jadro.chyba.prilis_pokusov') : Texty::text('dvojfaktor.chyba_kod');
        $stav = $vysledok === Prihlasenie::LIMIT ? 429 : 200;
    }
}
Sablona::vykresli('dvojfaktor', ['nadpis' => Texty::text('dvojfaktor.nadpis'), 'chyba' => $chyba], $stav);
