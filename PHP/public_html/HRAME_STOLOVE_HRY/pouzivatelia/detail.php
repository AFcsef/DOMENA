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
use Hsh\Pouzivatelia\Email;
use Hsh\Pouzivatelia\Nastavenie2fa;
use Hsh\Pouzivatelia\OznamenieRoly;
use Hsh\Pouzivatelia\Prava;
use Hsh\Pouzivatelia\Role;

$id = Relacia::vyzadujPrihlasenie();
$cislo = static fn(mixed $v): int => \is_string($v) && \preg_match('/^[0-9]{1,10}$/', $v) === 1 ? (int)$v : 0;
$idPouz = $cislo($_GET['id'] ?? '');
try {
    $profil = Db::vola('sp_pouzivatelia_vyber_podla_id', [$id, $idPouz])[0] ?? null;
    $rolePouz = Db::vola('sp_pouzivatelia_role_zoznam', [$id, $idPouz]);
    $vsetkyRole = Db::vola('sp_role_zoznam', [$id]);
} catch (DbChyba) {
    Sablona::vykresli('chyba', ['nadpis' => Texty::text('jadro.chyba.bez_opravnenia_nadpis'), 'sprava' => Texty::text('jadro.chyba.bez_opravnenia_sprava')], 403);
    exit;
}
if (!\is_array($profil)) {
    Sablona::vykresli('chyba', ['nadpis' => Texty::text('jadro.menu.pouzivatelia'), 'sprava' => Texty::text('detail.chyba_pouzivatel')], 404);
    exit;
}
$mozeSpravovat = \in_array('pouzivatelia.spravovat', Prava::moje($id), true);
$nazvy = [];
foreach ($vsetkyRole as $r) {
    $nazvy[(int)$r['id']] = (string)$r['nazov'];
}
// vlastnú adresu si každý mení v profile; ďalšie obmedzenia stráži databáza
$mozeEmail = $idPouz !== $id && \in_array('pouzivatelia.email_zmenit', Prava::moje($id), true);
$moze2fa = $idPouz !== $id && \in_array('pouzivatelia.reset_2fa', Prava::moje($id), true);
$chyba = null;
$stav = 200;
$potvrdenie = null;
if (($_SERVER['REQUEST_METHOD'] ?? '') === 'POST' && $moze2fa && ($_POST['akcia'] ?? '') === 'zrus2fa') {
    if (!Csrf::over()) {
        $chyba = Texty::text('jadro.chyba.csrf');
        $stav = 400;
    } else {
        $chyba = Nastavenie2fa::zrusSpravcom($id, $idPouz, \is_string($_POST['kod2fa'] ?? null) ? \trim($_POST['kod2fa']) : '');
        if ($chyba === null) {
            Hlaska::nastav('detail.dvojfaktor_zruseny');
            Sablona::presmeruj('/HRAME_STOLOVE_HRY/pouzivatelia/detail.php?id=' . $idPouz);
        }
    }
} elseif (($_SERVER['REQUEST_METHOD'] ?? '') === 'POST' && $mozeEmail && ($_POST['akcia'] ?? '') === 'email') {
    if (!Csrf::over()) {
        $chyba = Texty::text('jadro.chyba.csrf');
        $stav = 400;
    } else {
        $chyba = Email::zmenSpravcom($id, $idPouz, \is_string($_POST['email'] ?? null) ? $_POST['email'] : '',
            \is_string($_POST['kod2fa'] ?? null) ? \trim($_POST['kod2fa']) : '');
        if ($chyba === null) {
            Hlaska::nastav('detail.email_hotovo');
            Sablona::presmeruj('/HRAME_STOLOVE_HRY/pouzivatelia/detail.php?id=' . $idPouz);
        }
    }
} elseif (($_SERVER['REQUEST_METHOD'] ?? '') === 'POST' && $mozeSpravovat) {
    if (!Csrf::over()) {
        $chyba = Texty::text('jadro.chyba.csrf');
        $stav = 400;
    } else {
        $akcia = \is_string($_POST['akcia'] ?? null) ? $_POST['akcia'] : '';
        $stara = $cislo($_POST['stara'] ?? '');
        $nova = $cislo($_POST['nova'] ?? '');
        $kod = \is_string($_POST['kod2fa'] ?? null) ? \trim($_POST['kod2fa']) : '';
        if ($akcia === 'vyber' && $stara > 0 && $nova > 0 && $stara !== $nova && isset($nazvy[$stara], $nazvy[$nova])) {
            // krok 1: dialóg Áno/Nie (bez predvolenej voľby); kód 2FA sa spotrebuje až v kroku 2
            $potvrdenie = ['stara' => $stara, 'nova' => $nova, 'kod2fa' => $kod, 'stara_nazov' => $nazvy[$stara], 'nova_nazov' => $nazvy[$nova]];
        } elseif ($akcia === 'vymen' && \in_array($_POST['oznamit'] ?? '', ['ano', 'nie'], true) && isset($nazvy[$stara], $nazvy[$nova])) {
            try {
                Db::zmena('sp_pouzivatelia_role_vymen', [$id, $idPouz, $stara, $nova, Cerstve2fa::krok($id, $kod)]);
                $kluc = 'detail.rola_zmenena';
                if ($_POST['oznamit'] === 'ano') {
                    $kluc = OznamenieRoly::posli($id, $idPouz, $nazvy[$nova]) ? 'detail.oznamenie_odoslane' : 'detail.oznamenie_zlyhalo';
                }
                if ($kluc !== 'detail.oznamenie_zlyhalo') {
                    foreach (Db::vola('sp_pouzivatelia_role_zoznam', [$id, $idPouz]) as $r) {
                        if ((int)$r['id'] === $nova && (int)$r['obmedzena'] === 1) {
                            $kluc = 'detail.rola_caka';
                        }
                    }
                }
                Hlaska::nastav($kluc);
                Sablona::presmeruj('/HRAME_STOLOVE_HRY/pouzivatelia/detail.php?id=' . $idPouz);
            } catch (DbChyba $e) {
                $chyba = Texty::text(Role::chybaKluc($e->kod()));
            }
        } else {
            $chyba = Texty::text('role.chyba_neplatne');
        }
    }
}
$priradene = [];
foreach ($rolePouz as $r) {
    $priradene[(int)$r['id']] = true;
}
foreach ($rolePouz as $r) {
    unset($priradene[(int)$r['id_role_nahradza']]); // výmena čakajúcej roly späť na pôvodnú = zrušenie zmeny
}
$volne = \array_values(\array_filter($vsetkyRole, static fn(array $r): bool => (int)$r['aktivna'] === 1 && !isset($priradene[(int)$r['id']])));
Sablona::vykresli('detail', [
    'nadpis' => (string)$profil['prihlasovacie_meno'],
    'profil' => $profil,
    'role_pouzivatela' => $rolePouz,
    'volne_role' => $volne,
    'prava' => Db::vola('sp_pouzivatelia_efektivne_prava', [$id, $idPouz]),
    'moze_spravovat' => $mozeSpravovat,
    'moze_email' => $mozeEmail && (int)$profil['aktivny'] === 1,
    'moze_2fa' => $moze2fa && (int)$profil['aktivny'] === 1 && (int)$profil['dvojfaktor_zapnuty'] === 1,
    'potvrdenie' => $potvrdenie,
    'vlastny' => $idPouz === $id,
    'otvorene' => $chyba !== null && \is_string($_POST['akcia'] ?? null) ? $_POST['akcia'] : '',
    'chyba' => $chyba,
    'hlaska' => Hlaska::vezmi(),
], $stav);
