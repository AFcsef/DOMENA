<?php
declare(strict_types=1);

namespace Hsh\Jadro;

/**
 * QR kód (ISO/IEC 18004) vytvorený na serveri, bez cudzej služby a bez JavaScriptu.
 * Len čo web potrebuje: bajtový režim, korekcia chýb M, verzie 1 až 13 (do 331 bajtov).
 */
final class QrKod
{
    /** verzia => [korekčné bajty na blok, bloky 1, dáta na blok 1, bloky 2 (o bajt dlhšie), pozície zarovnávacích vzorov] */
    private const VERZIE = [
        1 => [10, 1, 16, 0, []], 2 => [16, 1, 28, 0, [6, 18]], 3 => [26, 1, 44, 0, [6, 22]], 4 => [18, 2, 32, 0, [6, 26]],
        5 => [24, 2, 43, 0, [6, 30]], 6 => [16, 4, 27, 0, [6, 34]], 7 => [18, 4, 31, 0, [6, 22, 38]], 8 => [22, 2, 38, 2, [6, 24, 42]],
        9 => [22, 3, 36, 2, [6, 26, 46]], 10 => [26, 4, 43, 1, [6, 28, 50]], 11 => [30, 1, 50, 4, [6, 30, 54]],
        12 => [22, 6, 36, 2, [6, 32, 58]], 13 => [22, 8, 37, 1, [6, 34, 62]],
    ];

    /** @var array<int,array<int,int>> [y][x] 0/1 */
    private array $m = [];
    /** @var array<int,array<int,bool>> funkčné moduly (nemaskujú sa) */
    private array $f = [];
    private int $n = 0;

    /** SVG obrázok s bielym okrajom; $popis je text pre čítačky obrazovky (neescapovaný). */
    public static function svg(string $obsah, string $popis, int $rozmer = 260): string
    {
        $m = self::matica($obsah);
        $cesta = '';
        foreach ($m as $y => $riadok) {
            foreach ($riadok as $x => $b) {
                if ($b === 1) {
                    $cesta .= 'M' . ($x + 4) . ' ' . ($y + 4) . 'h1v1h-1z';
                }
            }
        }
        $s = \count($m) + 8;
        return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ' . $s . ' ' . $s . '" width="' . $rozmer . '" height="' . $rozmer
            . '" role="img" aria-label="' . Sablona::e($popis) . '" shape-rendering="crispEdges">'
            . '<rect width="' . $s . '" height="' . $s . '" fill="#fff"/><path d="' . $cesta . '" fill="#000"/></svg>';
    }

    /** @return array<int,array<int,int>> štvorcová matica modulov [y][x] */
    public static function matica(string $obsah): array
    {
        $dlzka = \strlen($obsah);
        foreach (self::VERZIE as $v => [$ec, $b1, $d1, $b2]) {
            $dat = $b1 * $d1 + $b2 * ($d1 + 1);
            $bitovDlzky = $v < 10 ? 8 : 16;
            if (4 + $bitovDlzky + 8 * $dlzka <= 8 * $dat) {
                $qr = new self();
                return $qr->zostav($v, $qr->kodove($v, $obsah, $dat, $bitovDlzky));
            }
        }
        throw new \InvalidArgumentException('QR: prilis dlhy obsah');
    }

    /** Dátové aj korekčné bajty preložené po blokoch. @return list<int> */
    private function kodove(int $v, string $obsah, int $dat, int $bitovDlzky): array
    {
        [$ec, $b1, $d1, $b2] = self::VERZIE[$v];
        $bity = '0100' . \str_pad(\decbin(\strlen($obsah)), $bitovDlzky, '0', STR_PAD_LEFT);
        foreach (\str_split($obsah) as $z) {
            $bity .= \str_pad(\decbin(\ord($z)), 8, '0', STR_PAD_LEFT);
        }
        $bity .= \str_repeat('0', \min(4, 8 * $dat - \strlen($bity)));
        $bity .= \str_repeat('0', (8 - \strlen($bity) % 8) % 8);
        $data = \array_map('bindec', \str_split($bity, 8));
        for ($i = 0; \count($data) < $dat; $i++) {
            $data[] = $i % 2 === 0 ? 236 : 17;
        }
        $bloky = [];
        $korekcie = [];
        $od = 0;
        for ($i = 0; $i < $b1 + $b2; $i++) {
            $kolko = $i < $b1 ? $d1 : $d1 + 1;
            $blok = \array_slice($data, $od, $kolko);
            $od += $kolko;
            $bloky[] = $blok;
            $korekcie[] = self::korekcia($blok, $ec);
        }
        $vysledok = [];
        for ($j = 0; $j < $d1 + 1; $j++) {
            foreach ($bloky as $blok) {
                if (isset($blok[$j])) {
                    $vysledok[] = (int)$blok[$j];
                }
            }
        }
        for ($j = 0; $j < $ec; $j++) {
            foreach ($korekcie as $k) {
                $vysledok[] = $k[$j];
            }
        }
        return $vysledok;
    }

