<?php
declare(strict_types=1);
// Prenos hry a jej rozšírení zo starej statickej stránky do modulu Stolové hry (len lokálna databáza).
// Použitie:  php import_stare_hry.php <id_pouzivatela> <cesta\Hra\Hra.html> [zapisat]
// Bez „zapisat“ sa nič neuloží, len sa vypíše, čo by sa preniesol. Hra s rovnakým názvom sa preskočí.
// Zapisuje sa cez procedúry modulu (rovnaké kontroly ako na webe), celá hra s rozšíreniami v jednej transakcii.

$koren = \dirname(__DIR__, 2) . '/PHP';
\putenv('HRAME_KONFIGURACIA=' . $koren . '/conf/HRAME_STOLOVE_HRY/konfiguracia.lokalna_db.php');
require $koren . '/data/HRAME_STOLOVE_HRY/src/zaklad.php';

use Hsh\Jadro\Db;

const WEB = 'https://www.rodina-ml.com/STOLOVE_HRY/Stolove_hry/';

function text(string $html): string
{
    $s = \preg_replace('~<!--.*?-->~s', '', $html);
    $s = \preg_replace('~\s+~u', ' ', $s);
    $s = \preg_replace('~<br\s*/?>~i', "\n", $s);
    $s = \preg_replace('~<li[^>]*>~i', "\n• ", $s);
    $s = \html_entity_decode(\strip_tags($s), ENT_QUOTES | ENT_HTML5, 'UTF-8');
    $s = \str_replace("\u{00A0}", ' ', $s);
    $s = \preg_replace('~[ \t]*\n[ \t]*~', "\n", $s);
    return \trim(\preg_replace('~\n{3,}~', "\n\n", $s));
}

/** Riadky obsahu balenia; „70+“ znamená viac než, riadok triedy „nad“ je medzinadpis. */
function komponenty(string $html): array
{
    $vysledok = [];
    $pod = false;
    \preg_match_all('~<li([^>]*)>\s*(?:<span>\s*(\d+)\s*(<i>\+</i>)?\s*</span>)?(.*?)</li>~si', $html, $mm, PREG_SET_ORDER);
    foreach ($mm as $m) {
        if (\str_contains($m[1], 'nad')) {
            $pod = true;
            $vysledok[] = ['nazov' => \rtrim(text($m[4]), ':'), 'pocet' => null, 'druh' => 'nadpis'];
            continue;
        }
        $vysledok[] = ['nazov' => text($m[4]), 'pocet' => $m[2] !== '' ? (int)$m[2] : null,
            'viac' => $m[3] !== '' ? 1 : 0, 'uroven' => $pod ? 1 : 0];
    }
    return $vysledok;
}

