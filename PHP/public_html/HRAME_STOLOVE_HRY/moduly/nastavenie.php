<?php
declare(strict_types=1);

require __DIR__ . '/../../../data/HRAME_STOLOVE_HRY/src/zaklad.php';

use Hsh\Jadro\Csrf;
use Hsh\Jadro\Db;
use Hsh\Jadro\DbChyba;
use Hsh\Jadro\Hlaska;
use Hsh\Jadro\ModulyKarty;
use Hsh\Jadro\Relacia;
use Hsh\Jadro\Sablona;
use Hsh\Jadro\Texty;
use Hsh\Pouzivatelia\Cerstve2fa;
use Hsh\Pouzivatelia\Prava;

$id = Relacia::vyzadujPrihlasenie();
$idNastavenia = \preg_match('/^[0-9]{1,10}$/', (string)($_GET['id'] ?? '')) === 1 ? (int)$_GET['id'] : 0;
$najdi = static function () use ($id, $idNastavenia): ?array {
    foreach (Db::vola('sp_nastavenia_zoznam', [$id]) as $r) {
        if ((int)$r['id'] === $idNastavenia) {
            return $r;
        }
    }
    return null;
};
$zakaz = static function (): never {
    Sablona::vykresli('chyba', ['nadpis' => Texty::text('jadro.chyba.bez_opravnenia_nadpis'), 'sprava' => Texty::text('jadro.chyba.bez_opravnenia_sprava')], 403);
    exit;
};
try {
    $nastavenie = $najdi();
} catch (DbChyba) {
    $zakaz();
}
if (!\in_array('nastavenia.spravovat', Prava::moje($id), true)) {
    $zakaz();
}
if ($nastavenie === null) {
    Sablona::vykresli('chyba', ['nadpis' => Texty::text('jadro.menu.moduly'), 'sprava' => Texty::text('nastavenia.chyba_neexistuje')], 404);
    exit;
}

$chyba = null;
$stav = 200;
$text = static fn(string $k): string => \is_string($_POST[$k] ?? null) ? \trim($_POST[$k]) : '';
if (($_SERVER['REQUEST_METHOD'] ?? '') === 'POST') {
    if (!Csrf::over()) {
        $chyba = Texty::text('jadro.chyba.csrf');
        $stav = 400;
    } elseif (\preg_match('/^-?[0-9]{1,9}$/', $text('hodnota')) !== 1) {
        $chyba = Texty::text('nastavenia.chyba_neplatne');
    } else {
        $verzia = \preg_match('/^[0-9]{1,10}$/', $text('verzia')) === 1 ? (int)$text('verzia') : 0;
        try {
            // rozsah, súbeh, právo aj čerstvý kód 2FA overuje databáza
            Db::zmena('sp_nastavenia_zmen', [$id, $nastavenie['kod'], (int)$text('hodnota'), $verzia, Cerstve2fa::krok($id, $text('kod2fa'))]);
            Hlaska::nastav('role.ulozene');
            Sablona::presmeruj('/HRAME_STOLOVE_HRY/moduly/index.php');
        } catch (DbChyba $e) {
            $chyba = Texty::text(match ($e->kod()) {
                'PRISTUP_ZAMIETNUTY' => 'jadro.chyba.bez_opravnenia_sprava',
                'NEPLATNA_HODNOTA' => 'nastavenia.chyba_neplatne',
                'NASTAVENIE_NEEXISTUJE' => 'nastavenia.chyba_neexistuje',
                'KONFLIKT_ZMENY' => 'nastavenia.chyba_konflikt',
                'DVOJFAKTOR_POTREBNY' => 'role.chyba_2fa_potrebne',
                'OVERENIE_2FA' => 'nastavenie_2fa.chyba_kod',
                default => 'jadro.chyba.server_sprava',
            });
            $nastavenie = $najdi() ?? $nastavenie; // čerstvá verzia pri konflikte
        }
    }
}
// úprava priamo v riadku: chyba sa ukáže na zozname s otvoreným riadkom
if ($chyba !== null && isset($_POST['vriadku'])) {
    Sablona::vykresli('moduly', ModulyKarty::data($id) + [
        'otvoreny' => '',
        'nadpis' => Texty::text('jadro.menu.moduly'),
        'nastavenia' => Db::vola('sp_nastavenia_zoznam', [$id]),
        'hlaska' => null,
        'chyba' => $chyba,
        'otvorene' => $idNastavenia,
        'moze_menit' => true,
    ], $stav);
    exit;
}
Sablona::vykresli('nastavenie', [
    'nadpis' => (string)$nastavenie['nazov'],
    'nastavenie' => $nastavenie,
    'chyba' => $chyba,
], $stav);
