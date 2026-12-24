<?php
declare(strict_types=1);

namespace Hsh\Jadro;

/**
 * Spoločný prvok "úprava priamo v riadku": okrúhla ceruzka otvorí formulár na mieste, ✓ uloží, ✕ zruší.
 * Bez práva je ceruzka sivá a neaktívna (právo vždy stráži aj server a databáza).
 * Funguje bez JavaScriptu (<details>); ponuka.js pridáva len pohodlie (Esc, zrušenie bez načítania).
 */
final class Riadok
{
    private const CERUZKA = 'M4 20h16M14.5 4.5l4 4L9 18l-5 1 1-5z';
    private const FAJKA = 'M5 12.5l4.5 4.5L19 7.5';
    private const KRIZ = 'M6 6l12 12M18 6L6 18';

    private static function ikona(string $cesta): string
    {
        return '<svg class="ikona" viewBox="0 0 24 24" aria-hidden="true" focusable="false"><path d="' . $cesta . '"/></svg>';
    }

    /**
     * Ceruzka k položke. $co je už escapovaný názov položky.
     * Ak $moze, otvorí <details> a za obsahom treba volať koniec(); inak vráti len sivú ceruzku.
     */
    public static function ceruzka(string $co, bool $moze = true, bool $otvorene = false): string
    {
        $popis = Texty::t('jadro.akcia.upravit') . ': ' . $co;
        if (!$moze) {
            return '<span class="ceruzka neaktivna" role="button" aria-disabled="true" aria-label="' . $popis . '" title="'
                . Texty::t('jadro.chyba.bez_opravnenia_sprava') . '">' . self::ikona(self::CERUZKA) . '</span>';
        }
        return '<details class="uprava"' . ($otvorene ? ' open' : '') . '><summary class="ceruzka" aria-label="' . $popis . '" title="'
            . Texty::t('jadro.akcia.upravit') . '" data-vysvetlenie="' . $co . '">' . self::ikona(self::CERUZKA) . '</summary><div class="uprava-obsah">';
    }

    /** Tlačidlá ✓ a ✕, patria na koniec formulára. $spat je adresa stránky (zrušenie bez JavaScriptu). */
    public static function tlacidla(string $spat): string
    {
        $ulozit = Texty::t('jadro.tlacidlo.ulozit');
        $zrusit = Texty::t('jadro.tlacidlo.zrusit');
        // okrúhle tlačidlá: ✕ vľavo, zelená ✓ na mieste ceruzky
        return '<p class="uprava-tlacidla"><a class="zrus" href="' . Sablona::e($spat) . '" title="' . $zrusit . '" data-vysvetlenie="' . Texty::t('jadro.bublina.zrusit') . '">' . self::ikona(self::KRIZ)
            . '<span class="popis">' . $zrusit . '</span></a> <button type="submit" class="potvrd" title="' . $ulozit . '" data-vysvetlenie="' . Texty::t('jadro.bublina.ulozit') . '">' . self::ikona(self::FAJKA)
            . '<span class="popis">' . $ulozit . '</span></button></p>';
    }

    private const KOS = 'M5 7h14M10 7V5h4v2M7 7l1 13h8l1-13M10 11v5M14 11v5';
    private const HORE = 'M12 19V6M6 11l6-6 6 6';
    private const DOLE = 'M12 5v13M6 13l6 6 6-6';

    /** Okrúhle tlačidlo s ikonkou a bublinou: 'zmazat', 'hore', 'dole'. $popis je už escapovaný text. */
    public static function tlacidloIkona(string $druh, string $popis): string
    {
        $cesta = ['zmazat' => self::KOS, 'hore' => self::HORE, 'dole' => self::DOLE][$druh];
        return '<button type="submit" class="ikonove ' . $druh . '" title="' . $popis . '" aria-label="' . $popis . '">' . self::ikona($cesta) . '</button>';
    }

    /** Ceruzka, ktorá vedie na stránku úprav. */
    public static function odkazUpravit(string $adresa): string
    {
        $popis = Texty::t('jadro.akcia.upravit');
        return '<a class="ceruzka" href="' . Sablona::e($adresa) . '" title="' . $popis . '" aria-label="' . $popis . '">' . self::ikona(self::CERUZKA) . '</a>';
    }

    public static function koniec(): string
    {
        return '</div></details>';
    }
}
