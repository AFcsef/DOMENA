<?php
declare(strict_types=1);

namespace Hsh\Jadro;

/** Vykresľovanie šablón. Všetok výstup sa escapuje cez Sablona::e(). */
final class Sablona
{
    public static function e(string|int|float|null $hodnota): string
    {
        return \htmlspecialchars((string)($hodnota ?? ''), ENT_QUOTES | ENT_SUBSTITUTE, 'UTF-8');
    }

    /** Osobná voľba, kde otvárať externé odkazy; nastaví ju vykresli(). */
    private static bool $odkazyNovaKarta = true;

    /**
     * Každý odkaz mimo tohto webu sa vypisuje cez túto funkciu. $popis je už escapovaný.
     * Cieľová stránka nedostane prístup k nášmu oknu ani adresu, odkiaľ sa prišlo.
     */
    public static function externyOdkaz(string $url, string $popis): string
    {
        return '<a href="' . self::e($url) . '"' . (self::$odkazyNovaKarta ? ' target="_blank"' : '')
            . ' rel="noopener noreferrer">' . $popis . '</a>';
    }

    /** @param array<string,mixed> $d */
    public static function vykresli(string $nazov, array $d = [], int $stav = 200): void
    {
        if (\preg_match('/^[a-z0-9_]+$/', $nazov) !== 1) {
            throw new \InvalidArgumentException('Neplatny nazov sablony');
        }
        \http_response_code($stav);
        $d['prihlaseny'] = Relacia::id() !== null;
        $d['sablona'] = $nazov;
        if ($d['prihlaseny']) {
            try {
                $prava = \Hsh\Pouzivatelia\Prava::moje((int)Relacia::id());
                $d['len_2fa'] = \Hsh\Pouzivatelia\StavOverenia::zablokovany((int)Relacia::id());
            } catch (\Throwable) {
                $prava = [];
            }
            // meno a roly prihláseného do lišty; pri chybe ostane lišta bez nich
            $d['meno'] = '';
            $d['rola_text'] = '';
            try {
                $ja = (int)Relacia::id();
                $u = Db::vola('sp_pouzivatelia_vyber_podla_id', [$ja, $ja])[0] ?? [];
                $d['meno'] = (string)(($u['zobrazene_meno'] ?? '') ?: ($u['prihlasovacie_meno'] ?? ''));
                $roly = Db::vola('sp_pouzivatelia_role_zoznam', [$ja, $ja]);
                $d['rola_text'] = \implode(', ', \array_column(\array_filter($roly, static fn(array $r): bool => (int)$r['aktivna'] === 1 && (int)$r['obmedzena'] === 0), 'nazov'));
            } catch (\Throwable) {
            }
            $d['simulacia'] = \Hsh\Pouzivatelia\Simulacia::aktualna();
            if ($d['simulacia'] !== null) {
                $d['rola_text'] = $d['simulacia']['nazov'];
            }
            $d['moze_zobrazit'] = \in_array('pouzivatelia.zobrazit', $prava, true);
            $d['moze_nastavenia'] = \in_array('nastavenia.zobrazit', $prava, true);
            $d['moze_rozlozenie'] = \in_array('nastavenia.rozlozenie', $prava, true);
            $d['moze_texty'] = \in_array('texty.vidi', $prava, true);
            $d['moze_vzhlad'] = \in_array('vzhlad.upravit', $prava, true);
            // odkazy a štýly odoberateľných modulov (src/<modul>/menu.php), len to, na čo má prihlásený právo
            $d['moduly_menu'] = [];
            $d['moduly_sprava'] = [];
            $d['moduly_profil'] = [];
            $d['moduly_bloky'] = [];
            $d['upozornenia'] = [];
            $d['upozornenia_pocet'] = 0;
            foreach (\glob(HSH_DATA . '/src/*/menu.php') ?: [] as $subor) {
                $m = require $subor;
                if (isset($m['sprava']) && \in_array($m['sprava']['pravo'], $prava, true)) {
                    $d['moduly_sprava'][] = $m['sprava'];
                    // nastavenia v karte modulu sa otvárajú cez správu modulov
                    $d['moze_nastavenia'] = $d['moze_nastavenia'] || isset($m['sprava']['karta']);
                }
                if (isset($m['profil']) && \in_array($m['profil']['pravo'], $prava, true)) {
                    $d['moduly_profil'][] = $m['profil'];
                }
                if (\in_array($m['pravo'], $prava, true)) {
                    $d['moduly_menu'][] = $m;
                    $pocty = [];
                    foreach ($m['upozornenia'] ?? [] as $u) {
                        try {
                            $riadky = Db::vola($u['citaj'], [(int)Relacia::id()]);
                        } catch (\Throwable) {
                            $riadky = [];
                        }
                        if ($riadky !== []) {
                            $d['upozornenia'][] = $u + ['riadky' => $riadky, 'spolu' => (int)$riadky[0]['spolu']];
                            $d['upozornenia_pocet'] += (int)$riadky[0]['spolu'];
                            $pocty[$u['vsetky']] = (int)$riadky[0]['spolu'];
                        }
                    }
                    $polozky = \array_values(\array_filter($m['blok']['polozky'] ?? [], static fn(array $r): bool => \array_intersect($r['prava'], $prava) !== []));
                    if ($polozky !== []) {
                        foreach ($polozky as &$polozka) {
                            $polozka['pocet'] = $pocty[$polozka['cesta']] ?? 0;
                        }
                        unset($polozka);
                        $d['moduly_bloky'][] = ['nadpis' => $m['blok']['nadpis'], 'polozky' => $polozky];
                    }
                }
            }
            $d['moze_pozyvat'] =\array_intersect(['pouzivatelia.pozyvat', 'pouzivatelia.spravovat'], $prava) !== [];
        } else {
            // verejné stránky modulu potrebujú jeho štýl a skript
            $d['moduly_menu'] = [];
            foreach (\glob(HSH_DATA . '/src/*/menu.php') ?: [] as $subor) {
                $m = require $subor;
                if (!empty($m['verejne'])) {
                    $d['moduly_menu'][] = $m;
                    $pocty = [];
                    foreach ($m['upozornenia'] ?? [] as $u) {
                        try {
                            $riadky = Db::vola($u['citaj'], [(int)Relacia::id()]);
                        } catch (\Throwable) {
                            $riadky = [];
                        }
                        if ($riadky !== []) {
                            $d['upozornenia'][] = $u + ['riadky' => $riadky, 'spolu' => (int)$riadky[0]['spolu']];
                            $d['upozornenia_pocet'] += (int)$riadky[0]['spolu'];
                            $pocty[$u['vsetky']] = (int)$riadky[0]['spolu'];
                        }
                    }
                }
            }
        }
        try {
            $d += ModulyStranka::zloz($d['moduly_menu'], (string)($_SERVER['SCRIPT_NAME'] ?? ''), Relacia::id());
        } catch (\Throwable) {
        }
        try {
            $d['vzhlad'] = Vzhlad::platny($d['prihlaseny'] ? (int)Relacia::id() : null);
        } catch (\Throwable) {
            $d['vzhlad'] = Vzhlad::PREDVOLENE + ['ma_logo' => false, 'verzia' => 0, 'osobna_farba' => null, 'animacie' => true];
        }
        try {
            $d['bublina_ms'] = (int)(Db::vola('sp_bublina_nacitaj')[0]['oneskorenie_ms'] ?? 700);
        } catch (\Throwable) {
            $d['bublina_ms'] = 700;
        }
        self::$odkazyNovaKarta = (bool)($d['vzhlad']['odkazy_nova_karta'] ?? true);
        $d['csrf_pole'] =\session_status() === PHP_SESSION_ACTIVE ? Csrf::pole() : '';
        // upozornenie na ďalšie prihlásenie sa ukáže na ktorejkoľvek stránke (aj po obnovení)
        $d['inde'] = [];
        if (!empty($d['prihlaseny'])) {
            try {
                $d['inde'] = \Hsh\Pouzivatelia\Prihlasenia::nove((int)Relacia::id());
            } catch (\Throwable) {
            }
        }
        \ob_start();
        require HSH_DATA . '/sablony/' . $nazov . '.php';
        $obsah = (string)\ob_get_clean();
        require HSH_DATA . '/sablony/zaklad.php';
    }

    /** Tlačidlo „Späť na …“; bublina (kľúč s koncovkou _bublina) hovorí, kam sa vraciame. Na všetkých stránkach rovnaké. */
    public static function spat(string $adresa, string $kluc, ?string $klucBubliny = null): string
    {
        return '<p class="navrat"><a class="spat" href="' . self::e($adresa) . '" title="' . Texty::t($klucBubliny ?? $kluc . '_bublina') . '"><span aria-hidden="true">&#8592;</span> ' . Texty::t($kluc) . '</a></p>';
    }

    public static function presmeruj(string $cesta): never
    {
        // len interné cesty
        if (\preg_match('~^/HRAME_STOLOVE_HRY/[A-Za-z0-9_./-]*(\?[A-Za-z0-9_=&%+.*-]{0,900})?(#[a-z0-9_-]{1,40})?$~D', $cesta) !== 1) {
            $cesta = '/HRAME_STOLOVE_HRY/index.php';
        }
        \header('Location: ' . $cesta, true, 303);
        exit;
    }
}
