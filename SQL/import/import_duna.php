<?php
declare(strict_types=1);
// Prenos oboch hier Duna (základ, rozšírenia, doplnky, promo karty) zo starých stránok. Len lokálna databáza.
// Použitie:  php import_duna.php <id_pouzivatela> <STOLOVE_HRY so stránkami> <STOLOVE_HRY so súbormi> [zapisat]
// Spoločné rozšírenia a doplnky sa vedú raz a naviažu sa na obe hry. Opakované spustenie nič nezdvojí.

require __DIR__ . '/import_stare_hry.php';

use Hsh\Jadro\Db;
use Hsh\StoloveHry\Subory;

[$kto, $stranky, $zdroj] = [(int)($argv[1] ?? 0), (string)($argv[2] ?? ''), (string)($argv[3] ?? '')];
$naostro = ($argv[4] ?? '') === 'zapisat';
if ($kto < 1 || !\is_dir("$stranky/Stolove_hry") || !\is_dir("$zdroj/Stolove_hry")) {
    echo "Pouzitie: php import_duna.php <id> <stranky> <subory> [zapisat]\n";
    exit(1);
}

$D = 'Stolove_hry/Duna_imperium';
$P = 'Stolove_hry/Duna_imperium_Povstani';
$zaklady = ["$D/Duna_imperium.html", "$P/Duna_imperium_Povstani.html"];
// [stránka, na ktoré základné hry sa naviaže]
$rozsirenia = [
    ["$D/rozsirenia/Duna_Imperium_Vzestup_Iksu.html", [0]],
    ["$D/rozsirenia/Duna_Imperium_Nesmrtelnost.html", [0]],
    ["$D/rozsirenia/Duna_Imperium_Rodove_linie.html", [0, 1]],
    ["$D/rozsirenia/Duna_Imperium_Promo_karty.html", [0, 1]],
];
$rozober = static function (string $rel) use ($stranky): array {
    $adresa = WEB . \implode('/', \array_map('rawurlencode', \array_slice(\explode('/', \dirname($rel)), 1))) . '/';
    return rozbor("$stranky/$rel", $adresa);
};

// promo karty: obrázok, názov a text každej karty sú v popise
$karty = [];
$t = \file_get_contents("$stranky/$D/rozsirenia/Duna_Imperium_Promo_karty.html");
\preg_match_all('~<img src="([^"]+)" alt="[^"]*" onclick[^>]*>\s*<div class="popis">\s*<B>([^<]+)</B>\s*<BR>(.*?)</div>~si', $t, $mm, PREG_SET_ORDER);
foreach ($mm as $m) {
    $karty[text($m[2])] = [text($m[3]), \basename(\str_replace('\\', '/', $m[1]))];
}

// doplnky sú rovnaké na všetkých stránkach, berú sa zo základnej hry
$doplnky = [];
$t = \file_get_contents("$stranky/{$zaklady[0]}");
\preg_match_all('~<B>([^<]+)</B></td></tr>\s*(?:<tr[^>]*>\s*)?<td[^>]*><a[^>]*><img src="([^"]+)"[^>]*></a></td>\s*<td>(.*?)</td>~si', $t, $mm, PREG_SET_ORDER);
foreach ($mm as $m) {
    [$popis, $obsah] = \preg_split('~<B>Obsah balenia:</B>~i', $m[3]) + [1 => ''];
    $doplnky[text($m[1])] = ['obrazok' => \basename(\str_replace('\\', '/', $m[2])),
        'h' => ['nazov' => text($m[1]), 'popis' => text($popis), 'komponenty' => komponenty($obsah), 'prilohy' => [], 'sekcie' => [],
            'druhy_mena' => [], 'autori' => [], 'vydavatelia' => [], 'czsk_stav' => 'neoverene', 'rok_originalu' => null, 'rok_czsk' => null,
            'nahoda' => null, 'hraci_od' => null, 'hraci_do' => null, 'minuty_od' => null, 'minuty_do' => null, 'vek_od' => null]];
}

$vypis = static function (string $co, array $h): void {
    echo $co, ' ', $h['nazov'], ' | popis ', \mb_strlen($h['popis']), ' | komponenty ', \count($h['komponenty']), ' | odkazy ', \count($h['prilohy']),
        ' | ', $h['hraci_od'], '-', $h['hraci_do'], ' hr. ', $h['minuty_od'], '-', $h['minuty_do'], ' min ', $h['vek_od'], '+ n', $h['nahoda'],
        ' | ', $h['rok_originalu'], '/', $h['rok_czsk'] ?? $h['czsk_stav'], ' | druhy ', \count($h['druhy_mena']), ' | sekcie ', \count($h['sekcie']), "\n";
};

