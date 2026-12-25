<?php
declare(strict_types=1);

namespace Hsh\StoloveHry;

use Hsh\Jadro\Db;
use Hsh\Jadro\DbChyba;
use Hsh\Jadro\Relacia;
use Hsh\Jadro\Sablona;
use Hsh\Jadro\Texty;

/** Spoločné veci modulu Stolové hry: voľby, čítanie hry a rozbor vloženého zoznamu. */
final class Hra
{
    public const STAVY = [0 => 'stolove_hry.stav.koncept', 1 => 'stolove_hry.stav.navrh', 2 => 'stolove_hry.stav.zverejnena', 3 => 'stolove_hry.stav.len_pre_mna'];

    public const ZAZNAM = ['vytvoril' => 'stolove_hry.zaznam.vytvoril', 'upravil' => 'stolove_hry.zaznam.upravil', 'schvalil' => 'stolove_hry.zaznam.schvalil'];

    public const CZSK = ['neoverene' => 'stolove_hry.czsk.neoverene', 'vydane' => 'stolove_hry.czsk.vydane', 'nevydane' => 'stolove_hry.czsk.nevydane'];

    public const TYPY = [1 => 'stolove_hry.typ.zakladna', 2 => 'stolove_hry.typ.rozsirenie', 3 => 'stolove_hry.typ.samostatne', 4 => 'stolove_hry.typ.doplnok'];
    /** Druhy príloh v poradí, v akom sa zobrazujú skupiny na stránke hry. */
    public const DRUHY_PRILOH = ['obrazok' => 'stolove_hry.priloha.obrazok', 'odkaz' => 'stolove_hry.priloha.odkaz', 'video' => 'stolove_hry.priloha.video',
        'subor' => 'stolove_hry.priloha.subor', 'pocitacova' => 'stolove_hry.priloha.pocitacova'];
    public const JAZYKY = ['sk', 'cz', 'en', 'de', 'pl', 'hu'];

    public const CISLA = ['rok_originalu', 'rok_originalu_do', 'rok_czsk', 'nahoda', 'hraci_od', 'hraci_do', 'minuty_od', 'minuty_do', 'vek_od'];

    /** Ponuky hodnôt pre filter a editor (menia sa v nastaveniach hier). @return array<string,list<int>|int> */
    public static function ponuky(?int $kto): array
    {
        $vysledok = [];
        foreach (Db::vola('sp_stolove_hry_rozsahy', [$kto]) as $r) {
            $cisla = \array_map('intval', \explode(',', (string)$r['hodnota']));
            $vysledok[(string)$r['kluc']] = (int)$r['zoznam'] === 1 ? $cisla : $cisla[0];
        }
        return $vysledok;
    }

    public static function idZAdresy(string $nazov = 'id'): int
    {
        $v = $_GET[$nazov] ?? null;
        return \is_string($v) && \preg_match('/^[0-9]{1,9}$/', $v) === 1 ? (int)$v : 0;
    }

    /** Všetko, čo treba na zobrazenie jednej hry; null, ak neexistuje alebo ju prihlásený nesmie vidieť. */
    public static function nacitaj(?int $kto, int $idHry): ?array
    {
        try {
            $hra = Db::vola('sp_stolove_hry_nacitaj', [$kto, $idHry])[0] ?? null;
            if ($hra === null) {
                return null;
            }
            $casti = [];
            foreach (['druhy', 'prilohy', 'komponenty', 'sekcie', 'polozky', 'vazby'] as $c) {
                $casti[$c] = Db::vola('sp_stolove_hry_casti', [$kto, $idHry, $c]);
            }
        } catch (DbChyba) {
            return null;
        }
        return ['hra' => $hra] + $casti;
    }

    public static function nenajdena(): never
    {
        Sablona::vykresli('chyba', ['nadpis' => Texty::text('stolove_hry.menu'), 'sprava' => Texty::text('stolove_hry.chyba_neexistuje')], 404);
        exit;
    }

