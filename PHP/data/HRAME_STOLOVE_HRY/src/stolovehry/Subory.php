<?php
declare(strict_types=1);

namespace Hsh\StoloveHry;

/**
 * Súbory hier (obrázky a PDF). Ležia mimo verejného priečinka pod menom podľa obsahu,
 * vydáva ich stolove_hry/subor.php len tomu, kto smie hru vidieť.
 */
final class Subory
{
    public const ADRESA = '/HRAME_STOLOVE_HRY/stolove_hry/subor.php?s=';
    public const TYPY = ['jpg' => 'image/jpeg', 'png' => 'image/png', 'gif' => 'image/gif', 'webp' => 'image/webp', 'pdf' => 'application/pdf'];
    private const NAHLAD = 720; // dlhšia strana náhľadu v bodoch
    private const BIELA = 238; // od tejto hodnoty sa bod na okraji považuje za biele pozadie
    private const NAZOV = '/^[0-9a-f]{64}\.(jpg|png|gif|webp|pdf)$/D';

    public static function priecinok(): string
    {
        return HSH_DATA . '/subory/stolove_hry';
    }

    /** Druh sa určuje podľa obsahu, nie podľa mena od používateľa. */
    public static function typ(string $subor): ?string
    {
        $h = (string)\file_get_contents($subor, false, null, 0, 12);
        return match (true) {
            \str_starts_with($h, "\xFF\xD8\xFF") => 'jpg',
            \str_starts_with($h, "\x89PNG\r\n\x1A\n") => 'png',
            \str_starts_with($h, 'GIF87a'), \str_starts_with($h, 'GIF89a') => 'gif',
            \str_starts_with($h, 'RIFF') && \substr($h, 8, 4) === 'WEBP' => 'webp',
            \str_starts_with($h, '%PDF-') => 'pdf',
            default => null,
        };
    }

    /** Skopíruje súbor do úložiska a vráti jeho adresu; null, ak to nie je obrázok ani PDF. */
    public static function uloz(string $zdroj): ?string
    {
        $typ = \is_file($zdroj) ? self::typ($zdroj) : null;
        if ($typ === null) {
            return null;
        }
        $nazov = \hash_file('sha256', $zdroj) . '.' . $typ;
        $dir = self::priecinok();
        if (!\is_dir($dir)) {
            \mkdir($dir, 0750, true);
        }
        if (!\is_file("$dir/$nazov") && !\copy($zdroj, "$dir/$nazov")) {
            return null;
        }
        self::nahlad($nazov);
        return self::ADRESA . $nazov;
    }

    /** Adresa zmenšeného obrázka pre zoznamy; cudzie adresy a iné súbory vráti bez zmeny. */
    public static function nahladAdresa(string $adresa): string
    {
        return \str_starts_with($adresa, self::ADRESA) ? $adresa . '&n=3' : $adresa;
    }

