<?php
declare(strict_types=1);
// Test QR kódu: maticu prečíta späť vlastná čítačka (samostatne napísaná podľa normy) a porovná obsah aj Reed-Solomon.
// Nie je to náhrada za naskenovanie telefónom.
$d = dirname(__DIR__) . '/data/HRAME_STOLOVE_HRY/src/jadro';
require $d . '/Sablona.php';
require $d . '/QrKod.php';

use Hsh\Jadro\QrKod;

$ok = 0; $zle = 0;
function t(string $n, bool $v): void { global $ok, $zle; if ($v) { $ok++; } else { $zle++; echo "CHYBA: $n\n"; } }

const FORMAT_M = ['101010000010010', '101000100100101', '101111001111100', '101101101001011', '100010111111001', '100000011001110', '100111110010111', '100101010100000'];
const SPOLU = [1 => 26, 44, 70, 100, 134, 172, 196, 242, 292, 346, 404, 466, 532];
const EC_NA_BLOK = [1 => 10, 16, 26, 18, 24, 16, 18, 22, 22, 26, 30, 22, 22];
const BLOKY = [1 => 1, 1, 1, 2, 2, 4, 4, 4, 5, 5, 5, 8, 9];

t('Reed-Solomon: znama vzorka HELLO WORLD 1-M', QrKod::korekcia([32, 91, 11, 120, 209, 114, 220, 77, 67, 64, 236, 17, 236, 17, 236, 17], 10) === [196, 35, 39, 119, 235, 215, 231, 226, 93, 23]);

/** Syndrómy musia byť nulové (vyhodnotenie cez tabuľky logaritmov). */
function syndromyNulove(array $blok, int $ec): bool
{
    $exp = []; $log = []; $x = 1;
    for ($i = 0; $i < 255; $i++) { $exp[$i] = $x; $log[$x] = $i; $x <<= 1; if ($x > 255) { $x ^= 0x11D; } }
    for ($s = 0; $s < $ec; $s++) {
        $h = 0;
        foreach ($blok as $b) { $h = ($h === 0 ? 0 : $exp[($log[$h] + $s) % 255]) ^ $b; }
        if ($h !== 0) { return false; }
    }
    return true;
}

