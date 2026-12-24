<?php
declare(strict_types=1);

require __DIR__ . '/../../data/HRAME_STOLOVE_HRY/src/zaklad.php';

use Hsh\Jadro\Csrf;
use Hsh\Jadro\Db;
use Hsh\Jadro\Relacia;
use Hsh\Jadro\Sablona;
use Hsh\Jadro\Texty;
use Hsh\Pouzivatelia\Nastavenie2fa;
use Hsh\Pouzivatelia\StavOverenia;

$id = Relacia::vyzadujPrihlasenie(true);
$profil = Db::vola('sp_pouzivatelia_vyber_podla_id', [$id, $id])[0] ?? null;
if (!\is_array($profil)) {
    Sablona::presmeruj('/HRAME_STOLOVE_HRY/prihlasenie.php');
}
if ((int)$profil['dvojfaktor_zapnuty'] === 1 && !\Hsh\Pouzivatelia\Profil::menitTelefon($id)) {
    Sablona::vykresli('chyba', ['nadpis' => Texty::text('nastavenie_2fa.nadpis_uz_zapnute'), 'sprava' => Texty::text('nastavenie_2fa.chyba_uz_zapnute')]);
    exit;
}

$chyba = null;
$stav = 200;
// krok sprievodcu; po odoslaní kódu ostáva na overení
$post = ($_SERVER['REQUEST_METHOD'] ?? '') === 'POST';
$zadany = \is_string($_GET['krok'] ?? null) ? $_GET['krok'] : '1';
$krok = $post ? 3 : (\in_array($zadany, ['1', '2', '3'], true) ? (int)$zadany : 1);
if (($_SERVER['REQUEST_METHOD'] ?? '') === 'POST') {
    if (!Csrf::over()) {
        $chyba = Texty::text('jadro.chyba.csrf');
        $stav = 400;
    } else {
        $kod = \is_string($_POST['kod'] ?? null) ? $_POST['kod'] : '';
        $v = Nastavenie2fa::potvrd($id, $kod);
        if ($v['chyba'] === null) {
            StavOverenia::zabudni();
            Sablona::vykresli('zalozne_kody', ['nadpis' => Texty::text('zalozne_kody.titulok'), 'kody' => $v['kody']]);
            exit;
        }
        $chyba = Texty::text($v['chyba']);
        if (\in_array($v['chyba'], ['nastavenie_2fa.chyba_vyprsalo', 'nastavenie_2fa.chyba_limit'], true)) {
            $krok = 2; // vzniklo nové tajomstvo, účet v aplikácii treba pridať znova
        }
    }
}
$n = Nastavenie2fa::zacni((string)$profil['prihlasovacie_meno']);
$povinne = StavOverenia::zablokovany($id);
$roly = StavOverenia::cakajuceRoly($id);
$vyzva = $povinne ? Texty::text('nastavenie_2fa.povinne_spravca') : ($roly !== '' ? Texty::text('profil.rola_obmedzena', ['rola' => $roly]) : null);
Sablona::vykresli('nastavenie_2fa', ['vyzva' => $vyzva, 'mozno_odlozit' => !$povinne, 'krok' => $krok, 'nadpis' => Texty::text('nastavenie_2fa.nadpis'), 'chyba' => $chyba, 'tajomstvo' => $n], $stav);