try {
    Db::transakcia(static function () use ($kto, $zdroj, $naostro, $zaklady, $rozsirenia, $rozober, $karty, $doplnky, $vypis, $D, $P): void {
        $druhy = \array_map('intval', \array_column(Db::vola('sp_stolove_hry_druhy', [$kto]), 'id', 'nazov'));
        $idPodla = static fn(string $nazov): ?int => isset(($r = Db::vola('sp_stolove_hry_podla_nazvu', [$kto, $nazov])[0] ?? [])['id']) ? (int)$r['id'] : null;
        $vloz = static function (array $h, int $typ, ?int $zaklad) use ($kto, $druhy, $idPodla, $naostro, $vypis): int {
            $vypis(['', 'HRA', 'rozsirenie', '', 'doplnok'][$typ], $h);
            if (!$naostro) {
                return 0;
            }
            return $idPodla($h['nazov']) ?? zapis($kto, $h, $typ, $zaklad, $druhy);
        };
        // obrázok do úložiska a k hre; vráti id prílohy
        $obrazok = static function (int $id, string $subor, string $meno, int $hlavny) use ($kto): int {
            $cesta = Subory::uloz($subor) ?? throw new \RuntimeException("chyba obrazok $subor");
            $podla = static fn(): array => \array_column(Db::vola('sp_stolove_hry_casti', [$kto, $id, 'prilohy']), 'id', 'cesta');
            if (!isset($podla()[$cesta])) {
                Db::vola('sp_stolove_hry_priloha_uloz', [$kto, $id, null, 'obrazok', $meno, $cesta, '', $hlavny, '']);
            }
            return (int)$podla()[$cesta];
        };

        $idZaklad = [];
        foreach ($zaklady as $rel) {
            $idZaklad[] = $vloz($rozober($rel), 1, null);
        }
        // prvá väzba vzniká pri uložení (zakladna), ďalšie hry sa doplnia podľa názvu
        $naviaz = static function (string $nazov, array $na) use ($kto, &$idZaklad): void {
            foreach ($na as $n) {
                try {
                    Db::vola('sp_stolove_hry_vazba_pridaj', [$kto, $idZaklad[$n], $nazov]);
                } catch (\Hsh\Jadro\DbChyba $e) {
                    if ($e->kod() !== 'VAZBA_UZ_JE') {
                        throw $e;
                    }
                }
            }
        };
        foreach ($rozsirenia as [$rel, $na]) {
            $h = $rozober($rel);
            $promo = \str_contains($rel, 'Promo');
            if ($promo) {
                $h['popis'] = \trim(\explode("\n\n", $h['popis'])[0]);
                $h['sekcie'] = [];
                echo '  promo karty: ', \implode(', ', \array_keys($karty)), "\n";
            }
            $id = $vloz($h, 2, $idZaklad[$na[0]]);
            if (!$naostro) {
                continue;
            }
            $naviaz($h['nazov'], $na);
            if ($promo && Db::vola('sp_stolove_hry_casti', [$kto, $id, 'sekcie']) === []) {
                Db::vola('sp_stolove_hry_sekcia_uloz', [$kto, $id, null, 'Promo karty', '', 1, 1]);
                $idSekcie = (int)Db::vola('sp_stolove_hry_casti', [$kto, $id, 'sekcie'])[0]['id'];
                foreach ($karty as $nazov => [$popis, $subor]) {
                    $idObr = $obrazok($id, "$zdroj/$D/rozsirenia/image/$subor", $nazov, 0);
                    Db::vola('sp_stolove_hry_polozka_uloz', [$kto, $id, null, $idSekcie, $nazov, $popis, $idObr]);
                }
            }
        }
        foreach ($doplnky as $d) {
            $id = $vloz($d['h'], 4, $idZaklad[0]);
            if ($naostro) {
                $naviaz($d['h']['nazov'], [0, 1]);
                $obrazok($id, "$zdroj/$D/image/{$d['obrazok']}", $d['h']['nazov'], 1);
            }
        }
    });
    echo $naostro ? "ULOZENE\n" : "Nic sa neulozilo (skuska).\n";
} catch (\Throwable $e) {
    echo 'CHYBA: ', $e instanceof \Hsh\Jadro\DbChyba ? $e->kod() : $e->getMessage(), ' (riadok ', $e->getLine(), ")\n";
    exit(1);
}