function citaj(array $m): ?string
{
    $n = count($m); $v = intdiv($n - 17, 4);
    $bit = static fn(int $x, int $y): int => $m[$y][$x];
    $f = '';
    foreach ([[0, 8], [1, 8], [2, 8], [3, 8], [4, 8], [5, 8], [7, 8], [8, 8], [8, 7], [8, 5], [8, 4], [8, 3], [8, 2], [8, 1], [8, 0]] as [$x, $y]) { $f .= $bit($x, $y); }
    $maska = array_search($f, FORMAT_M, true);
    if ($maska === false || $bit(8, $n - 8) !== 1) { return null; }
    // funkčné oblasti
    $zar = [];
    if ($v > 1) {
        $pocet = intdiv($v, 7) + 2; $posl = 4 * $v + 10;
        $krok = intdiv($posl - 6 + intdiv($pocet - 1, 2), $pocet - 1); $krok += $krok % 2;
        $zar = [6];
        for ($i = $pocet - 2; $i >= 0; $i--) { $zar[] = $posl - $i * $krok; }
    }
    $funkcny = static function (int $x, int $y) use ($n, $v, $zar): bool {
        if ($x === 6 || $y === 6) { return true; }
        if (($x < 9 && $y < 9) || ($x >= $n - 8 && $y < 9) || ($x < 9 && $y >= $n - 8)) { return true; }
        if ($v >= 7 && (($x >= $n - 11 && $y < 6) || ($y >= $n - 11 && $x < 6))) { return true; }
        foreach ($zar as $ax) {
            foreach ($zar as $ay) {
                if (($ax === 6 && $ay === 6) || ($ax === 6 && $ay === $n - 7) || ($ax === $n - 7 && $ay === 6)) { continue; }
                if (abs($x - $ax) <= 2 && abs($y - $ay) <= 2) { return true; }
            }
        }
        return false;
    };
    $bity = ''; $hore = true;
    for ($p = $n - 1; $p > 0; $p -= 2) {
        if ($p === 6) { $p--; }
        for ($k = 0; $k < $n; $k++) {
            $y = $hore ? $n - 1 - $k : $k;
            foreach ([$p, $p - 1] as $x) {
                if ($funkcny($x, $y)) { continue; }
                $inv = match ($maska) {
                    0 => ($y + $x) % 2 === 0, 1 => $y % 2 === 0, 2 => $x % 3 === 0, 3 => ($y + $x) % 3 === 0,
                    4 => (intdiv($y, 2) + intdiv($x, 3)) % 2 === 0, 5 => ($y * $x) % 2 + ($y * $x) % 3 === 0,
                    6 => (($y * $x) % 2 + ($y * $x) % 3) % 2 === 0, 7 => (($y + $x) % 2 + ($y * $x) % 3) % 2 === 0,
                };
                $bity .= $bit($x, $y) ^ (int)$inv;
            }
        }
        $hore = !$hore;
    }
    $spolu = SPOLU[$v]; $pb = BLOKY[$v]; $ec = EC_NA_BLOK[$v];
    if (intdiv(strlen($bity), 8) !== $spolu) { return null; }
    $slova = array_map('bindec', str_split(substr($bity, 0, 8 * $spolu), 8));
    $dat = $spolu - $ec * $pb; $kratke = intdiv($dat, $pb); $dlhych = $dat % $pb;
    $bloky = array_fill(0, $pb, []); $i = 0;
    for ($j = 0; $j <= $kratke; $j++) {
        for ($b = 0; $b < $pb; $b++) {
            if ($j < $kratke || $b >= $pb - $dlhych) { $bloky[$b][] = $slova[$i++]; }
        }
    }
    $data = $bloky;
    for ($j = 0; $j < $ec; $j++) {
        for ($b = 0; $b < $pb; $b++) { $bloky[$b][] = $slova[$i++]; }
    }
    foreach ($bloky as $blok) {
        if (!syndromyNulove($blok, $ec)) { return null; }
    }
    $s = '';
    foreach ($data as $blok) { foreach ($blok as $b) { $s .= str_pad(decbin((int)$b), 8, '0', STR_PAD_LEFT); } }
    if (substr($s, 0, 4) !== '0100') { return null; }
    $lb = $v < 10 ? 8 : 16; $dl = bindec(substr($s, 4, $lb)); $von = '';
    for ($k = 0; $k < $dl; $k++) { $von .= chr((int)bindec(substr($s, 4 + $lb + 8 * $k, 8))); }
    return $von;
}

$verzie = [];
foreach (range(1, 331, 3) as $dlzka) {
    $obsah = substr(str_repeat('otpauth://totp/Test?secret=JBSWY3DPEHPK3PXP&n=0123456789', 7), 0, $dlzka);
    $m = QrKod::matica($obsah);
    $verzie[intdiv(count($m) - 17, 4)] = true;
    t("precitanie obsahu dlzky $dlzka", citaj($m) === $obsah);
}
t('preskusane vsetky verzie 1 az 13', count($verzie) === 13);
$m = QrKod::matica(str_repeat('a', 150)); // verzia 8, údaj o verzii
$vi = ''; for ($i = 17; $i >= 0; $i--) { $vi .= $m[intdiv($i, 3)][count($m) - 11 + $i % 3]; }
t('udaj o verzii 8', $vi === '001000010110111100');
try { QrKod::matica(str_repeat('a', 332)); t('prilis dlhy obsah odmietnuty', false); } catch (InvalidArgumentException) { t('prilis dlhy obsah odmietnuty', true); }
$svg = QrKod::svg('skuska', 'popis "<x>"');
t('SVG: popis escapovany, bez skriptu a externych odkazov', str_contains($svg, 'popis &quot;&lt;x&gt;&quot;') && !str_contains($svg, '<script') && !str_contains($svg, 'href'));
echo "Vysledok: $ok OK, $zle chyb\n";
exit($zle > 0 ? 1 : 0);
