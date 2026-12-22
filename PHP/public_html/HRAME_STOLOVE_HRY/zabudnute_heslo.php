<?php
declare(strict_types=1);

require __DIR__ . '/../../data/HRAME_STOLOVE_HRY/src/zaklad.php';

use Hsh\Jadro\Csrf;
use Hsh\Jadro\Hlaska;
use Hsh\Jadro\Sablona;
use Hsh\Jadro\Texty;
use Hsh\Pouzivatelia\Overenie;

$chyba = null;
$stav = 200;
if (($_SERVER['REQUEST_METHOD'] ?? '') === 'POST') {
    if (!Csrf::over()) {
        $chyba = Texty::text('jadro.chyba.csrf');
        $stav = 400;
    } else {
        Overenie::posliOdkaz(\is_string($_POST['email'] ?? null) ? $_POST['email'] : '', 'reset_hesla');
        Hlaska::nastav('heslo.zabudnute_hotovo'); // rovnaká odpoveď, či účet existuje alebo nie
        Sablona::presmeruj('/HRAME_STOLOVE_HRY/zabudnute_heslo.php');
    }
}
Sablona::vykresli('zabudnute_heslo', ['nadpis' => Texty::text('heslo.zabudnute'), 'chyba' => $chyba, 'hlaska' => Hlaska::vezmi()], $stav);
