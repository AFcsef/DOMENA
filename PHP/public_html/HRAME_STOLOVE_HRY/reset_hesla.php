<?php
declare(strict_types=1);

require __DIR__ . '/../../data/HRAME_STOLOVE_HRY/src/zaklad.php';

use Hsh\Jadro\Csrf;
use Hsh\Jadro\Hlaska;
use Hsh\Jadro\Sablona;
use Hsh\Jadro\Texty;
use Hsh\Pouzivatelia\Overenie;
use Hsh\Pouzivatelia\Prihlasenie;

$post = ($_SERVER['REQUEST_METHOD'] ?? '') === 'POST';
$text = static fn(array $odkial, string $k): string => \is_string($odkial[$k] ?? null) ? $odkial[$k] : '';
$token = $text($post ? $_POST : $_GET, 't');
$chyba = null;
$stav = 200;
if (!Overenie::formatTokenu($token)) {
    Sablona::vykresli('chyba', ['nadpis' => Texty::text('heslo.nove_nastavit'), 'sprava' => Texty::text('overenie.chyba_odkaz')], 404);
    exit;
}
if ($post) {
    $ip = (string)($_SERVER['REMOTE_ADDR'] ?? '');
    if (!Csrf::over()) {
        $chyba = Texty::text('jadro.chyba.csrf');
        $stav = 400;
    } elseif (Prihlasenie::prekrocenyLimit($ip)) {
        $chyba = Texty::text('jadro.chyba.prilis_pokusov');
        $stav = 429;
    } else {
        $chyba = Overenie::resetuj($token, $text($_POST, 'heslo'), $text($_POST, 'heslo2'), $ip);
        if ($chyba === null) {
            Hlaska::nastav('heslo.obnova_hotova');
            Sablona::presmeruj('/HRAME_STOLOVE_HRY/prihlasenie.php');
        }
    }
}
Sablona::vykresli('nove_heslo', ['nadpis' => Texty::text('heslo.nove_nastavit'), 'token' => $token, 'chyba' => $chyba], $stav);
