<?php
declare(strict_types=1);

namespace Hsh\Jadro;

/** Skloňovanie jednotky nastavenia podľa čísla (1 deň, 2 až 4 dni, inak dní). Tvary sú v tabuľke `texty`. */
final class Jednotka
{
    /** Hodnota stĺpca nastavenia.jednotka => časť kľúča textu. */
    private const SKUPINY = ['dni' => 'dni', 'pokusy' => 'pokusy', 'minúty' => 'minuty', 'hodiny' => 'hodiny', 'znaky' => 'znaky'];

    public static function tvar(int $pocet, string $jednotka): string
    {
        $skupina = self::SKUPINY[$jednotka] ?? null;
        if ($skupina === null) {
            return $jednotka; // skratky ako „ks“ sa neskloňujú
        }
        $n = \abs($pocet);
        $pad = $n === 1 ? 'jedna' : ($n >= 2 && $n <= 4 ? 'malo' : 'vela');
        $text = Texty::text("jednotka.{$skupina}.{$pad}");
        return $text === '' ? $jednotka : $text;
    }
}
