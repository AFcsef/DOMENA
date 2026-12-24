<?php
declare(strict_types=1);
// Obrázky a súbory k už preneseným hrám: skopíruje ich zo zálohy starého webu do úložiska modulu (len lokálne).
// Použitie:  php import_stare_subory.php <id_pouzivatela> <cesta\STOLOVE_HRY so stránkami> <cesta\STOLOVE_HRY so súbormi> <priečinok hry> [zapisat]
// Stránky aj súbory sa len čítajú. Opakované spustenie nič nezdvojí. Bez „zapisat“ sa len vypíše, čo by sa prenieslo.

$koren = \dirname(__DIR__, 2) . '/PHP';
\putenv('HRAME_KONFIGURACIA=' . $koren . '/conf/HRAME_STOLOVE_HRY/konfiguracia.lokalna_db.php');
require $koren . '/data/HRAME_STOLOVE_HRY/src/zaklad.php';

use Hsh\Jadro\Db;
use Hsh\StoloveHry\Subory;

[$kto, $stranky, $zdroj, $hra] = [(int)($argv[1] ?? 0), (string)($argv[2] ?? ''), (string)($argv[3] ?? ''), (string)($argv[4] ?? '')];
$naostro = ($argv[5] ?? '') === 'zapisat';
$priecinok = "$stranky/Stolove_hry/$hra";
if ($kto < 1 || !\is_dir($priecinok) || !\is_dir($zdroj)) {
    echo "Pouzitie: php import_stare_subory.php <id> <stranky> <subory> <priecinok hry> [zapisat]\n";
    exit(1);
}

$chyba = [];
$spolu = ['obrazok' => 0, 'pdf' => 0, 'polozka' => 0];
foreach (\array_merge(["$priecinok/$hra.html"], \glob("$priecinok/rozsirenia/*.html") ?: []) as $subor) {
    $t = \file_get_contents($subor);
    $nazov = \preg_match('~<P ALIGN="CENTER"><B>(.*?)</B>~si', $t, $m) ? \trim(\html_entity_decode(\strip_tags($m[1]), ENT_QUOTES | ENT_HTML5, 'UTF-8')) : '';
    $id = (int)(Db::vola('sp_stolove_hry_podla_nazvu', [$kto, $nazov])[0]['id'] ?? 0);
    if ($id === 0) {
        $chyba[] = "hra nie je v novom webe: $nazov";
        continue;
    }
    // priečinok stránky v rámci starého webu, aby sa relatívne adresy dali nájsť v zálohe
    $rel = \str_replace('\\', '/', \substr(\dirname($subor), \strlen($stranky) + 1));
    $najdi = static function (string $cesta, string $od) use ($zdroj): ?string {
        $casti = [];
        foreach (\explode('/', ($od === '' ? '' : $od . '/') . \str_replace('\\', '/', $cesta)) as $c) {
            if ($c === '..') {
                \array_pop($casti);
            } elseif ($c !== '' && $c !== '.') {
                $casti[] = $c;
            }
        }
        $f = $zdroj . '/' . \implode('/', $casti);
        return \is_file($f) ? $f : null;
    };
    $prilohy = Db::vola('sp_stolove_hry_casti', [$kto, $id, 'prilohy']);
    $podlaCesty = \array_column($prilohy, 'id', 'cesta');
    $pridaj = static function (string $subor, string $meno, int $hlavny) use ($kto, $id, $naostro, &$podlaCesty, &$spolu): ?int {
        $spolu['obrazok']++;
        if (!$naostro) {
            return null;
        }
        $cesta = Subory::uloz($subor);
        if ($cesta === null) {
            return null;
        }
        if (!isset($podlaCesty[$cesta])) {
            Db::zmena('sp_stolove_hry_priloha_uloz', [$kto, $id, null, 'obrazok', $meno, $cesta, '', $hlavny, '']);
            $podlaCesty = \array_column(Db::vola('sp_stolove_hry_casti', [$kto, $id, 'prilohy']), 'id', 'cesta');
        }
        return (int)$podlaCesty[$cesta];
    };

    // tri obrázky hry: v odkaze na prezeranie sú uvedené od koreňa starého webu
    if (\preg_match('~view\.php\?obr=1&n_obr1=([^&"]+)&n_obr2=([^&"]+)&n_obr3=([^&"]+)&~i', $t, $m)) {
        foreach ([1, 2, 3] as $n) {
            $f = $najdi(\html_entity_decode($m[$n]), '');
            if ($f === null) {
                $chyba[] = "$nazov: obrazok {$m[$n]}";
                continue;
            }
            $pridaj($f, "$nazov $n", $n === 1 ? 1 : 0);
        }
    } else {
        $chyba[] = "$nazov: stranka nema obrazky";
    }

    // obrázky hrdinov patria k položkám sekcií s rovnakým menom
    \preg_match_all('~<img src="([^"]+)"[^>]*alt="([^"]*)"~i', $t, $mm, PREG_SET_ORDER);
    $hrdinovia = [];
    foreach (\preg_match_all('~<td>\s*<img src="([^"]+)"[^>]*>\s*</td>\s*<td>\s*<B>\s*([^<]{2,60}?):\s*</B>~si', $t, $mm, PREG_SET_ORDER) ? $mm : [] as $m) {
        $hrdinovia[\trim(\html_entity_decode($m[2], ENT_QUOTES | ENT_HTML5, 'UTF-8'))] = $m[1];
    }
    if ($hrdinovia !== []) {
        $polozky = Db::vola('sp_stolove_hry_casti', [$kto, $id, 'polozky']);
        foreach ($hrdinovia as $meno => $cesta) {
            $f = $najdi($cesta, $rel);
            $p = \array_values(\array_filter($polozky, static fn(array $r): bool => $r['nazov'] === $meno))[0] ?? null;
            if ($f === null || $p === null) {
                $chyba[] = "$nazov: hrdina $meno " . ($f === null ? 'bez suboru' : 'bez polozky');
                continue;
            }
            $spolu['polozka']++;
            $idPrilohy = $pridaj($f, $meno, 0);
            if ($naostro && $idPrilohy !== null) {
                Db::zmena('sp_stolove_hry_polozka_uloz', [$kto, $id, (int)$p['id'], (int)$p['id_sekcie'], $p['nazov'], $p['text'], $idPrilohy]);
            }
        }
    }

    // PDF: odkaz na starý web sa nahradí súborom uloženým v novom
    foreach ($prilohy as $r) {
        if (!\str_contains((string)$r['cesta'], '/download/')) {
            continue;
        }
        $f = $najdi('download/' . \rawurldecode(\basename((string)$r['cesta'])), $rel);
        if ($f === null || Subory::typ($f) !== 'pdf') {
            $chyba[] = "$nazov: subor " . \rawurldecode(\basename((string)$r['cesta']));
            continue;
        }
        $spolu['pdf']++;
        if ($naostro && ($cesta = Subory::uloz($f)) !== null) {
            Db::zmena('sp_stolove_hry_priloha_uloz', [$kto, $id, (int)$r['id'], $r['druh'], $r['nazov'], $cesta, (string)$r['jazyk'], 0, (string)$r['skupina']]);
        }
    }
    echo "$nazov (id $id) hotovo\n";
}
echo 'obrazky ', $spolu['obrazok'], ', z toho k polozkam ', $spolu['polozka'], ', pdf ', $spolu['pdf'], "\n";
echo $chyba === [] ? "Nic nechyba.\n" : 'CHYBA:' . "\n" . \implode("\n", $chyba) . "\n";
echo $naostro ? "ULOZENE\n" : "Nic sa neulozilo (skuska).\n";
