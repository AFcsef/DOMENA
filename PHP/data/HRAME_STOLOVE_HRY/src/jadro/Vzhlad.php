<?php
declare(strict_types=1);

namespace Hsh\Jadro;

/** Farba zvýraznenia webu (tabuľka `vzhlad`); tvar stráži aj databáza, čitateľnosť sa overuje tu. */
final class Vzhlad
{
    public const POVODNA = '#4f46e5';
    private const MIN_KONTRAST = 4.5; // biely text na tlačidle (WCAG AA)

    public static function jeTvar(string $farba): bool
    {
        return \preg_match('/^#[0-9a-f]{6}$/D', $farba) === 1;
    }

    /** Kontrast farby voči bielej (1 až 21). */
    public static function kontrast(string $farba): float
    {
        $jas = 0.0;
        foreach ([0.2126, 0.7152, 0.0722] as $i => $vaha) {
            $c = \hexdec(\substr($farba, 1 + 2 * $i, 2)) / 255;
            $jas += $vaha * ($c <= 0.04045 ? $c / 12.92 : (($c + 0.055) / 1.055) ** 2.4);
        }
        return 1.05 / ($jas + 0.05);
    }

    public static function jeCitatelna(string $farba): bool
    {
        return self::jeTvar($farba) && self::kontrast($farba) >= self::MIN_KONTRAST;
    }

    /** @return array{farba:string,verzia:int} */
    public static function nacitaj(): array
    {
        $r = Db::vola('sp_vzhlad_nacitaj')[0] ?? [];
        $farba = (string)($r['farba'] ?? '');
        return ['farba' => self::jeTvar($farba) ? $farba : self::POVODNA, 'verzia' => (int)($r['verzia'] ?? 0)];
    }
}
