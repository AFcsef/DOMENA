<?php
declare(strict_types=1);

require __DIR__ . '/../../../data/HRAME_STOLOVE_HRY/src/zaklad.php';

use Hsh\Jadro\Csrf;
use Hsh\Jadro\Db;
use Hsh\Jadro\DbChyba;
use Hsh\Jadro\Hlaska;
use Hsh\Jadro\Sablona;
use Hsh\Jadro\Texty;
use Hsh\Pouzivatelia\Cerstve2fa;
use Hsh\Pouzivatelia\Prava;
use Hsh\StoloveHry\Hra;
use Hsh\StoloveHry\Subory;

$id = Hra::prihlaseny();
$adresa = '/HRAME_STOLOVE_HRY/stolove_hry/zmazane.php';
if (!\in_array('stolove_hry.zmazat', Prava::moje($id), true)) {
    Sablona::vykresli('chyba', ['nadpis' => Texty::text('jadro.chyba.bez_opravnenia_nadpis'), 'sprava' => Texty::text('jadro.chyba.bez_opravnenia_sprava')], 403);
    exit;
}
$chyba = null;
$stav = 200;
if (($_SERVER['REQUEST_METHOD'] ?? '') === 'POST') {
    $akcia = Hra::post('akcia');
    $druh = Hra::post('druh') === 'komponent' ? 'komponent' : 'hra';
    if (!Csrf::over()) {
        $chyba = Texty::text('jadro.chyba.csrf');
        $stav = 400;
    } else {
        try {
            // práva (aj čerstvý kód pri trvalom zmazaní) overuje databáza
            if ($akcia === 'obnov') {
                Db::zmena('sp_stolove_hry_obnov', [$id, $druh, Hra::postId('id')]);
                Hlaska::nastav('role.ulozene');
            } elseif ($akcia === 'natrvalo') {
                $polozka = Hra::postId('id');
                // zoznam súborov treba zistiť pred zmazaním, potom už záznamy neexistujú
                $subory = $druh === 'hra' ? \array_column(Db::vola('sp_stolove_hry_subory_hry', [$id, $polozka]), 'cesta') : [];
                Db::zmena('sp_stolove_hry_zmaz_natrvalo', [$id, $druh, $polozka, Cerstve2fa::krok($id, Hra::post('kod2fa'))]);
                foreach ($subory as $cesta) {
                    $nazov = \substr((string)$cesta, \strlen(Subory::ADRESA));
                    if ((int)(Db::vola('sp_stolove_hry_subor_volny', [$id, $cesta, $nazov])[0]['volny'] ?? 0) === 1) {
                        Subory::zmaz($nazov);
                    }
                }
                Hlaska::nastav('role.ulozene');
            }
            Sablona::presmeruj($adresa);
        } catch (DbChyba $e) {
            $chyba = Hra::chyba($e);
        }
    }
}
Sablona::vykresli('stolove_hry_zmazane', [
    'nadpis' => Texty::text('stolove_hry.kos_nadpis'),
    'polozky' => Db::vola('sp_stolove_hry_kos', [$id]),
    'chyba' => $chyba,
    'hlaska' => Hlaska::vezmi(),
], $stav);