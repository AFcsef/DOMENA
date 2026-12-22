<?php
declare(strict_types=1);

require __DIR__ . '/../../data/HRAME_STOLOVE_HRY/src/zaklad.php';

use Hsh\Jadro\Csrf;
use Hsh\Jadro\Hlaska;
use Hsh\Jadro\Relacia;
use Hsh\Jadro\Sablona;
use Hsh\Jadro\Texty;
use Hsh\Pouzivatelia\Overenie;
use Hsh\Pouzivatelia\Prihlasenie;

$id = Relacia::vyzadujPrihlasenie();
$chyba = null;
$stav = 200;
if (($_SERVER['REQUEST_METHOD'] ?? '') === 'POST') {
    $text = static fn(string $k): string => \is_string($_POST[$k] ?? null) ? $_POST[$k] : '';
    $ip = (string)($_SERVER['REMOTE_ADDR'] ?? '');
    if (!Csrf::over()) {
        $chyba = Texty::text('jadro.chyba.csrf');
        $stav = 400;
    } elseif (Prihlasenie::prekrocenyLimit($ip)) {
        $chyba = Texty::text('jadro.chyba.prilis_pokusov');
        $stav = 429;
    } else {
        $chyba = Overenie::zmenHeslo($id, $text('sucasne'), $text('heslo'), $text('heslo2'), $ip);
        if ($chyba === null) {
            Hlaska::nastav('heslo.zmena_hotova');
            Sablona::presmeruj('/HRAME_STOLOVE_HRY/zmena_hesla.php');
        }
    }
}
Sablona::vykresli('nove_heslo', ['nadpis' => Texty::text('heslo.zmenit'), 'token' => null, 'chyba' => $chyba, 'hlaska' => Hlaska::vezmi()], $stav);
