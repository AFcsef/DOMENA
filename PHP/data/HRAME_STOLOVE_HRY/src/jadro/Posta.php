<?php
declare(strict_types=1);

namespace Hsh\Jadro;

/**
 * Odosielanie e-mailov. ZATIAĽ VYPNUTÉ: kým nie je overené SPF a DKIM pre odosielateľa, sa nič neposiela.
 * V lokálnom vývoji (len loopback) sa text správy zapíše do lokálneho súboru, aby sa dali odkazy vyskúšať.
 * Mimo lokálneho vývoja sa zapíše len udalosť bez adresy a bez odkazu (v logoch nesmú byť tokeny).
 */
final class Posta
{
    /** $doZaznamu: čo sa smie zapísať do lokálneho súboru namiesto textu (keď text obsahuje neukladanú časť). */
    public static function posli(string $komu, string $predmet, string $text, ?string $doZaznamu = null): void
    {
        if (Konfiguracia::lokalnyVyvoj()) {
            $zaznam = '--- ' . \gmdate('c') . "\nKomu: {$komu}\nPredmet: {$predmet}\n" . ($doZaznamu ?? $text) . "\n\n";
            @\file_put_contents(HSH_DATA . '/logy/posta_lokalna.log', $zaznam, FILE_APPEND | LOCK_EX);
            return;
        }
        @\file_put_contents(
            HSH_DATA . '/logy/posta.log',
            \gmdate('c') . " e-mail neodoslany (odosielanie nie je zapnute): {$predmet}\n",
            FILE_APPEND | LOCK_EX
        );
    }

    /** Úplná adresa odkazu z konfigurácie (zakladna_url), napr. https://www.rodina-ml.com. */
    public static function odkaz(string $cesta, string $token): string
    {
        $zaklad = \rtrim((string)Konfiguracia::daj('zakladna_url'), '/');
        return $zaklad . '/HRAME_STOLOVE_HRY/' . $cesta . '?t=' . $token;
    }
}
