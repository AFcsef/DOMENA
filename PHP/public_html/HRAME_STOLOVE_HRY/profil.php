<?php
declare(strict_types=1);

require __DIR__ . '/../../data/HRAME_STOLOVE_HRY/src/zaklad.php';

use Hsh\Jadro\Csrf;
use Hsh\Jadro\Db;
use Hsh\Jadro\Hlaska;
use Hsh\Jadro\Relacia;
use Hsh\Jadro\Sablona;
use Hsh\Jadro\Texty;
use Hsh\Pouzivatelia\Email;
use Hsh\Pouzivatelia\Prihlasenie;
use Hsh\Pouzivatelia\Profil;
use Hsh\Pouzivatelia\StavOverenia;

$id = Relacia::vyzadujPrihlasenie();
$sukromie = \Hsh\Jadro\ModulySukromie::zoznam($id);
$chyba = null;
$stav = 200;
$text = static fn(string $k): string => \is_string($_POST[$k] ?? null) ? $_POST[$k] : '';
// časti profilu sú samostatné pohľady (ako položky správy), nie kotvy na jednej stránke
$casti = ['udaje' => 'profil.menu_udaje', 'zabezpecenie' => 'profil.menu_zabezpecenie', 'opravnenia' => 'uvod.prava_nadpis'];
$cast = \is_string($_GET['cast'] ?? null) && isset($casti[$_GET['cast']]) ? $_GET['cast'] : 'udaje';
// prepínač súkromia modulu (napr. kto vidí moju zbierku)
if (($_SERVER['REQUEST_METHOD'] ?? '') === 'POST' && $text('akcia') === 'sukromie') {
    $m = $sukromie[$text('modul')] ?? null;
    if ($m !== null && Csrf::over()) {
        Db::zmena($m['uloz'], [$id, $text('zapnute') === '1' ? 1 : 0]);
        Hlaska::nastav('role.ulozene');
    }
    Sablona::presmeruj('/HRAME_STOLOVE_HRY/profil.php');
}
if (($_SERVER['REQUEST_METHOD'] ?? '') === 'POST') {
    $cast = \in_array($text('akcia'), ['heslo', 'vypni2fa', 'telefon'], true) ? 'zabezpecenie' : 'udaje';
}
if (($_SERVER['REQUEST_METHOD'] ?? '') === 'POST') {
    $ip = (string)($_SERVER['REMOTE_ADDR'] ?? '');
    $akcia = $text('akcia');
    if (!Csrf::over()) {
        $chyba = Texty::text('jadro.chyba.csrf');
        $stav = 400;
    } elseif (Prihlasenie::prekrocenyLimit($ip)) {
        $chyba = Texty::text('jadro.chyba.prilis_pokusov');
        $stav = 429;
    } elseif (!\in_array($akcia, ['meno', 'email', 'vypni2fa', 'heslo', 'zalozny', 'zalozny_odstran', 'telefon'], true)) {
        $chyba = Texty::text('heslo.chyba_zmena_zlyhala');
        $stav = 400;
    } else {
        [$chyba, $hlaska] = match ($akcia) {
            'meno' => [Profil::zmenMeno($id, $text('zobrazene_meno')), 'role.ulozene'],
            'email' => [Profil::zmenEmail($id, $text('sucasne'), $text('email'), $text('kod'), $ip), 'profil.email_hotovo'],
            'heslo' => [\Hsh\Pouzivatelia\Overenie::zmenHeslo($id, $text('sucasne'), $text('heslo'), $text('heslo2'), $ip), 'heslo.zmena_hotova'],
            'vypni2fa' => [Profil::vypni2fa($id, $text('sucasne'), $text('kod'), $ip), 'nastavenie_2fa.vypnute'],
            'telefon' => [Profil::zmenTelefon($id, $text('sucasne'), $text('kod'), $ip), ''],
            'zalozny' => [Email::pridajZalozny($id, $text('sucasne'), $text('email'), $text('kod'), $ip), 'profil.zalozny_hotovo'],
            'zalozny_odstran' => [Email::odstranZalozny($id, $text('sucasne'), $text('kod'), $ip), 'profil.zalozny_odstraneny'],
        };
        if ($chyba === null && $akcia === 'telefon') {
            Sablona::presmeruj('/HRAME_STOLOVE_HRY/nastavenie_2fa.php');
        }
        if ($chyba === null) {
            // pripomienka v riadku, že žiadosť o overenie odišla; adresu zadal sám prihlásený, nič tým neprezradíme
            if ($akcia === 'email' || $akcia === 'zalozny') {
                $_SESSION['caka_email'][$akcia] = \strtolower(\trim($text('email')));
            } elseif ($akcia === 'zalozny_odstran') {
                unset($_SESSION['caka_email']['zalozny']);
            }
            Hlaska::nastav($hlaska);
            Sablona::presmeruj('/HRAME_STOLOVE_HRY/profil.php' . ($cast === 'udaje' ? '' : '?cast=' . $cast));
        }
    }
}
$profil = Db::vola('sp_pouzivatelia_vyber_podla_id', [$id, $id])[0] ?? null;
if (!\is_array($profil)) {
    Sablona::presmeruj('/HRAME_STOLOVE_HRY/prihlasenie.php');
}
$pravaRady = Db::vola('sp_pouzivatelia_efektivne_prava', [$id, $id]);
$prava = \array_column($pravaRady, 'kod');
Sablona::vykresli('profil', [
    'nadpis' => Texty::text($casti[$cast]),
    'cast' => $cast,
    'profil' => $profil,
    'sukromie' => $cast === 'udaje' ? \array_map(static fn(array $m): array => $m + ['zapnute' => (int)(Db::vola($m['citaj'], [$id])[0]['zapnute'] ?? 0)], $sukromie) : [],
    'otvorene' => $chyba !== null && \is_string($_POST['akcia'] ?? null) ? $_POST['akcia'] : '',
    'cakajuce_roly' => StavOverenia::cakajuceRoly($id),
    'prava_rady' => $pravaRady,
    'role_nazvy' => \Hsh\Pouzivatelia\Simulacia::aktualna()['nazov']
        ?? \implode(', ', \array_column(Db::vola('sp_pouzivatelia_role_zoznam', [$id, $id]), 'nazov')),
    'zalozny' => Email::zalozny($id),
    'caka' => (array)($_SESSION['caka_email'] ?? []),    'moze_zalozny' => \in_array('pouzivatelia.zalozny_email', $prava, true),
    'chyba' => $chyba,
    'hlaska' => Hlaska::vezmi(),
    'zariadenia' => $cast === 'zabezpecenie' ? \Hsh\Pouzivatelia\Prihlasenia::zoznam($id) : [],
], $stav);