    public static function chyba(DbChyba $e): string
    {
        return Texty::text(match ($e->kod()) {
            'PRISTUP_ZAMIETNUTY' => 'jadro.chyba.bez_opravnenia_sprava',
            'NEPLATNA_HODNOTA' => 'stolove_hry.chyba_neplatne',
            'NAZOV_OBSADENY' => 'stolove_hry.chyba_nazov',
            'HRA_NEEXISTUJE' => 'stolove_hry.chyba_neexistuje',
            'KONFLIKT_ZMENY' => 'stolove_hry.chyba_konflikt',
            'PRILIS_VELA' => 'stolove_hry.chyba_vela',
            'CHYBA_ZAKLAD' => 'stolove_hry.chyba_zaklad',
            'CHYBA_ROZSAH' => 'stolove_hry.chyba_rozsah',
            'MA_ROZSIRENIA' => 'stolove_hry.chyba_ma_rozsirenia',
            'ZMAZ_ROZSIRENIA' => 'stolove_hry.chyba_zmaz_rozsirenia',
            'MA_PODRADENE' => 'stolove_hry.chyba_ma_podradene',
            'VLASTNY_NAVRH' => 'stolove_hry.vlastny_navrh',
            'CHYBA_DOVOD' => 'stolove_hry.chyba_dovod',
            'ZIADOST_ZMENENA' => 'stolove_hry.chyba_ziadost_zmenena',
            'SUBEH' => 'stolove_hry.subeh',
            'JE_ROZSIRENIE' => 'stolove_hry.chyba_je_rozsirenie',
            'CHYBA_VAZBA' => 'stolove_hry.chyba_vazba',
            'VAZBA_UZ_JE' => 'stolove_hry.chyba_vazba_uz',
            'DVOJFAKTOR_POTREBNY' => 'role.chyba_2fa_potrebne',
            'OVERENIE_2FA' => 'nastavenie_2fa.chyba_kod',
            default => 'jadro.chyba.server_sprava',
        });
    }

    /** E-mail autorovi o zverejnení alebo vrátení; posiela sa až po uložení zmeny, chyba pošty zmenu neruší. */
    public static function oznamAutorovi(?array $r): void
    {
        if ($r === null || (string)$r['email'] === '') {
            return;
        }
        $druh = (int)$r['oznamenie'] === 1 ? 'zverejnena' : 'vratena';
        try {
            \Hsh\Jadro\Posta::posli((string)$r['email'], Texty::text("stolove_hry.email.$druh.predmet"),
                Texty::text("stolove_hry.email.$druh.telo", ['meno' => (string)$r['meno'], 'hra' => (string)$r['nazov'], 'poznamka' => (string)($r['poznamka'] ?? '-')]));
        } catch (\Throwable $e) {
            \Hsh\Jadro\Zaznam::chyba($e);
        }
    }

    /** Obsah hry po blokoch ako riadky textu; porovnáva sa ním pracovná kópia s hrou a zapisuje sa z toho história. @return array<string,list<string>> */
    public static function bloky(array $data): array
    {
        $h = $data['hra'];
        $riadky = static fn(?string $t): array => \array_values(\array_filter(\array_map('trim', \explode("\n", (string)$t)), static fn(string $r): bool => $r !== ''));
        $zaklad = [];
        foreach (['nazov' => $h['nazov'], 'typ' => Texty::text(self::TYPY[(int)$h['typ']]), 'autori' => $h['autori'], 'vydavatelia' => $h['vydavatelia'],
            'czsk_stav' => Texty::text(self::CZSK[$h['czsk_stav']]), 'rok_czsk' => $h['rok_czsk'], 'rok_originalu' => $h['rok_originalu'], 'rok_originalu_do' => $h['rok_originalu_do'],
            'hraci_od' => $h['hraci_od'], 'hraci_do' => $h['hraci_do'], 'minuty_od' => $h['minuty_od'], 'minuty_do' => $h['minuty_do'], 'vek' => $h['vek_od'], 'nahoda' => $h['nahoda']] as $k => $v) {
            if ((string)$v !== '') {
                $zaklad[] = Texty::text("stolove_hry.pole.$k") . ': ' . $v;
            }
        }
        $obsah = [];
        foreach ($data['komponenty'] as $k) {
            $obsah[] = ($k['id_nad'] !== null ? '– ' : '') . ($k['pocet'] !== null ? ((int)$k['viac_nez'] === 1 ? '>' : '') . $k['pocet'] . '× ' : '') . $k['nazov'];
        }
        $sekcie = [];
        foreach ($data['sekcie'] as $s) {
            $sekcie = [...$sekcie, (string)$s['nadpis'], ...$riadky($s['uvod'])];
            foreach ($data['polozky'] as $i) {
                if ((int)$i['id_sekcie'] === (int)$s['id']) {
                    $sekcie[] = '– ' . \trim((string)$i['nazov'] . ' ' . (string)$i['text']);
                }
            }
        }
        // nahraté súbory majú v adrese len náhodné meno, do textu patrí iba názov
        $prilohy = \array_map(static fn(array $r): string => Texty::text(self::DRUHY_PRILOH[$r['druh']]) . ': ' . $r['nazov']
            . (\str_starts_with((string)$r['cesta'], '/') ? '' : ' (' . $r['cesta'] . ')'), $data['prilohy']);
        $vazby = \array_map(static fn(array $r): string => (string)$r['nazov'], $data['vazby']);
        \sort($vazby);
        return ['zaklad' => $zaklad, 'popis' => $riadky($h['popis']), 'druhy' => \array_column($data['druhy'], 'nazov'),
            'obsah' => $obsah, 'sekcie' => $sekcie, 'prilohy' => \array_values($prilohy), 'vazby' => $vazby];
    }

