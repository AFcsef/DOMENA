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
    private const NAHLAD = 480; // dlhšia strana náhľadu v bodoch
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
        return \str_starts_with($adresa, self::ADRESA) ? $adresa . '&n=1' : $adresa;
    }

    /**
     * Cesta k náhľadu uloženého obrázka; ak ešte nie je, vytvorí ho. Originál ostáva nezmenený.
     * Null = použiť originál (malý obrázok, GIF, PDF, chýba rozšírenie GD alebo sa obrázok nedá prečítať).
     */
    public static function nahlad(string $nazov): ?string
    {
        $zdroj = self::cesta($nazov);
        $typ = \pathinfo($nazov, PATHINFO_EXTENSION);
        if ($zdroj === null || !\in_array($typ, ['jpg', 'png', 'webp'], true)) {
            return null;
        }
        $dir = self::priecinok() . '/nahlady';
        $ciel = "$dir/$nazov";
        if (\is_file($ciel)) {
            return $ciel;
        }
        $rozmer = \function_exists('imagecreatetruecolor') ? @\getimagesize($zdroj) : false;
        // veľmi veľké obrázky sa nespracujú, aby nedošla pamäť
        if ($rozmer === false || \max($rozmer[0], $rozmer[1]) <= self::NAHLAD || $rozmer[0] * $rozmer[1] > 40_000_000) {
            return null;
        }
        $limit = \ini_get('memory_limit');
        if ($limit !== '-1') {
            @\ini_set('memory_limit', '384M');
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
        $pomer = self::NAHLAD / \max($sirka, $vyska);
        $maly = \imagecreatetruecolor(\max(1, (int)\round($sirka * $pomer)), \max(1, (int)\round($vyska * $pomer)));
        \imagealphablending($maly, false);
        \imagesavealpha($maly, true);
        \imagecopyresampled($maly, $obraz, 0, 0, 0, 0, \imagesx($maly), \imagesy($maly), $sirka, $vyska);
        if (!\is_dir($dir)) {
            \mkdir($dir, 0750, true);
        }
        // zápis cez dočasný súbor, aby sa nevydal rozpísaný náhľad
        $docasny = $ciel . '.' . \bin2hex(\random_bytes(4));
        $ok = match ($typ) {
            'jpg' => \imagejpeg($maly, $docasny, 82),
            'png' => \imagepng($maly, $docasny, 9),
            default => \imagewebp($maly, $docasny, 82),
        };
        if (!$ok || !@\rename($docasny, $ciel)) {
            @\unlink($docasny);
            return \is_file($ciel) ? $ciel : null;
        }
        return $ciel;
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