    /**
     * Cesta k náhľadu uloženého obrázka (WebP s priehľadnosťou); ak ešte nie je, vytvorí ho. Originál ostáva nezmenený.
     * Null = použiť originál (GIF, PDF, chýba rozšírenie GD alebo sa obrázok nedá prečítať).
     */
    public static function nahlad(string $nazov): ?string
    {
        $zdroj = self::cesta($nazov);
        $typ = \pathinfo($nazov, PATHINFO_EXTENSION);
        if ($zdroj === null || !\in_array($typ, ['jpg', 'png', 'webp'], true)) {
            return null;
        }
        $dir = self::priecinok() . '/nahlady';
        $ciel = $dir . '/' . \pathinfo($nazov, PATHINFO_FILENAME) . '.webp';
        if (\is_file($ciel)) {
            return $ciel;
        }
        // ručne opravená kópia (opravene\) má prednosť pred originálom a jej pozadie sa už neupravuje
        $opraveny = self::priecinok() . '/opravene/' . \pathinfo($nazov, PATHINFO_FILENAME) . '.png';
        $jeOpraveny = \is_file($opraveny);
        if ($jeOpraveny) {
            $zdroj = $opraveny;
            $typ = 'png';
        }
        $rozmer = \function_exists('imagewebp') ? @\getimagesize($zdroj) : false;
        // veľmi veľké obrázky sa nespracujú, aby nedošla pamäť
        if ($rozmer === false || $rozmer[0] * $rozmer[1] > 40_000_000) {
            return null;
        }
        if (\ini_get('memory_limit') !== '-1') {
            \ini_set('memory_limit', '384M');
        }
        $obraz = @\imagecreatefromstring((string)\file_get_contents($zdroj));
        if ($obraz === false) {
            return null;
        }
        // fotky z telefónu majú otočenie zapísané len v údajoch súboru
        if ($typ === 'jpg' && \function_exists('exif_read_data')) {
            try {
                $smer = (int)(\exif_read_data($zdroj)['Orientation'] ?? 1);
            } catch (\Throwable) {
                $smer = 1; // poškodené údaje o fotke náhľadu neprekážajú
            }
            $uhol = [3 => 180, 6 => 270, 8 => 90][$smer] ?? 0;
            if ($uhol !== 0) {
                $obraz = \imagerotate($obraz, $uhol, 0);
            }
        }
        $sirka = \imagesx($obraz);
        $vyska = \imagesy($obraz);
        $pomer = \min(1, self::NAHLAD / \max($sirka, $vyska));
        $maly = \imagecreatetruecolor(\max(1, (int)\round($sirka * $pomer)), \max(1, (int)\round($vyska * $pomer)));
        \imagealphablending($maly, false);
        \imagesavealpha($maly, true);
        \imagecopyresampled($maly, $obraz, 0, 0, 0, 0, \imagesx($maly), \imagesy($maly), $sirka, $vyska);
        if (!$jeOpraveny) {
            self::priehladnePozadie($maly);
        }
        if (!\is_dir($dir)) {
            \mkdir($dir, 0750, true);
        }
        // zápis cez dočasný súbor, aby sa nevydal rozpísaný náhľad
        $docasny = $ciel . '.' . \bin2hex(\random_bytes(4));
        if (!\imagewebp($maly, $docasny, 86) || !\rename($docasny, $ciel)) {
            return \is_file($ciel) ? $ciel : null;
        }
        return $ciel;
    }

    /**
     * Biele pozadie spojené s okrajom obrázka spraví priehľadným. Biele miesta vnútri krabice ostávajú.
     * Keď nie je biela aspoň polovica okraja (fotka, obálka na celú plochu), obrázok sa nemení.
     */
    private static function priehladnePozadie(\GdImage $o): void
    {
        $s = \imagesx($o);
        $v = \imagesy($o);
        // 2 = biele (pozadie), 1 = už priehľadné, 0 = obsah
        $druh = static function (int $c): int {
            if ((($c >> 24) & 127) > 100) {
                return 1;
            }
            $r = ($c >> 16) & 255;
            $g = ($c >> 8) & 255;
            $m = $c & 255;
            $min = \min($r, $g, $m);
            return $min >= self::BIELA && \max($r, $g, $m) - $min <= 10 ? 2 : 0;
        };
        $okraj = [];
        for ($x = 0; $x < $s; $x++) {
            $okraj[] = $x;
            $okraj[] = ($v - 1) * $s + $x;
        }
        for ($y = 1; $y < $v - 1; $y++) {
            $okraj[] = $y * $s;
            $okraj[] = $y * $s + $s - 1;
        }
        $biele = 0;
        foreach ($okraj as $i) {
            $biele += $druh(\imagecolorat($o, $i % $s, \intdiv($i, $s))) > 0 ? 1 : 0;
        }
        if ($biele < 0.5 * \count($okraj)) {
            return;
        }
        $bol = \str_repeat('.', $s * $v);
        $pozadie = [];
        $hrana = [];
        $rad = $okraj;
        while ($rad !== []) {
            $i = \array_pop($rad);
            if ($bol[$i] !== '.') {
                continue;
            }
            $x = $i % $s;
            $y = \intdiv($i, $s);
            if ($druh(\imagecolorat($o, $x, $y)) === 0) {
                $bol[$i] = 'h';
                $hrana[] = $i;
                continue;
            }
            $bol[$i] = 'p';
            $pozadie[] = $i;
            if ($x > 0) {
                $rad[] = $i - 1;
            }
            if ($x < $s - 1) {
                $rad[] = $i + 1;
            }
            if ($y > 0) {
                $rad[] = $i - $s;
            }
            if ($y < $v - 1) {
                $rad[] = $i + $s;
            }
        }
        // takmer prázdny výsledok znamená svetlý obsah, vtedy radšej nič nemeniť
        if (\count($pozadie) > 0.97 * $s * $v) {
            return;
        }
        foreach ($pozadie as $i) {
            \imagesetpixel($o, $i % $s, \intdiv($i, $s), 0x7FFFFFFF);
        }
        // vyhladenie okraja: svetlé body na hrane sa čiastočne spriehľadnia a zbavia bieleho nádychu
        foreach ($hrana as $i) {
            $x = $i % $s;
            $y = \intdiv($i, $s);
            $c = \imagecolorat($o, $x, $y);
            $r = ($c >> 16) & 255;
            $g = ($c >> 8) & 255;
            $m = $c & 255;
            $min = \min($r, $g, $m);
            if ($min <= 190) {
                continue;
            }
            $kryje = \max(0.15, (255 - $min) / 65);
            $f = static fn(int $z): int => \max(0, \min(255, (int)\round(255 - (255 - $z) / $kryje)));
            \imagesetpixel($o, $x, $y, ((int)\round(127 * (1 - $kryje)) << 24) | ($f($r) << 16) | ($f($g) << 8) | $f($m));
        }
    }