    /** Zmenené bloky medzi dvoma stavmi hry. @return array<string,array{povodne:list<string>,nove:list<string>}> */
    public static function zmeny(array $povodna, array $nova): array
    {
        $a = self::bloky($povodna);
        $vysledok = [];
        foreach (self::bloky($nova) as $blok => $nove) {
            if ($a[$blok] !== $nove) {
                $vysledok[$blok] = ['povodne' => $a[$blok], 'nove' => $nove];
            }
        }
        return $vysledok;
    }

    /** Do histórie idú len riadky, ktoré ubudli a pribudli; pri zmene poradia celý blok. */
    public static function zmenyNaZapis(array $zmeny): string
    {
        foreach ($zmeny as &$z) {
            $ubudlo = \array_values(\array_diff($z['povodne'], $z['nove']));
            $pribudlo = \array_values(\array_diff($z['nove'], $z['povodne']));
            if ($ubudlo !== [] || $pribudlo !== []) {
                $z = ['povodne' => $ubudlo, 'nove' => $pribudlo];
            }
        }
        unset($z);
        return (string)\json_encode($zmeny, JSON_UNESCAPED_UNICODE | JSON_INVALID_UTF8_SUBSTITUTE);
    }

    /** Názvy blokov na vypísanie: „Popis, Obsah balenia“. */
    public static function menaBlokov(array $zmeny): string
    {
        return \implode(', ', \array_map(static fn(string $b): string => Texty::text("stolove_hry.blok_$b"), \array_keys($zmeny)));
    }

    /** Skupiny prihláseného so zoznamom členov. */
    public static function skupinyLudi(int $id): array
    {
        $skupiny = [];
        foreach (\Hsh\Jadro\Db::vola('sp_stolove_hry_skupiny', [$id]) as $r) {
            $s = (int)$r['id'];
            $skupiny[$s] ??= ['id' => $s, 'nazov' => (string)$r['nazov'], 'clenovia' => []];
            if ($r['id_pouzivatelia'] !== null) {
                $skupiny[$s]['clenovia'][] = ['id' => (int)$r['id_pouzivatelia'], 'meno' => (string)$r['meno']];
            }
        }
        return \array_values($skupiny);
    }

    /** Počet ľudí slovom: 1 človek, 3 ľudia, 5 ľudí. */
    public static function ludi(int $n): string
    {
        return Texty::text($n === 1 ? 'stolove_hry.pocet_clovek' : ($n >= 2 && $n <= 4 ? 'stolove_hry.pocet_ludia' : 'stolove_hry.pocet_ludi'), ['n' => $n]);
    }

    public static function post(string $k): string
    {
        return \is_string($_POST[$k] ?? null) ? \trim($_POST[$k]) : '';
    }

    public static function postId(string $k): ?int
    {
        return \preg_match('/^[1-9][0-9]{0,8}$/', self::post($k)) === 1 ? (int)self::post($k) : null;
    }

