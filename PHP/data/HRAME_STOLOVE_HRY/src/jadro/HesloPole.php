<?php
declare(strict_types=1);

namespace Hsh\Jadro;

/** Spoločné pole hesla: oko (zobraziť) priamo v poli, pri novom hesle aj generátor. Bez JavaScriptu ostane obyčajné pole. */
final class HesloPole
{
    private const OKO = 'M2 12s3.5-6.5 10-6.5S22 12 22 12s-3.5 6.5-10 6.5S2 12 2 12zM12 9.2a2.8 2.8 0 1 0 0 5.6 2.8 2.8 0 0 0 0-5.6z';
    private const GENERATOR = 'M6 3h12a3 3 0 0 1 3 3v12a3 3 0 0 1-3 3H6a3 3 0 0 1-3-3V6a3 3 0 0 1 3-3zM8 8h.01M16 8h.01M12 12h.01M8 16h.01M16 16h.01';

    private static function tlacidlo(string $data, string $popis, string $cesta, string $navyse = ''): string
    {
        return '<button type="button" class="v-poli" ' . $data . ' data-len-js hidden title="' . $popis . '" aria-label="' . $popis . '">'
            . '<svg class="ikona" viewBox="0 0 24 24" aria-hidden="true" focusable="false"><path d="' . $cesta . '"/>' . $navyse . '</svg></button>';
    }

    /** $atributy sú pevné atribúty poľa zo šablóny (nikdy nie údaje od používateľa). */
    public static function vykresli(string $atributy, bool $generator = false): string
    {
        return '<span class="heslo-obal"><input type="password" ' . $atributy . '>'
            . self::tlacidlo('data-ukaz data-zobrazit="' . Texty::t('heslo.zobrazit') . '" data-skryt="' . Texty::t('heslo.skryt') . '" data-vysvetlenie="' . Texty::t('heslo.bublina_zobrazit') . '" data-zobrazit-v="' . Texty::t('heslo.bublina_zobrazit') . '" data-skryt-v="' . Texty::t('heslo.bublina_skryt') . '"', Texty::t('heslo.zobrazit'), self::OKO, '<path class="preskrtnutie" d="M4 4l16 16"/>')
            . ($generator ? self::tlacidlo('data-generuj data-vysvetlenie="' . Texty::t('heslo.bublina_generovat') . '"', Texty::t('heslo.vygenerovat'), self::GENERATOR) : '')
            . '</span>';
    }
}