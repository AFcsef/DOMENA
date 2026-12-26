<?php
declare(strict_types=1);

require __DIR__ . '/../../../data/HRAME_STOLOVE_HRY/src/zaklad.php';

use Hsh\Jadro\Csrf;
use Hsh\Jadro\Db;
use Hsh\Jadro\DbChyba;
use Hsh\Jadro\Hlaska;
use Hsh\Jadro\Relacia;
use Hsh\Jadro\Sablona;
use Hsh\Jadro\Texty;

// Zobrazenie modulu (záložka, súčasť iného modulu, na stránke pred/za ním). Hodnoty a právo stráži procedúra.
$id = Relacia::vyzadujPrihlasenie();
if (($_SERVER['REQUEST_METHOD'] ?? '') !== 'POST') {
    Sablona::presmeruj('/HRAME_STOLOVE_HRY/moduly/index.php');
}
$pole = static fn(string $n): string => \is_string($_POST[$n] ?? null) ? \mb_substr($_POST[$n], 0, 100) : '';
$kod = $pole('modul');
$chyba = 'jadro.chyba.csrf';
if (Csrf::over() && \is_string($_POST['rozlozenie'] ?? null)) {
    // celé rozloženie naraz (tlačidlo Uložiť): jedna transakcia, hodnoty a právo stráži procedúra
    try {
        $nove = \strlen($_POST['rozlozenie']) <= 20000 ? \json_decode($_POST['rozlozenie'], true) : null;
        $sucasne = \array_column(Db::vola('sp_komponenty_moduly', [$id]), null, 'kod');
        $polozky = [];
        foreach (\is_array($nove) ? $nove : [] as $r) {
            if (\is_array($r) && \is_string($r['m'] ?? null) && isset($sucasne[$r['m']]) && \is_string($r['z'] ?? null) && \is_string($r['h'] ?? null) && \is_string($r['n'] ?? null)) {
                $polozky[$r['m']] = [\mb_substr($r['z'], 0, 10), \mb_substr($r['h'], 0, 40), \mb_substr($r['n'], 0, 100)];
            }
        }
        if (\count($polozky) !== \count($sucasne)) {
            throw new DbChyba('NEPLATNA_HODNOTA');
        }
        $prazdne = \is_string($_POST['prazdne'] ?? null) && \strlen($_POST['prazdne']) <= 5000 ? $_POST['prazdne'] : null;
        $odmietnute = null;
        Db::transakcia(static function () use ($id, $polozky, $sucasne, $prazdne, &$odmietnute): void {
            $uloz = static fn(string $m, string $z, string $h, string $n, ?string $pred) => Db::vola('sp_komponenty_nastav_zobrazenie', [$id, $m, $z, $h, $n, 0, $pred]);
            try {
                // najprv sa rozpoja vnorené moduly, potom sa všetky uložia v novom poradí
                foreach ($sucasne as $m => $s) {
                    if ($s['zobrazenie'] !== 'zalozka') {
                        $uloz((string)$m, 'zalozka', '', $polozky[$m][2], null);
                    }
                }
                foreach ($polozky as $m => [$z, $h, $n]) {
                    $uloz((string)$m, $z, $h, $n, '*');
                }
                Db::vola('sp_prazdne_zalozky_nastav', [$id, $prazdne]);
            } catch (DbChyba $e) {
                if ($e->kod() !== 'PRISTUP_ZAMIETNUTY') {
                    throw $e;
                }
                $odmietnute = $e; // zápis o odmietnutí v audite ostane
            }
        });
        if ($odmietnute !== null) {
            throw $odmietnute;
        }
        Hlaska::nastav('role.ulozene');
        Sablona::presmeruj('/HRAME_STOLOVE_HRY/moduly/rozlozenie.php');
    } catch (DbChyba) {
        $chyba = 'jadro.chyba.bez_opravnenia_sprava';
    }
} elseif (Csrf::over()) {
    try {
        Db::zmena('sp_komponenty_nastav_zobrazenie', [$id, $kod, $pole('zobrazenie'), $pole('hostitel'), $pole('nazov'), \max(-1, \min(1, (int)$pole('posun'))), $pole('pred') === '' ? null : $pole('pred')]);
        Hlaska::nastav('role.ulozene');
        Sablona::presmeruj('/HRAME_STOLOVE_HRY/moduly/rozlozenie.php');
    } catch (DbChyba) {
        $chyba = 'jadro.chyba.bez_opravnenia_sprava';
    }
}
Sablona::vykresli('chyba', ['nadpis' => Texty::text('jadro.chyba.bez_opravnenia_nadpis'), 'sprava' => Texty::text($chyba)], 403);
