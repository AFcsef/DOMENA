<?php
declare(strict_types=1);

namespace Hsh\Jadro;

/** Jednorazová hláška po presmerovaní (uložená v relácii ako kľúč textu, nikdy ako hotový text). */
final class Hlaska
{
    public static function nastav(string $kluc): void
    {
        $_SESSION['hlaska'] = $kluc;
    }

    /** Vráti text hlášky a zabudne ju; neplatný kľúč sa ignoruje. */
    public static function vezmi(): ?string
    {
        $kluc = $_SESSION['hlaska'] ?? null;
        unset($_SESSION['hlaska']);
        if (!\is_string($kluc) || \preg_match('/^[a-z0-9_.]{3,100}$/', $kluc) !== 1) {
            return null;
        }
        $t = Texty::text($kluc);
        return $t === '' ? null : $t;
    }
}