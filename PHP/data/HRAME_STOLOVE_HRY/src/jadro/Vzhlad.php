<?php
declare(strict_types=1);

namespace Hsh\Jadro;

/** Vzhľad webu (tabuľka `vzhlad`); tvar a povolené voľby stráži aj databáza, čitateľnosť farieb a logo sa overujú tu. */
final class Vzhlad
{
    /** Predvolené hodnoty (zhodujú sa s predvolenými v tabuľke a v styl.css). */
    public const PREDVOLENE = [
        'farba' => '#4f46e5', 'pozadie' => '#f6f7f9', 'rezim' => 'svetly', 'pismo' => 'system',
        'velkost' => 'bezna', 'zaoblenie' => 'stredne', 'hustota' => 'bezna',
    ];

    /** Povolené voľby: pole => [hodnota => kľúč textu]. */
    public const VOLBY = [
        'rezim' => ['svetly' => 'vzhlad.rezim.svetly', 'tmavy' => 'vzhlad.rezim.tmavy', 'system' => 'vzhlad.rezim.system'],
        'pismo' => ['system' => 'vzhlad.pismo.system', 'siroke' => 'vzhlad.pismo.siroke', 'patkove' => 'vzhlad.pismo.patkove'],
        'velkost' => ['mala' => 'vzhlad.velkost.mala', 'bezna' => 'vzhlad.bezna', 'velka' => 'vzhlad.velkost.velka'],
        'zaoblenie' => ['ziadne' => 'vzhlad.zaoblenie.ziadne', 'male' => 'vzhlad.zaoblenie.male', 'stredne' => 'vzhlad.zaoblenie.stredne', 'velke' => 'vzhlad.zaoblenie.velke'],
        'hustota' => ['kompaktna' => 'vzhlad.hustota.kompaktna', 'bezna' => 'vzhlad.bezna', 'vzdusna' => 'vzhlad.hustota.vzdusna'],
    ];

    /** Čitateľné farby, z ktorých si môže vyberať používateľ (rovnaké hodnoty sú v styl.css). */
    public const PALETA = [
        'indigova' => '#4f46e5', 'modra' => '#1d4ed8', 'tyrkysova' => '#0f766e', 'zelena' => '#15803d',
        'vinova' => '#9f1239', 'cervena' => '#b91c1c', 'fialova' => '#7e22ce', 'hneda' => '#92400e',
    ];

    public const PALETA_TEXT = [
        'indigova' => 'vzhlad.farba.indigova', 'modra' => 'vzhlad.farba.modra', 'tyrkysova' => 'vzhlad.farba.tyrkysova', 'zelena' => 'vzhlad.farba.zelena',
        'vinova' => 'vzhlad.farba.vinova', 'cervena' => 'vzhlad.farba.cervena', 'fialova' => 'vzhlad.farba.fialova', 'hneda' => 'vzhlad.farba.hneda',
    ];

    /** Osobné voľby, ktoré môžu nahradiť nastavenie webu. */
    public const OSOBNE = ['rezim', 'velkost', 'hustota'];

    public const LOGO_MAX_BAJTOV = 204800;
    private const LOGO_MAX_ROZMER = 512;
    private const MIN_KONTRAST = 4.5;          // biely text na tlačidle (WCAG AA)
    private const MIN_KONTRAST_POZADIA = 4.2;  // tlmený text na pozadí stránky (predvolené pozadie má 4,5)
    private const TLMENY_TEXT = '#6b7280';

    public static function jeTvar(string $farba): bool
    {
        return \preg_match('/^#[0-9a-f]{6}$/D', $farba) === 1;
    }

    private static function jas(string $farba): float
    {
        $jas = 0.0;
        foreach ([0.2126, 0.7152, 0.0722] as $i => $vaha) {
            $c = \hexdec(\substr($farba, 1 + 2 * $i, 2)) / 255;
            $jas += $vaha * ($c <= 0.04045 ? $c / 12.92 : (($c + 0.055) / 1.055) ** 2.4);
        }
        return $jas;
    }

    /** Kontrast dvoch farieb (1 až 21). */
    public static function kontrast(string $farba, string $druha = '#ffffff'): float
    {
        $a = self::jas($farba) + 0.05;
        $b = self::jas($druha) + 0.05;
        return \max($a, $b) / \min($a, $b);
    }

    public static function jeCitatelna(string $farba): bool
    {
        return self::jeTvar($farba) && self::kontrast($farba) >= self::MIN_KONTRAST;
    }

    public static function jeSvetlePozadie(string $farba): bool
    {
        return self::jeTvar($farba) && self::jas($farba) > self::jas(self::TLMENY_TEXT)
            && self::kontrast($farba, self::TLMENY_TEXT) >= self::MIN_KONTRAST_POZADIA;
    }