    /** Zmaže nahratý súbor s náhľadom. Ručne opravené kópie v priečinku opravene\ ostávajú. */
    public static function zmaz(string $nazov): void
    {
        $cesta = self::cesta($nazov);
        if ($cesta === null) {
            return;
        }
        $nahlad = self::priecinok() . '/nahlady/' . \pathinfo($nazov, PATHINFO_FILENAME) . '.webp';
        if (!@\unlink($cesta)) {
            \error_log('stolove_hry: subor sa nepodarilo zmazat: ' . $nazov);
            return;
        }
        if (\is_file($nahlad)) {
            @\unlink($nahlad);
        }
    }

    /** Po zmazaní alebo nahradení príloh zmaže tie súbory zo zoznamu, ktoré už nemá žiadna hra. */
    public static function zmazVolne(int $id, array $cesty): void
    {
        foreach (\array_unique($cesty) as $cesta) {
            if (!\str_starts_with((string)$cesta, self::ADRESA)) {
                continue;
            }
            $nazov = \substr((string)$cesta, \strlen(self::ADRESA));
            try {
                if ((int)(\Hsh\Jadro\Db::vola('sp_stolove_hry_subor_volny', [$id, $cesta, $nazov])[0]['volny'] ?? 0) === 1) {
                    self::zmaz($nazov);
                }
            } catch (\Hsh\Jadro\DbChyba $e) {
                // upratanie nesmie zhodiť už vykonanú úpravu
                \error_log('stolove_hry: kontrola suboru zlyhala: ' . $e->kod());
            }
        }
    }

    public static function poslany(string $pole): bool
    {
        return \is_array($_FILES[$pole] ?? null) && ($_FILES[$pole]['error'] ?? \UPLOAD_ERR_NO_FILE) !== \UPLOAD_ERR_NO_FILE;
    }

    /** Nahratý súbor z formulára. */
    public static function prijmi(array $f): ?string
    {
        if (($f['error'] ?? null) !== \UPLOAD_ERR_OK || !\is_string($f['tmp_name'] ?? null) || !\is_uploaded_file($f['tmp_name'])) {
            return null;
        }
        return self::uloz($f['tmp_name']);
    }

    public static function cesta(string $nazov): ?string
    {
        $c = self::priecinok() . '/' . $nazov;
        return \preg_match(self::NAZOV, $nazov) === 1 && \is_file($c) ? $c : null;
    }

    /** Najväčšia veľkosť, akú server pri nahrávaní prijme. */
    public static function najviac(): string
    {
        $na = static fn(string $v): int => (int)$v * (['K' => 1024, 'M' => 1048576, 'G' => 1073741824][\strtoupper(\substr($v, -1))] ?? 1);
        return (string)\round(\min($na((string)\ini_get('upload_max_filesize')), $na((string)\ini_get('post_max_size'))) / 1048576) . ' MB';
    }
}