/** Rozbor jednej starej stránky; $adresa je adresa jej priečinka na webe. */
function rozbor(string $subor, string $adresa): array
{
    // doplnky majú vlastné záznamy (import_duna.php), do hry samotnej nepatria
    $t = \preg_replace('~<!-- Doplnky-->.*?(?=<!-- Odkazy)~s', '', \file_get_contents($subor));
    $h = ['nazov' => text(\preg_match('~<P ALIGN="CENTER"><B>(.*?)</B>~si', $t, $m) ? $m[1] : '')];
    $par = [];
    \preg_match_all('~<tr[^>]*><td[^>]*>([^<]{3,40}):</td>\s*<td[^>]*>(.*?)</td></tr>~si', $t, $mm, PREG_SET_ORDER);
    foreach ($mm as $m) {
        $par[text($m[1])] = text($m[2]);
    }
    $zoznam = static fn(string $v): array => \array_values(\array_filter(\array_map('trim', \explode(',', $v))));
    $rozsah = static function (string $v): array {
        return \preg_match('~(\d+)\s*(?:-|–)?\s*(\d+)?~u', $v, $m) ? [(int)$m[1], isset($m[2]) && $m[2] !== '' ? (int)$m[2] : null] : [null, null];
    };
    $rok = static fn(string $v): ?int => \preg_match('~^\d{4}$~', $v) ? (int)$v : null;
    [$h['hraci_od'], $h['hraci_do']] = $rozsah($par['Počet hráčov'] ?? '');
    [$h['minuty_od'], $h['minuty_do']] = $rozsah($par['Dĺžka hry'] ?? '');
    $h['nahoda'] = $rozsah($par['Náhoda'] ?? '')[0];
    $h['vek_od'] = $rozsah($par['Odporúčaný vek'] ?? '')[0];
    $h['rok_originalu'] = $rok($par['Rok vydania (originál)'] ?? '');
    $h['rok_czsk'] = $rok($par['Rok vydania (CZ/SK)'] ?? '');
    if (\preg_match('~^(\d{4})\s*[-–]\s*(\d{4})$~u', $par['Rok vydania (originál)'] ?? '', $m)) {
        [$h['rok_originalu'], $h['rok_originalu_do']] = [(int)$m[1], (int)$m[2]];
    }
    $h['czsk_stav'] =  $h['rok_czsk'] !== null ? 'vydane' : 'neoverene';
    $h['autori'] = $zoznam($par['Autor'] ?? '');
    $h['vydavatelia'] = $zoznam($par['Výrobca'] ?? '');
    $h['druhy_mena'] = $zoznam($par['Typ hry'] ?? '');

    // popis, sekcie, hrdinovia
    $popis = '';
    if (\preg_match('~<B>Popis hry:</B>.*?</tr>\s*<tr[^>]*>\s*<td[^>]*>(.*?)<!-- (?:Odkazy|Na stiahnutie|Pocitacove)~si', $t, $m)) {
        $popis = \preg_split('~<tr[^>]*>\s*<td[^>]*>\s*(?:<BR>)?\s*<B>Obsah balenia~i', $m[1])[0];
        $popis = \preg_replace('~(?:\s*</td>\s*</tr>)?\s*</table>\s*(?:<BR>)?\s*$~i', '', $popis);
    }
    $hrdinovia = [];
    $zaTabulkou = '';
    if (\preg_match('~^(.*?)<table[^>]*>(.*?)</table>(.*)$~si', $popis, $m)) {
        \preg_match_all('~<B>\s*([^<]{2,60}?):\s*</B>(.*?)</td>~si', $m[2], $hh, PREG_SET_ORDER);
        foreach ($hh as $x) {
            $hrdinovia[] = [text($x[1]), text($x[2])];
        }
        $popis = $m[1];
        $zaTabulkou = $m[3];
    }
    $nadpis = '~<B>([^<]{2,150}):\s*</B>\s*(?:<BR>\s*){2}~i';
    $sekcie = [];
    $rozdel = static function (string $html) use ($nadpis): array {
        return \preg_split($nadpis, $html, -1, PREG_SPLIT_DELIM_CAPTURE);
    };
    $casti = $rozdel($popis);
    $h['popis'] = text($casti[0]);
    for ($i = 1; $i < \count($casti); $i += 2) {
        $sekcie[] = ['nadpis' => text($casti[$i]), 'uvod' => text($casti[$i + 1]), 'polozky' => []];
    }
    if ($hrdinovia !== []) {
        if ($sekcie === []) {
            $sekcie[] = ['nadpis' => 'Hrdinovia', 'uvod' => '', 'polozky' => []];
        }
        $posledna = \count($sekcie) - 1;
        $sekcie[$posledna]['polozky'] = $hrdinovia;
        $casti = $rozdel($zaTabulkou);
        $sekcie[$posledna]['uvod'] = \trim($sekcie[$posledna]['uvod'] . "\n\n" . text($casti[0]));
        for ($i = 1; $i < \count($casti); $i += 2) {
            $sekcie[] = ['nadpis' => text($casti[$i]), 'uvod' => text($casti[$i + 1]), 'polozky' => []];
        }
    }
    $h['sekcie'] = $sekcie;

    $h['komponenty'] = \preg_match('~<B>Obsah balenia:</B>(.*?)</table>~si', $t, $m) ? komponenty($m[1]) : [];
    $h['prilohy'] = [];
    foreach (['Odkazy' => 'odkaz', 'Na stiahnutie' => 'subor', 'Počítačové verzie' => 'pocitacova'] as $cast => $druh) {
        if (!\preg_match('~<B>' . $cast . ':</B>(.*?)</table>~si', $t, $m)) {
            continue;
        }
        \preg_match_all('~<a href="([^"]+)"[^>]*>(.*?)</a>~si', $m[1], $aa, PREG_SET_ORDER);
        foreach ($aa as $a) {
            $u = \html_entity_decode($a[1], ENT_QUOTES | ENT_HTML5, 'UTF-8');
            if (!\preg_match('~^https?://~i', $u)) {
                $u = $adresa . \implode('/', \array_map('rawurlencode', \explode('/', \str_replace('\\', '/', $u))));
            }
            $u = \str_replace(' ', '%20', $u);
            $d = $druh === 'odkaz' && \str_contains($u, 'youtube.com/') ? 'video' : $druh;
            $h['prilohy'][] = ['druh' => $d, 'nazov' => \mb_substr(text($a[2]), 0, 150), 'cesta' => $u];
        }
    }
    return $h;
}