    /** @return array<string,mixed> farba, pozadie, rezim, pismo, velkost, zaoblenie, hustota, ma_logo, verzia */
    public static function nacitaj(): array
    {
        $r = Db::vola('sp_vzhlad_nacitaj')[0] ?? [];
        $v = [];
        foreach (self::PREDVOLENE as $pole => $predvolena) {
            $h = (string)($r[$pole] ?? '');
            $platna = isset(self::VOLBY[$pole]) ? isset(self::VOLBY[$pole][$h]) : self::jeTvar($h);
            $v[$pole] = $platna ? $h : $predvolena;
        }
        $povolene = \explode(',', (string)($r['povolene_farby'] ?? ''));
        $v['povolene_farby'] = \array_values(\array_intersect(\array_keys(self::PALETA), $povolene));
        $v['ma_logo'] = (int)($r['ma_logo'] ?? 0) === 1;
        $v['verzia'] = (int)($r['verzia'] ?? 0);
        return $v;
    }

    /** @return array<string,mixed> osobné voľby; null = podľa webu */
    public static function osobne(int $id): array
    {
        $r = Db::vola('sp_vzhlad_osobny_nacitaj', [$id])[0] ?? [];
        $v = [];
        foreach (self::OSOBNE as $pole) {
            $h = (string)($r[$pole] ?? '');
            $v[$pole] = isset(self::VOLBY[$pole][$h]) ? $h : null;
        }
        $farba = (string)($r['farba'] ?? '');
        $v['farba'] = isset(self::PALETA[$farba]) ? $farba : null;
        $v['animacie'] = (int)($r['animacie'] ?? 1) === 1;
        $v['odkazy_nova_karta'] = (int)($r['odkazy_nova_karta'] ?? 1) === 1;
        return $v;
    }

    /**
     * Vzhľad pre konkrétnu stránku: web, a ak je niekto prihlásený, aj jeho osobné voľby.
     *
     * @return array<string,mixed> ako nacitaj() plus osobna_farba (kód alebo null) a animacie
     */
    public static function platny(?int $id): array
    {
        $v = self::nacitaj();
        $v['osobna_farba'] = null;
        $v['animacie'] = true;
        $v['odkazy_nova_karta'] = true;
        if ($id !== null) {
            $o = self::osobne($id);
            foreach (self::OSOBNE as $pole) {
                $v[$pole] = $o[$pole] ?? $v[$pole];
            }
            // farba, ktorú správca prestal povoľovať, sa nepoužije
            $v['osobna_farba'] = \in_array($o['farba'], $v['povolene_farby'], true) ? $o['farba'] : null;
            $v['animacie'] = $o['animacie'];
            $v['odkazy_nova_karta'] = $o['odkazy_nova_karta'];
        }
        return $v;
    }

    /** Obsah loga (PNG) alebo null. */
    public static function logo(): ?string
    {
        $b = Db::vola('sp_vzhlad_logo')[0]['logo'] ?? null;
        $obsah = \is_string($b) ? \base64_decode($b, true) : false;
        return $obsah === false ? null : $obsah;
    }

    /**
     * Overí PNG a poskladá ho nanovo len z obrazových častí (bez textov, EXIF a prilepených dát).
     * Vráti null, ak súbor nie je platný PNG v povolenej veľkosti.
     */
    public static function vycistiPng(string $data): ?string
    {
        $dlzka = \strlen($data);
        if ($dlzka > self::LOGO_MAX_BAJTOV || !\str_starts_with($data, "\x89PNG\r\n\x1a\n")) {
            return null;
        }
        $von = "\x89PNG\r\n\x1a\n";
        $obraz = '';
        $rozmery = null;
        for ($p = 8; $p + 12 <= $dlzka; $p += 12 + $n) {
            $n = \unpack('N', $data, $p)[1];
            if ($n > $dlzka - $p - 12) {
                return null;
            }
            $typ = \substr($data, $p + 4, 4);
            $cast = \substr($data, $p, 12 + $n);
            if (\hash('crc32b', \substr($cast, 4, 4 + $n), true) !== \substr($cast, 8 + $n)) {
                return null;
            }
            if ($rozmery === null) {
                if ($typ !== 'IHDR' || $n !== 13) {
                    return null;
                }
                $rozmery = \unpack('Nsirka/Nvyska', $data, $p + 8);
                if (\min($rozmery) < 1 || \max($rozmery) > self::LOGO_MAX_ROZMER) {
                    return null;
                }
            }
            if ($typ === 'IDAT') {
                $obraz .= \substr($cast, 8, $n);
            }
            if (\in_array($typ, ['IHDR', 'PLTE', 'tRNS', 'IDAT', 'IEND'], true)) {
                $von .= $cast;
            }
            if ($typ === 'IEND') {
                // obraz sa musí dať rozbaliť a nesmie byť väčší, než dovoľujú rozmery (16 bit RGBA)
                $max = $rozmery['vyska'] * (1 + $rozmery['sirka'] * 8) + 1024;
                \set_error_handler(static fn(): bool => true);
                try {
                    $pixely = \gzuncompress($obraz, $max);
                } finally {
                    \restore_error_handler();
                }
                return $pixely === false || $pixely === '' ? null : $von;
            }
        }
        return null;
    }
}
