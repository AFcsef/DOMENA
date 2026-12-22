<?php
declare(strict_types=1);

namespace Hsh\Jadro;

/** Spoločná kontrola vstupu pre všetky stránky: poškodené UTF-8 a nulové znaky sa odmietnu ešte pred spracovaním. */
final class Vstup
{
    private const MAX_POLI = 500;

    public static function platny(array $hodnoty, int $hlbka = 0): bool
    {
        if ($hlbka > 3 || \count($hodnoty) > self::MAX_POLI) {
            return false;
        }
        foreach ($hodnoty as $kluc => $hodnota) {
            foreach ([(string)$kluc, \is_string($hodnota) ? $hodnota : ''] as $t) {
                if (!\mb_check_encoding($t, 'UTF-8') || \str_contains($t, "\0")) {
                    return false;
                }
            }
            if (\is_array($hodnota) && !self::platny($hodnota, $hlbka + 1)) {
                return false;
            }
        }
        return true;
    }

    /** Neplatnú požiadavku ukončí odpoveďou 400. */
    public static function vyzadujPlatny(): void
    {
        if (self::platny($_GET) && self::platny($_POST)) {
            return;
        }
        Sablona::vykresli('chyba', ['nadpis' => Texty::text('jadro.chyba.server_nadpis'), 'sprava' => Texty::text('role.chyba_neplatne')], 400);
        exit;
    }
}
