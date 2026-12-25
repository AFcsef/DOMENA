<?php
declare(strict_types=1);

require __DIR__ . '/../../../data/HRAME_STOLOVE_HRY/src/zaklad.php';

use Hsh\Jadro\Csrf;
use Hsh\Jadro\Db;
use Hsh\Jadro\DbChyba;
use Hsh\Jadro\Hlaska;
use Hsh\Jadro\Sablona;
use Hsh\Jadro\Texty;
use Hsh\Pouzivatelia\Prava;
use Hsh\StoloveHry\Hra;
use Hsh\StoloveHry\Subory;

// editor priebežne ukladá rozpracovanú hru, preto smie skript volať tento web (len na tejto stránke)
\Hsh\Jadro\Hlavicky::posli(true);
$id = Hra::prihlaseny();
$auto = Hra::post('auto') === '1';
$odpoved = static function (array $o): never {
    \header('Content-Type: application/json; charset=UTF-8');
    echo \json_encode($o, JSON_UNESCAPED_UNICODE);
    exit;
};
$idHry = Hra::idZAdresy();
$data = null;
$zakaz = static function (): never {
    Sablona::vykresli('chyba', ['nadpis' => Texty::text('jadro.chyba.bez_opravnenia_nadpis'), 'sprava' => Texty::text('jadro.chyba.bez_opravnenia_sprava')], 403);
    exit;
};
if ($idHry === 0) {
    if (\array_intersect(['stolove_hry.navrhnut', 'stolove_hry.upravit'], Prava::moje($id)) === []) {
        $zakaz();
    }
} else {
    $data = Hra::nacitaj($id, $idHry) ?? Hra::nenajdena();
    if ((int)$data['hra']['moze_upravit'] !== 1) {
        $zakaz();
    }
}