    /** Reed-Solomonov zvyšok v GF(256), polynóm 0x11D. @return list<int> */
    public static function korekcia(array $data, int $pocet): array
    {
        $nasob = static function (int $x, int $y): int {
            $z = 0;
            for ($i = 7; $i >= 0; $i--) {
                $z = (($z << 1) ^ (($z >> 7) * 0x11D)) & 0xFF;
                $z ^= (($y >> $i) & 1) * $x;
            }
            return $z;
        };
        $gen = \array_fill(0, $pocet, 0);
        $gen[$pocet - 1] = 1;
        $koren = 1;
        for ($i = 0; $i < $pocet; $i++) {
            for ($j = 0; $j < $pocet; $j++) {
                $gen[$j] = $nasob($gen[$j], $koren) ^ ($gen[$j + 1] ?? 0);
            }
            $koren = $nasob($koren, 2);
        }
        $zvysok = \array_fill(0, $pocet, 0);
        foreach ($data as $b) {
            $faktor = (int)$b ^ (int)\array_shift($zvysok);
            $zvysok[] = 0;
            foreach ($gen as $i => $koef) {
                $zvysok[$i] ^= $nasob($koef, $faktor);
            }
        }
        return $zvysok;
    }

    /** @param list<int> $slova @return array<int,array<int,int>> */
    private function zostav(int $v, array $slova): array
    {
        $n = $this->n = 17 + 4 * $v;
        $this->m = \array_fill(0, $n, \array_fill(0, $n, 0));
        $this->f = \array_fill(0, $n, \array_fill(0, $n, false));
        for ($i = 0; $i < $n; $i++) { // časovacie vzory
            $this->daj(6, $i, $i % 2 === 0);
            $this->daj($i, 6, $i % 2 === 0);
        }
        foreach ([[3, 3], [$n - 4, 3], [3, $n - 4]] as [$sx, $sy]) { // rohové vzory s oddeľovačom
            for ($dy = -4; $dy <= 4; $dy++) {
                for ($dx = -4; $dx <= 4; $dx++) {
                    $d = \max(\abs($dx), \abs($dy));
                    if ($sx + $dx >= 0 && $sx + $dx < $n && $sy + $dy >= 0 && $sy + $dy < $n) {
                        $this->daj($sx + $dx, $sy + $dy, $d !== 2 && $d !== 4);
                    }
                }
            }
        }
        $zar = self::VERZIE[$v][4];
        $posledny = \count($zar) - 1;
        foreach ($zar as $i => $ax) {
            foreach ($zar as $j => $ay) {
                if (($i === 0 && ($j === 0 || $j === $posledny)) || ($i === $posledny && $j === 0)) {
                    continue;
                }
                for ($dy = -2; $dy <= 2; $dy++) {
                    for ($dx = -2; $dx <= 2; $dx++) {
                        $this->daj($ax + $dx, $ay + $dy, \max(\abs($dx), \abs($dy)) !== 1);
                    }
                }
            }
        }
        if ($v >= 7) { // údaj o verzii
            $zv = $v;
            for ($i = 0; $i < 12; $i++) {
                $zv = ($zv << 1) ^ (($zv >> 11) * 0x1F25);
            }
            $bity = ($v << 12) | $zv;
            for ($i = 0; $i < 18; $i++) {
                $a = $n - 11 + $i % 3;
                $b = \intdiv($i, 3);
                $this->daj($a, $b, (($bity >> $i) & 1) === 1);
                $this->daj($b, $a, (($bity >> $i) & 1) === 1);
            }
        }
        $this->format(0); // rezervuje miesto pred ukladaním dát

        $i = 0;
        $celkom = \count($slova) * 8;
        for ($pravy = $n - 1; $pravy >= 1; $pravy -= 2) {
            if ($pravy === 6) {
                $pravy = 5;
            }
            for ($k = 0; $k < $n; $k++) {
                for ($j = 0; $j < 2; $j++) {
                    $x = $pravy - $j;
                    $y = (($pravy + 1) & 2) === 0 ? $n - 1 - $k : $k;
                    if (!$this->f[$y][$x] && $i < $celkom) {
                        $this->m[$y][$x] = ($slova[$i >> 3] >> (7 - ($i & 7))) & 1;
                        $i++;
                    }
                }
            }
        }

        $najlepsia = 0;
        $skore = PHP_INT_MAX;
        for ($maska = 0; $maska < 8; $maska++) {
            $this->maskuj($maska);
            $this->format($maska);
            $s = $this->penalizacia();
            if ($s < $skore) {
                $skore = $s;
                $najlepsia = $maska;
            }
            $this->maskuj($maska); // späť
        }
        $this->maskuj($najlepsia);
        $this->format($najlepsia);
        return $this->m;
    }

