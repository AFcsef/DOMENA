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
use Hsh\Pouzivatelia\Cerstve2fa;
use Hsh\Pouzivatelia\Prava;
use Hsh\Pouzivatelia\Role;
$id = Relacia::vyzadujPrihlasenie();
$idRole = \preg_match('/^[0-9]{1,10}$/', (string)($_GET['id'] ?? '')) === 1 ? (int)$_GET['id'] : null;
$rola = null;
try {
    if ($idRole !== null) {
        $rola = Role::najdi($id, $idRole);
        if ($rola === null) {
            Sablona::vykresli('chyba', ['nadpis' => Texty::text('jadro.menu.roly'), 'sprava' => Texty::text('role.chyba_neexistuje')], 404);
            exit;
        }
    } else {
        Db::vola('sp_role_zoznam', [$id]); // kontrola práva na zobrazenie
    }
} catch (DbChyba) {
    Sablona::vykresli('chyba', ['nadpis' => Texty::text('jadro.chyba.bez_opravnenia_nadpis'), 'sprava' => Texty::text('jadro.chyba.bez_opravnenia_sprava')], 403);
    exit;
}
$chyba = null;
$stav = 200;
$hodnoty = [];
$text = static fn(string $k): string => \is_string($_POST[$k] ?? null) ? \trim($_POST[$k]) : '';
if (($_SERVER['REQUEST_METHOD'] ?? '') === 'POST') {
    if (!Csrf::over()) {
        $chyba = Texty::text('jadro.chyba.csrf');
        $stav = 400;
    } else {
        $akcia = $text('akcia');
        $verzia = \preg_match('/^[0-9]{1,10}$/', $text('verzia')) === 1 ? (int)$text('verzia') : 0;
        $hodnoty = ['kod' => $text('kod'), 'nazov' => $text('nazov'), 'popis' => (string)\preg_replace('/\s*[\r\n]+\s*/', ' ', $text('popis'))];
        try {
            if ($rola === null && $akcia === 'uloz') {
                $novy = Db::zmena('sp_role_pridaj', [$id, $hodnoty['kod'], $hodnoty['nazov'], $hodnoty['popis'] === '' ? null : $hodnoty['popis']]);
                Hlaska::nastav('role.pridana');
                Sablona::presmeruj('/HRAME_STOLOVE_HRY/pouzivatelia/rola.php?id=' . (int)($novy[0]['id'] ?? 0));
            } elseif ($rola !== null && $akcia === 'uloz') {
                Db::zmena('sp_role_zmen', [$id, $idRole, $hodnoty['nazov'], $hodnoty['popis'] === '' ? null : $hodnoty['popis'], $verzia]);
                Hlaska::nastav('role.ulozene');
                Sablona::presmeruj(isset($_POST['vriadku']) ? '/HRAME_STOLOVE_HRY/pouzivatelia/role.php' : '/HRAME_STOLOVE_HRY/pouzivatelia/rola.php?id=' . $idRole);
            } elseif ($rola !== null && $akcia === 'overenie') {
                Db::zmena('sp_role_overenie_nastav', [$id, $idRole, $text('overenie'), $verzia, Cerstve2fa::krok($id, $text('kod2fa'))]);
                Hlaska::nastav('role.ulozene');
                Sablona::presmeruj('/HRAME_STOLOVE_HRY/pouzivatelia/rola.php?id=' . $idRole);
            } elseif ($rola !== null && \in_array($akcia, ['aktivuj', 'deaktivuj', 'zmaz'], true)) {
                $krok = $akcia === 'aktivuj' ? null : Cerstve2fa::krok($id, $text('kod2fa'));
                if ($akcia === 'zmaz') {
                    Db::zmena('sp_role_zmaz', [$id, $idRole, $verzia, $krok]);
                    Hlaska::nastav('role.zmazana');
                    Sablona::presmeruj('/HRAME_STOLOVE_HRY/pouzivatelia/role.php');
                }
                Db::zmena('sp_role_nastav_aktivna', [$id, $idRole, $akcia === 'aktivuj' ? 1 : 0, $verzia, $krok]);
                Hlaska::nastav('role.ulozene');
                Sablona::presmeruj('/HRAME_STOLOVE_HRY/pouzivatelia/rola.php?id=' . $idRole);
            }
        } catch (DbChyba $e) {
            $chyba = Texty::text(Role::chybaKluc($e->kod()));
            if ($rola !== null) {
                $rola = Role::najdi($id, (int)$idRole) ?? $rola; // čerstvá verzia pri konflikte
            }
        }
    }
}
$nova = $rola === null;
// zoznam povolených práv roly priamo na jej stránke (podľa komponentov, ako „Moje oprávnenia“)
$pravaRoly = [];
if (!$nova) {
    try {
        foreach (Db::vola('sp_matica_nacitaj', [$id, $idRole]) as $p) {
            if ((int)$p['povolene'] === 1) {
                $pravaRoly[] = ['kod' => $p['pravo_kod'], 'nazov' => $p['pravo_nazov'], 'popis' => $p['pravo_popis'],
                    'komponent_kod' => $p['komponent_kod'], 'komponent_nazov' => $p['komponent_nazov']];
            }
        }
    } catch (DbChyba) {
        $pravaRoly = null; // bez práva na maticu sa zoznam neukáže
    }
}Sablona::vykresli('role_formular', [
    'nadpis' => Texty::text($nova ? 'role.formular_nova' : 'role.formular_uprava'),
    'rola' => $rola,
    'prava_roly' => $pravaRoly,
    'hodnoty' => $hodnoty,
    'chyba' => $chyba,
    'hlaska' => Hlaska::vezmi(),
    'otvorene' => $chyba !== null && \is_string($_POST['akcia'] ?? null) ? $_POST['akcia'] . (isset($_POST['pole']) && $_POST['pole'] === 'popis' ? '_popis' : '') : '',
    'moze_spravovat' => \in_array('pouzivatelia.spravovat', Prava::moje($id), true),
], $stav);