<?php
declare(strict_types=1);

require __DIR__ . '/../../data/HRAME_STOLOVE_HRY/src/zaklad.php';

use Hsh\Jadro\Csrf;
use Hsh\Jadro\Db;
use Hsh\Jadro\Relacia;
use Hsh\Jadro\Sablona;
use Hsh\Pouzivatelia\Nastavenie2fa;

$id = Relacia::vyzadujPrihlasenie();
$profil = Db::vola('sp_pouzivatelia_vyber_podla_id', [$id, $id])[0] ?? null;
if (!\is_array($profil)) {
    Sablona::presmeruj('/HRAME_STOLOVE_HRY/prihlasenie.php');
}
if ((int)$profil['dvojfaktor_zapnuty'] === 1) {
    Sablona::vykresli('chyba', ['nadpis' => 'Dvojfaktorové overenie', 'sprava' => 'Dvojfaktorové overenie je už zapnuté.']);
    exit;
}

$chyba = null;
$stav = 200;
if (($_SERVER['REQUEST_METHOD'] ?? '') === 'POST') {
    if (!Csrf::over()) {
        $chyba = 'Požiadavku sa nepodarilo overiť. Skúste to znova.';
        $stav = 400;
    } else {
        $kod = \is_string($_POST['kod'] ?? null) ? $_POST['kod'] : '';
        $v = Nastavenie2fa::potvrd($id, $kod);
        if ($v['chyba'] === null) {
            Sablona::vykresli('zalozne_kody', ['nadpis' => 'Záložné kódy', 'kody' => $v['kody']]);
            exit;
        }
        $chyba = $v['chyba'];
    }
}
$n = Nastavenie2fa::zacni((string)$profil['prihlasovacie_meno']);
Sablona::vykresli('nastavenie_2fa', ['nadpis' => 'Zapnutie dvojfaktorového overenia', 'chyba' => $chyba, 'tajomstvo' => $n], $stav);