    private function daj(int $x, int $y, bool $tmavy): void
    {
        $this->m[$y][$x] = $tmavy ? 1 : 0;
        $this->f[$y][$x] = true;
    }

    /** Údaj o úrovni korekcie (M = 00) a maske. */
    private function format(int $maska): void
    {
        $zv = $maska;
        for ($i = 0; $i < 10; $i++) {
            $zv = ($zv << 1) ^ (($zv >> 9) * 0x537);
        }
        $bity = (($maska << 10) | $zv) ^ 0x5412;
        $b = static fn(int $i): bool => (($bity >> $i) & 1) === 1;
        $n = $this->n;
        for ($i = 0; $i <= 5; $i++) {
            $this->daj(8, $i, $b($i));
        }
        $this->daj(8, 7, $b(6));
        $this->daj(8, 8, $b(7));
        $this->daj(7, 8, $b(8));
        for ($i = 9; $i < 15; $i++) {
            $this->daj(14 - $i, 8, $b($i));
        }
        for ($i = 0; $i < 8; $i++) {
            $this->daj($n - 1 - $i, 8, $b($i));
        }
        for ($i = 8; $i < 15; $i++) {
            $this->daj(8, $n - 15 + $i, $b($i));
        }
        $this->daj(8, $n - 8, true);
    }

    private function maskuj(int $maska): void
    {
        for ($y = 0; $y < $this->n; $y++) {
            for ($x = 0; $x < $this->n; $x++) {
                if ($this->f[$y][$x]) {
                    continue;
                }
                $otocit = match ($maska) {
                    0 => ($x + $y) % 2,
                    1 => $y % 2,
                    2 => $x % 3,
                    3 => ($x + $y) % 3,
                    4 => (\intdiv($x, 3) + \intdiv($y, 2)) % 2,
                    5 => $x * $y % 2 + $x * $y % 3,
                    6 => ($x * $y % 2 + $x * $y % 3) % 2,
                    default => (($x + $y) % 2 + $x * $y % 3) % 2,
                } === 0;
                if ($otocit) {
                    $this->m[$y][$x] ^= 1;
                }
            }
        }
    }

    /** Hodnotenie čitateľnosti podľa normy (menšie je lepšie). */
    private function penalizacia(): int
    {
        $n = $this->n;
        $riadky = [];
        $stlpce = \array_fill(0, $n, '');
        $tmave = 0;
        foreach ($this->m as $riadok) {
            $riadky[] = \implode('', $riadok);
            foreach ($riadok as $x => $b) {
                $stlpce[$x] .= $b;
                $tmave += $b;
            }
        }
        $s = 0;
        foreach (\array_merge($riadky, $stlpce) as $r) {
            \preg_match_all('/0{5,}|1{5,}/', $r, $behy);
            foreach ($behy[0] as $beh) {
                $s += \strlen($beh) - 2;
            }
            $s += 40 * \preg_match_all('/(?=10111010000|00001011101)/', $r);
        }
        for ($y = 0; $y < $n - 1; $y++) {
            for ($x = 0; $x < $n - 1; $x++) {
                $b = $this->m[$y][$x];
                if ($b === $this->m[$y][$x + 1] && $b === $this->m[$y + 1][$x] && $b === $this->m[$y + 1][$x + 1]) {
                    $s += 3;
                }
            }
        }
        return $s + 10 * \intdiv((int)\abs($tmave * 100 / ($n * $n) - 50), 5);
    }
}