function zapis(int $kto, array $h, int $typ, ?int $zaklad, array $druhy): int
{
    $data = ['nazov' => $h['nazov'], 'typ' => $typ, 'zakladna' => $zaklad, 'popis' => $h['popis'],
        'druhy' => \array_values(\array_intersect_key($druhy, \array_flip($h['druhy_mena'])))];
    foreach (['rok_originalu', 'rok_originalu_do', 'rok_czsk', 'czsk_stav', 'nahoda', 'hraci_od', 'hraci_do', 'minuty_od', 'minuty_do', 'vek_od', 'autori', 'vydavatelia'] as $k) {
        $data[$k] = $h[$k] ?? null;
    }
    $id = (int)Db::volaOut('sp_stolove_hry_uloz', [$kto, null, \json_encode($data, JSON_UNESCAPED_UNICODE | JSON_THROW_ON_ERROR), 0])[0];
    if ($h['komponenty'] !== []) {
        Db::vola('sp_stolove_hry_komponenty_vloz', [$kto, $id, \json_encode($h['komponenty'], JSON_UNESCAPED_UNICODE | JSON_THROW_ON_ERROR)]);
    }
    foreach ($h['prilohy'] as $p) {
        Db::vola('sp_stolove_hry_priloha_uloz', [$kto, $id, null, $p['druh'], $p['nazov'], $p['cesta'], '', 0, '']);
    }
    foreach ($h['sekcie'] as $n => $s) {
        Db::vola('sp_stolove_hry_sekcia_uloz', [$kto, $id, null, $s['nadpis'], $s['uvod'], $s['polozky'] !== [] ? 2 : 1, 1]);
        $casti = Db::vola('sp_stolove_hry_casti', [$kto, $id, 'sekcie']);
        $idSekcie = (int)$casti[$n]['id'];
        foreach ($s['polozky'] as [$nazov, $popisPolozky]) {
            Db::vola('sp_stolove_hry_polozka_uloz', [$kto, $id, null, $idSekcie, $nazov, $popisPolozky, null]);
        }
    }
    Db::vola('sp_stolove_hry_stav', [$kto, $id, 2, null]);
    return $id;
}

// pri vložení z iného skriptu sa použijú len funkcie
if (\realpath($argv[0]) !== __FILE__) {
    return;
}

try {
    [$kto, $subor] = [(int)($argv[1] ?? 0), (string)($argv[2] ?? '')];
    $naostro = ($argv[3] ?? '') === 'zapisat';
    if ($kto < 1 || !\is_file($subor)) {
        echo "Pouzitie: php import_stare_hry.php <id_pouzivatela> <Hra.html> [zapisat]\n";
        exit(1);
    }
    $priecinok = \dirname($subor);
    $adresa = WEB . \rawurlencode(\basename($priecinok)) . '/';
    $zakladna = rozbor($subor, $adresa);
    $rozsirenia = \array_map(static fn(string $f): array => rozbor($f, $adresa . 'rozsirenia/'), \glob($priecinok . '/rozsirenia/*.html') ?: []);
    $poradie = static fn(array $h): string => \sprintf('%04d %02d %s', \preg_match('~(\d+)\.\s*roz~u', $h['nazov'], $m) ? 0 : ($h['rok_czsk'] ?? $h['rok_originalu'] ?? 9999), (int)($m[1] ?? 99), $h['nazov']);
    \usort($rozsirenia, static fn(array $a, array $b): int => $poradie($a) <=> $poradie($b));

    Db::transakcia(static function () use ($kto, $zakladna, $rozsirenia, $naostro): void {
        $druhy = \array_column(Db::vola('sp_stolove_hry_druhy', [$kto]), 'id', 'nazov');
        $druhy = \array_map('intval', $druhy);
        $zaklad = null;
        foreach (\array_merge([$zakladna], $rozsirenia) as $i => $h) {
            $nezname = \array_diff($h['druhy_mena'], \array_keys($druhy));
            echo ($i === 0 ? 'HRA ' : '  rozsirenie '), $h['nazov'], ' | popis ', \mb_strlen($h['popis']), ' zn. | sekcie ',
                \implode(', ', \array_map(static fn(array $s): string => $s['nadpis'] . ' (' . \mb_strlen($s['uvod']) . '/' . \count($s['polozky']) . ')', $h['sekcie'])),
                ' | komponenty ', \count($h['komponenty']), ' | odkazy ', \count($h['prilohy']),
                ' | ', $h['hraci_od'], '-', $h['hraci_do'], ' hr. ', $h['minuty_od'], '-', $h['minuty_do'], ' min ', $h['vek_od'], '+ nahoda ', $h['nahoda'],
                ' | ', $h['rok_originalu'], '/', $h['rok_czsk'] ?? $h['czsk_stav'], ' | druhy ', \count($h['druhy_mena']), $nezname !== [] ? ' NEZNAME: ' . \implode(',', $nezname) : '', "\n";
            if (!$naostro) {
                continue;
            }
            $uz = Db::vola('sp_stolove_hry_podla_nazvu', [$kto, $h['nazov']])[0] ?? null;
            if ($uz !== null) {
                echo "    preskocene, uz existuje (id {$uz['id']})\n";
                $id = (int)$uz['id'];
            } else {
                $id = zapis($kto, $h, $i === 0 ? 1 : 2, $zaklad, $druhy);
                echo "    zapisane ako id $id\n";
            }
            $zaklad ??= $id;
        }
    });
    echo $naostro ? "ULOZENE\n" : "Nic sa neulozilo (skuska).\n";
} catch (\Throwable $e) {
    echo 'CHYBA: ', $e instanceof \Hsh\Jadro\DbChyba ? $e->kod() : $e->getMessage(), ' (riadok ', $e->getLine(), ")\n";
    exit(1);
}