$chyba = null;
$existujuca = null;
$stav = 200;
$cast = '';
$zoznam = null;
if (($_SERVER['REQUEST_METHOD'] ?? '') === 'POST') {
    $akcia = Hra::post('akcia');
    $cast = \in_array(Hra::post('cast'), ['komponenty', 'sekcie', 'polozky', 'prilohy', 'vazby', 'obrazky'], true) ? Hra::post('cast') : '';
    if (!Csrf::over()) {
        $chyba = Texty::text('jadro.chyba.csrf');
        $stav = 400;
    } elseif ($akcia === 'nahlad_zoznam') {
        // nič sa neukladá: upravený text sa len ukáže s náhľadom
        $zoznam = Hra::upravZoznam(\mb_substr((string)($_POST['zoznam'] ?? ''), 0, 20000));
    } elseif ($akcia === 'priloha' && $idHry !== 0 && Subory::poslany('subor') && ($nahraty = Subory::prijmi($_FILES['subor'])) === null) {
        $chyba = Texty::text('stolove_hry.chyba_subor', ['velkost' => Subory::najviac()]);
        $stav = 400;
    } elseif (\in_array(Hra::post('raz'), $_SESSION['raz'] ?? [], true)) {
        // ten istý formulár odoslaný druhý raz (dvojklik, opakované odoslanie): už je uložený
        Sablona::presmeruj('/HRAME_STOLOVE_HRY/stolove_hry/uprava.php?id=' . $idHry . '&cast=' . $cast . ($cast !== '' ? '#' . $cast : ''));
    } else {
        // úprava existujúceho riadku prejde, len ak ho medzitým nikto nezmenil ani nezmazal
        $casti = ['komponent' => 'komponenty', 'sekcia' => 'sekcie', 'polozka' => 'polozky', 'priloha' => 'prilohy'];
        $over = isset($casti[$akcia]) && Hra::postId('id_riadku') !== null
            ? ['sp_stolove_hry_riadok_over', [$id, $idHry, $casti[$akcia], Hra::postId('id_riadku'), Hra::post('otlacok')]] : null;
        $b = static fn(string $k): ?int => \preg_match('/^[0-9]{1,6}$/', Hra::post($k)) === 1 ? (int)Hra::post($k) : null;
        // súbory pred zmenou; tie, ktoré po nej už nič nepoužíva, sa zmažú
        $stareSubory = \in_array($akcia, ['zmazat_riadok', 'priloha', 'zrusit_zmeny'], true) ? \array_column($data['prilohy'] ?? [], 'cesta') : [];
        try {
            // práva, rozsahy a príslušnosť riadkov k hre overuje databáza
            switch ($idHry === 0 && $akcia !== 'zaklad' ? '' : $akcia) {
                case 'zaklad':
                    // priama úprava zverejnenej hry sa zapíše do histórie verzií
                    $pred = $data !== null && (int)$data['hra']['stav'] === 2 ? $data : null;
                    $novy = (int)Db::zmena('sp_stolove_hry_uloz', [$id, $idHry ?: null, Hra::udajeZPostu(), $b('verzia') ?? 0])[0];
                    if ($pred !== null && ($po = Hra::nacitaj($id, $novy)) !== null) {
                        Db::zmena('sp_stolove_hry_verzia_uloz', [$id, $novy, $id, Hra::zmenyNaZapis(Hra::zmeny($pred, $po))]);
                    }
                    if ($auto) {
                        $ulozena = Hra::nacitaj($id, $novy);
                        $odpoved(['ok' => true, 'id' => $novy, 'verzia' => (int)($ulozena['hra']['verzia'] ?? 0)]);
                    }
                    Hlaska::nastav('role.ulozene');
                    Sablona::presmeruj('/HRAME_STOLOVE_HRY/stolove_hry/uprava.php?id=' . $novy);
                    // no break
                case 'odoslat':
                    Db::zmena('sp_stolove_hry_stav', [$id, $idHry, 1, \mb_substr(Hra::post('poznamka'), 0, 500)]);
                    Hlaska::nastav('stolove_hry.poslana');
                    Sablona::presmeruj('/HRAME_STOLOVE_HRY/stolove_hry/ziadosti.php?cast=cakajuce&id=' . $idHry);
                    // no break
                case 'len_pre_mna':
                    Db::zmena('sp_stolove_hry_stav', [$id, $idHry, 3, '']);
                    break;
                case 'zrusit_zmeny':
                    $povodna = (int)($data['hra']['povodna'] ?? 0);
                    Db::zmena('sp_stolove_hry_kopia_zrus', [$id, $idHry]);
                    Subory::zmazVolne($id, $stareSubory);
                    Hlaska::nastav('role.ulozene');
                    Sablona::presmeruj('/HRAME_STOLOVE_HRY/stolove_hry/hra.php?id=' . $povodna);
                    // no break
                case 'komponent':
                    $pocet = Hra::post('pocet') === '' ? null : ($b('pocet') ?? -1);
                    Db::zmena('sp_stolove_hry_komponent_uloz', [$id, $idHry, Hra::postId('id_riadku'), Hra::postId('id_nad'), Hra::post('druh'), Hra::post('nazov') !== '' ? Hra::post('nazov') : Hra::post('existujuci'), $pocet, Hra::post('viac') === '1' ? 1 : 0], $over);
                    break;
                case 'vloz_zoznam':
                    $zoznam = Hra::upravZoznam(\mb_substr((string)($_POST['zoznam'] ?? ''), 0, 20000));
                    Db::zmena('sp_stolove_hry_komponenty_vloz', [$id, $idHry, (string)\json_encode(Hra::riadkyZoznamu($zoznam), JSON_UNESCAPED_UNICODE | JSON_THROW_ON_ERROR)]);
                    break;
                case 'sekcia':
                    Db::zmena('sp_stolove_hry_sekcia_uloz', [$id, $idHry, Hra::postId('id_riadku'), Hra::post('nadpis'), Hra::post('uvod'), Hra::post('stlpce') === '2' ? 2 : 1, Hra::post('obrazok_vedla') === '1' ? 1 : 0], $over);
                    break;
                case 'polozka':
                    Db::zmena('sp_stolove_hry_polozka_uloz', [$id, $idHry, Hra::postId('id_riadku'), Hra::postId('id_sekcie'), Hra::post('nazov'), Hra::post('text'), Hra::postId('id_prilohy')], $over);
                    break;
                case 'priloha':
                    Db::zmena('sp_stolove_hry_priloha_uloz', [$id, $idHry, Hra::postId('id_riadku'), Hra::post('druh'), Hra::post('nazov'), $nahraty ?? Hra::post('cesta'), Hra::post('jazyk'), Hra::post('hlavny') === '1' ? 1 : 0, Hra::post('skupina')], $over);
                    break;
                case 'obrazky_poradie':
                    Db::zmena('sp_stolove_hry_obrazky_poradie', [$id, $idHry, \mb_substr(Hra::post('poradie'), 0, 12000)]);
                    break;
                case 'obrazky_pridat':
                    // viac súborov naraz; každý sa uloží ako obrázok s menom podľa súboru
                    $f = \is_array($_FILES['subory']['name'] ?? null) ? $_FILES['subory'] : ['name' => []];
                    $zle = $f['name'] === [] ? 1 : 0;
                    foreach ($f['name'] as $i => $meno) {
                        $cesta = Subory::prijmi(['error' => $f['error'][$i], 'tmp_name' => $f['tmp_name'][$i]]);
                        if ($cesta === null) {
                            $zle++;
                            continue;
                        }
                        $nazov = \trim(\mb_substr(\pathinfo((string)$meno, PATHINFO_FILENAME), 0, 150));
                        Db::zmena('sp_stolove_hry_priloha_uloz', [$id, $idHry, null, 'obrazok', $nazov !== '' ? $nazov : 'obrazok', $cesta, '', 0, '']);
                    }
                    if ($zle > 0) {
                        $chyba = Texty::text('stolove_hry.chyba_subor', ['velkost' => Subory::najviac()]);
                        break;
                    }
                    if ($auto) {
                        $odpoved(['ok' => true]);
                    }
                    break;
                case 'vazba':
                    Db::zmena('sp_stolove_hry_vazba_pridaj', [$id, $idHry, Hra::post('nazov')]);
                    break;
                case 'zmazat_riadok':
                    Db::zmena('sp_stolove_hry_cast_zmaz', [$id, $idHry, $cast, Hra::postId('id_riadku'), Hra::post('aj_podriadene') === '1' ? 1 : 0]);
                    break;
                case 'posun':
                    Db::zmena('sp_stolove_hry_posun', [$id, $idHry, $cast, Hra::postId('id_riadku'), Hra::post('smer') === '-1' ? -1 : 1]);
                    break;
                default:
                    Sablona::presmeruj('/HRAME_STOLOVE_HRY/stolove_hry/index.php');
            }
            Subory::zmazVolne($id, $stareSubory);
            if (Hra::post('raz') !== '') {
                $_SESSION['raz'] = \array_slice([...($_SESSION['raz'] ?? []), Hra::post('raz')], -200);
            }
            if ($akcia !== 'posun' && $chyba === null) {
                Hlaska::nastav('role.ulozene');
            }
            // zmazanie obrázka zo správy obrázkov vráti späť do nej
            if (Hra::post('spat') === 'obrazky') {
                $cast = 'obrazky';
            }
            if ($chyba === null) Sablona::presmeruj('/HRAME_STOLOVE_HRY/stolove_hry/uprava.php?id=' . $idHry . '&cast=' . $cast . ($cast !== '' ? '#' . $cast : ''));
        } catch (DbChyba $e) {
            $chyba = Hra::chyba($e);
            // odkaz na hru s rovnakým názvom, len ak ju prihlásený smie vidieť
            if ($e->kod() === 'NAZOV_OBSADENY') {
                $existujuca = Db::vola('sp_stolove_hry_podla_nazvu', [$id, Hra::post('nazov')])[0] ?? null;
            }
        }
    }
    if ($auto) {
        $odpoved(['ok' => false, 'chyba' => (string)$chyba]);
    }
} elseif (\in_array($_GET['cast'] ?? '', ['komponenty', 'sekcie', 'polozky', 'prilohy', 'vazby', 'obrazky'], true)) {
    $cast = (string)$_GET['cast'];
}
if ($idHry !== 0) {
    $data = Hra::nacitaj($id, $idHry) ?? Hra::nenajdena();
}
// otlačok každého riadku v čase zobrazenia, podľa neho sa pri uložení spozná cudzia zmena
$otlacky = [];
foreach ($idHry === 0 ? [] : Db::zmena('sp_stolove_hry_otlacky', [$id, $idHry]) as $r) {
    $otlacky[$r['cast']][(int)$r['id']] = (string)$r['otlacok'];
}
$rezim = null;
if ($data !== null && (int)$data['hra']['stav'] !== 2) {
    $povodna = $data['hra']['povodna'] !== null ? Hra::nacitaj($id, (int)$data['hra']['povodna']) : null;
    $rezim = [
        'zmeny' => $povodna === null ? [] : Hra::zmeny($povodna, $data),
        'upravuju' => \array_column(Db::vola('sp_stolove_hry_upravuju', [$id, $idHry]), 'meno'),
    ];
}
Sablona::vykresli('stolove_hry_uprava', [
    'rezim' => $rezim,
    'otlacky' => $otlacky,
    'nadpis' => $data === null ? Texty::text('stolove_hry.pridat') : (string)$data['hra']['nazov'],
    'id_hry' => $idHry,
    'data' => $data,
    'druhy' => Db::vola('sp_stolove_hry_druhy', [$id]),
    'zaklady' => Db::vola('sp_stolove_hry_nazvy', [$id, 'zaklady']),
    'ponuky' => Hra::ponuky($id), 'autori_zapisani' => Db::vola('sp_stolove_hry_nazvy', [$id, 'autori']),
    'vydavatelia_zapisani' => Db::vola('sp_stolove_hry_nazvy', [$id, 'vydavatelia']),
    'rozsirenia' => Db::vola('sp_stolove_hry_nazvy', [$id, 'rozsirenia']),
    'komponenty' => $idHry === 0 ? [] : Db::vola('sp_stolove_hry_komponenty_ponuka', [$id, $idHry]),
    'existujuca' => $existujuca,
    'cast' => $cast,
    'zoznam' => $zoznam,
    // pri chybe ostane to, čo používateľ napísal
    'vstup' => $chyba !== null && Hra::post('akcia') === 'zaklad' ? $_POST : null,
    'chyba' => $chyba,
    'hlaska' => Hlaska::vezmi(),
], $stav);