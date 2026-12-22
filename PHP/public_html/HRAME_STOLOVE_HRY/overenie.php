<?php
declare(strict_types=1);

require __DIR__ . '/../../data/HRAME_STOLOVE_HRY/src/zaklad.php';

use Hsh\Jadro\Csrf;
use Hsh\Jadro\Hlaska;
use Hsh\Jadro\Sablona;
use Hsh\Jadro\Texty;
use Hsh\Pouzivatelia\Overenie;

$text = static fn(array $odkial, string $k): string => \is_string($odkial[$k] ?? null) ? $odkial[$k] : '';
$token = $text($_GET, 't');
$chyba = null;
$stav = 200;
if ($token !== '' && !Overenie::formatTokenu($token)) {
    $chyba = Texty::text('overenie.chyba_odkaz');
    $token = '';
}
if (($_SERVER['REQUEST_METHOD'] ?? '') === 'POST') {
    $token = '';
    if (!Csrf::over()) {
        $chyba = Texty::text('jadro.chyba.csrf');
        $stav = 400;
    } elseif ($text($_POST, 'akcia') === 'potvrd') {
        if (Overenie::potvrd($text($_POST, 't'))) {
            Hlaska::nastav('overenie.hotovo');
            Sablona::presmeruj(\Hsh\Jadro\Relacia::id() !== null ? '/HRAME_STOLOVE_HRY/profil.php' : '/HRAME_STOLOVE_HRY/prihlasenie.php');
        }
        $chyba = Texty::text('overenie.chyba_odkaz');
    } else {
        Overenie::posliOdkaz($text($_POST, 'email'), 'registracia');
        Hlaska::nastav('overenie.novy_odkaz_hotovo'); // rovnaká odpoveď, či účet existuje alebo nie
        Sablona::presmeruj('/HRAME_STOLOVE_HRY/overenie.php');
    }
}
Sablona::vykresli('overenie', [
    'nadpis' => Texty::text('overenie.nadpis'),
    'token' => $token,
    'chyba' => $chyba,
    'hlaska' => Hlaska::vezmi(),
], $stav);
