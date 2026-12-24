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

if (Relacia::id() !== null) {
    Sablona::vykresli('chyba', ['nadpis' => Texty::text('registracia.nadpis'), 'sprava' => Texty::text('registracia.chyba_prihlaseny')], 409);
    exit;
}
$post = ($_SERVER['REQUEST_METHOD'] ?? '') === 'POST';
$text = static fn(string $k): string => \is_string($_POST[$k] ?? null) ? $_POST[$k] : '';
$token = $post ? $text('t') : (\is_string($_GET['t'] ?? null) ? $_GET['t'] : '');
$ip = (string)($_SERVER['REMOTE_ADDR'] ?? '');
$chyba = null;
$stav = 200;
if (!Overenie::formatTokenu($token)) {
    Sablona::vykresli('chyba', ['nadpis' => Texty::text('registracia.nadpis'), 'sprava' => Texty::text('registracia.chyba_pozvanka')], 404);
    exit;
}
if ($post) {
    if (!Csrf::over()) {
        $chyba = Texty::text('jadro.chyba.csrf');
        $stav = 400;
    } elseif (Prihlasenie::prekrocenyLimit($ip)) {
        $chyba = Texty::text('jadro.chyba.prilis_pokusov');
        $stav = 429;
    } else {
        $chyba = Overenie::zaregistruj($token, $text('meno'), $text('heslo'), $text('heslo2'), $ip, $text('chce_2fa') === '1');
        if ($chyba === null) {
            Hlaska::nastav('registracia.hotovo');
            Sablona::presmeruj('/HRAME_STOLOVE_HRY/overenie.php');
        }
    }
}
Sablona::vykresli('registracia', [
    'nadpis' => Texty::text('registracia.nadpis'),
    'token' => $token,
    'meno' => \trim($text('meno')),
    'chce_2fa' => !$post || $text('chce_2fa') === '1',
    'chyba' => $chyba,
], $stav);