    /** Údaje formulára hry pre sp_stolove_hry_uloz; neplatné hodnoty odmietne databáza. */
    public static function udajeZPostu(): string
    {
        $mena = static fn(string $s): array => \array_values(\array_filter(\array_map('trim', \explode(',', $s)), static fn(string $m): bool => $m !== ''));
        $data = [
            'nazov' => self::post('nazov'),
            'typ' => (int)self::post('typ'),
            'czsk_stav' => self::post('czsk_stav'),
            'popis' => \str_replace("\r\n", "\n", self::post('popis')),
            'druhy' => \array_values(\array_map('intval', \array_filter((array)($_POST['druhy'] ?? []), 'is_string'))),
            'autori' => $mena(self::post('autori')),
            'vydavatelia' => $mena(self::post('vydavatelia')),
        ];
        foreach (self::CISLA as $k) {
            $v = self::post($k);
            $data[$k] = $v === '' ? null : (\preg_match('/^[0-9]{1,5}$/', $v) === 1 ? (int)$v : 'x');
        }
        if ($data['czsk_stav'] !== 'vydane') {
            $data['rok_czsk'] = null;
        }
        $data['zakladna'] = self::postId('zakladna');
        return (string)\json_encode($data, JSON_UNESCAPED_UNICODE | JSON_THROW_ON_ERROR);
    }

    /** "1-4", "2" alebo prázdne. */
    public static function rozsah(mixed $od, mixed $do): string
    {
        if ($od === null) {
            return '';
        }
        return $do === null || (int)$do === (int)$od ? (string)(int)$od : (int)$od . '-' . (int)$do;
    }

    /**
     * Vložený text rozdelí na riadky obsahu balenia, po jednom na riadok; odsadenie (2 medzery) znamená podriadenú položku.
     * Nič sa nezahadzuje. Súvislý text bez riadkov sa delí podľa bodkočiarok, čiarok mimo zátvoriek, odrážok a čísel.
     */
    public static function upravZoznam(string $text): string
    {
        $text = \trim(\str_replace(["\r\n", "\r", "\t"], ["\n", "\n", '  '], $text), "\n ");
        if ($text !== '' && !\str_contains($text, "\n")) {
            $text = (string)\preg_replace('/\s*[;•·▪●|]\s*|,(?![^()]*\))\s+|(?<=:)\s+|(?<=[\p{L})\].])\s+(?=\d{1,5}\+?\s*[x×]?\s+\p{L})/u', "\n", $text);
        }
        $vystup = [];
        foreach (\explode("\n", $text) as $r) {
            if (\trim($r) === '') {
                continue;
            }
            $odsadenie = \preg_match('/^ {2,}/', $r) === 1 ? '  ' : '';
            $vystup[] = $odsadenie . (string)\preg_replace('/^[-–—*•·▪●]\s+/u', '', \trim($r));
        }
        return \implode("\n", $vystup);
    }

    /** @return list<array{nazov:string,pocet:?int,viac:int,druh:string,uroven:int}> */
    public static function riadkyZoznamu(string $upraveny): array
    {
        $riadky = [];
        foreach ($upraveny === '' ? [] : \explode("\n", $upraveny) as $r) {
            $uroven = \str_starts_with($r, '  ') && $riadky !== [] ? 1 : 0;
            $r = \trim($r);
            $polozka = ['nazov' => $r, 'pocet' => null, 'viac' => 0, 'druh' => 'polozka', 'uroven' => $uroven];
            if (\str_ends_with($r, ':')) {
                $polozka['druh'] = 'nadpis';
            } elseif (\preg_match('/^(\d{1,5})\s*(\+)?\s*(?:[x×]\s*)?(?<=[\s+x×])(\S.*)$/u', $r, $m) === 1) {
                $polozka = ['nazov' => \trim($m[3]), 'pocet' => (int)$m[1], 'viac' => $m[2] === '+' ? 1 : 0, 'druh' => 'polozka', 'uroven' => $uroven];
            }
            $riadky[] = $polozka;
        }
        return $riadky;
    }

    /** Komponenty z databázy zoradí tak, že podriadené idú hneď za nadradeným. @return list<array<string,mixed>> */
    public static function strom(array $komponenty): array
    {
        $deti = [];
        foreach ($komponenty as $k) {
            $deti[(int)$k['id_nad']][] = $k;
        }
        $vystup = [];
        foreach ($deti[0] ?? [] as $k) {
            $vystup[] = $k + ['uroven' => 0, 'ma_deti' => isset($deti[(int)$k['id']])];
            foreach ($deti[(int)$k['id']] ?? [] as $p) {
                $vystup[] = $p + ['uroven' => 1, 'ma_deti' => false];
            }
        }
        return $vystup;
    }

    /** Kto si hry pozerá: prihlásený, alebo null (verejnosť vidí len zverejnené; stráži databáza). */
    public static function divak(): ?int
    {
        return Relacia::id() === null ? null : Relacia::vyzadujPrihlasenie();
    }

    public static function prihlaseny(): int
    {
        return Relacia::vyzadujPrihlasenie();
    }
}
