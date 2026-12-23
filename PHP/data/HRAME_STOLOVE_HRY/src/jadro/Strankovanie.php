<?php
declare(strict_types=1);

namespace Hsh\Jadro;

/** Stránkovanie zoznamov: počet záznamov na stranu je osobná voľba prihláseného (1 – 200). */
final class Strankovanie
{
    public const PONUKA = [10, 20, 50, 100];
    public const PREDVOLENE = 20;
    public const NAJVIAC = 200;

    public static function naStranu(int $id): int
    {
        try {
            $pocet = (int)(Db::vola('sp_strankovanie_nacitaj', [$id])[0]['na_stranu'] ?? self::PREDVOLENE);
        } catch (\Throwable) {
            return self::PREDVOLENE;
        }
        return $pocet >= 1 && $pocet <= self::NAJVIAC ? $pocet : self::PREDVOLENE;
    }

    /**
     * Ak požiadavka mení počet na stranu, overí a uloží ho a vráti sa na prvú stranu ($spat).
     * Inú požiadavku nechá tak.
     */
    public static function spracuj(int $id, string $spat): void
    {
        if (($_SERVER['REQUEST_METHOD'] ?? '') !== 'POST' || ($_POST['akcia'] ?? null) !== 'na_stranu') {
            return;
        }
        $zadane = \is_string($_POST['pocet'] ?? null) ? \trim($_POST['pocet']) : '';
        if (!Csrf::over()) {
            Hlaska::nastav('jadro.chyba.csrf');
        } elseif (\preg_match('/^[0-9]{1,3}$/', $zadane) !== 1 || (int)$zadane < 1 || (int)$zadane > self::NAJVIAC) {
            Hlaska::nastav('strankovanie.chyba_rozsah');
        } else {
            try {
                Db::zmena('sp_strankovanie_uloz', [$id, (int)$zadane]);
            } catch (DbChyba) {
                Hlaska::nastav('jadro.chyba.server_sprava');
            }
        }
        Sablona::presmeruj($spat);
    }
}
