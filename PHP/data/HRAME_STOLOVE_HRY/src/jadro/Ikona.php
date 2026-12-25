<?php
declare(strict_types=1);

namespace Hsh\Jadro;

/**
 * Spoločná sada jednotných ikoniek (schválený návrh): mriežka 24, obrys 2, farba podľa textu.
 * Jeden význam = jedna ikonka. Názvy sú pevné, neznámy názov nevykreslí nič.
 */
final class Ikona
{
    private const TVARY = [
        'aktivna' => '<circle cx="12" cy="12" r="9"/><path d="m8.500 12.500 2.500 2.500 4.500-5"/>',
        'animacie' => '<path d="M12 3l1.800 5.200L19 10l-5.200 1.800L12 17l-1.800-5.200L5 10l5.200-1.800z"/><path d="M19 17v4M17 19h4"/>',
        'bublina' => '<path d="M4 5.500A2.500 2.500 0 0 1 6.500 3h11A2.500 2.500 0 0 1 20 5.500v8a2.500 2.500 0 0 1-2.500 2.500H11l-4.500 4v-4A2.500 2.500 0 0 1 4 13.500z"/><path d="M8 8h8M8 11.500h5"/>',
        'chyba' => '<path d="M12 3 2.500 20h19z"/><path d="M12 10v5M12 18v.01"/>',
        'dalsia' => '<path d="m9 6 6 6-6 6"/>',
        'predosla' => '<path d="m15 6-6 6 6 6"/>',
        'domov' => '<path d="M3 11 12 4l9 7"/><path d="M5 10v10h14V10"/><path d="M10 20v-6h4v6"/>',
        'dvojfaktor' => '<path d="M12 3 4.500 6v5.500c0 4.500 3 8 7.500 9.500 4.500-1.500 7.500-5 7.500-9.500V6z"/><rect x="9" y="11" width="6" height="5" rx="1.200"/><path d="M10.500 11V9.500a1.500 1.500 0 0 1 3 0V11"/>',
        'email' => '<rect x="3" y="5" width="18" height="14" rx="3"/><path d="m4 7.500 8 6 8-6"/>',
        'hustota' => '<path d="M4 6h16M4 10h16M4 14h16M4 18h16"/>',
        'info' => '<circle cx="12" cy="12" r="9"/><path d="M12 11v5M12 8v.01"/>',
        'logo_webu' => '<rect x="3" y="3" width="18" height="18" rx="4.5" fill="currentColor"/><circle cx="8.5" cy="8.5" r="1.5" fill="#fff" stroke="none"/><circle cx="15.5" cy="15.5" r="1.5" fill="#fff" stroke="none"/><circle cx="12" cy="12" r="1.5" fill="#fff" stroke="none"/>',
        'mam' => '<path d="M3 7.5 12 3l9 4.5v4M3 7.5v9L12 21l3-1.5"/><path d="M3 7.5 12 12l9-4.5M12 12v9"/><path d="m16 18.5 2.2 2.2 4-4.4"/>',
        'nastavenia' => '<path d="M12 3l7.8 4.5v9L12 21l-7.8-4.5v-9z"/><circle cx="12" cy="12" r="3"/>',
        'nevyzaduje' => '<circle cx="12" cy="12" r="9"/><path d="M8 12h8"/>',
        'obsah_balenia' => '<path d="M3 7.500 12 3l9 4.500v9L12 21l-9-4.500z"/><path d="M3 7.500 12 12l9-4.500M12 12v9"/>',
        'odhlasit' => '<path d="M9 4H6a2 2 0 0 0-2 2v12a2 2 0 0 0 2 2h3"/><path d="M16 8l4 4-4 4M20 12H9"/>',
        'overenie_aplikacia' => '<rect x="7" y="2" width="10" height="20" rx="3"/><path d="M11 18h2"/>',
        'pismo' => '<path d="M4 7V5h16v2M12 5v14M9 19h6"/>',
        'popis_hry' => '<path d="M14 3H7a2 2 0 0 0-2 2v14a2 2 0 0 0 2 2h10a2 2 0 0 0 2-2V8z"/><path d="M14 3v5h5M9 13h6M9 17h6"/>',
        'pouzivatelia' => '<circle cx="9" cy="8" r="3.5"/><path d="M2.5 20c0-3.6 2.9-6 6.5-6s6.5 2.4 6.5 6"/><path d="M17 8h4M17 12h4M18 16h3"/>',
        'predvolene' => '<path d="M3 12a9 9 0 1 0 3-6.700"/><path d="M3 4v5h5"/>',
        'upravit_hru' => '<path d="M4 20h4L19 9l-4-4L4 16v4zM13.5 6.5l4 4"/>',
        'nahlad' => '<path d="M2 12s4-7 10-7 10 7 10 7-4 7-10 7-10-7-10-7z"/><circle cx="12" cy="12" r="3"/>',
        'zavriet' => '<path d="M6 6l12 12M18 6L6 18"/>',
        'vratit' => '<path d="M9 14 4 9l5-5M4 9h10a6 6 0 0 1 0 12h-3"/>',
        'pridat' => '<path d="M12 5v14M5 12h14"/>',
        'prihlasenie_cas' => '<circle cx="12" cy="12" r="9"/><path d="M12 7v5l3 2"/>',
        'prihlasit' => '<path d="M15 4h3a2 2 0 0 1 2 2v12a2 2 0 0 1-2 2h-3"/><path d="M10 8l4 4-4 4M14 12H4"/>',
        'hviezda' => '<path d="M12 3.5l2.6 5.3 5.9.9-4.3 4.1 1 5.9-5.2-2.8-5.2 2.8 1-5.9-4.3-4.1 5.9-.9z"/>',
        'profil' => '<circle cx="12" cy="8" r="4"/><path d="M4 21c0-4 3.600-7 8-7s8 3 8 7"/>',
        'registrovat' => '<circle cx="9" cy="8" r="3.500"/><path d="M2.500 20c0-3.600 2.900-6 6.500-6s6.500 2.400 6.500 6M19 8v6M16 11h6"/>',
        'rezim' => '<path d="M20 14.500A8 8 0 0 1 9.500 4 8 8 0 1 0 20 14.500z"/>',
        'rozpracovane' => '<path d="M14 3H7a2 2 0 0 0-2 2v14a2 2 0 0 0 2 2h10a2 2 0 0 0 2-2V8z"/><path d="M14 3v5h5M9 14h6M9 17.500h4"/>',
        'na_schvalenie' => '<path d="M6 2h12M6 22h12M7 2v4l5 6-5 6v4M17 2v4l-5 6 5 6v4"/>',
        'spolocne' => '<circle cx="12" cy="12" r="9"/><path d="M3 12h18M12 3c3 3 3 15 0 18M12 3c-3 3-3 15 0 18"/>',
        'systemova' => '<path d="M12 17v5M9 4h6l-1 6 3 4H7l3-4z"/>',
        'ulozit' => '<path d="M5 3h11l3 3v14a1 1 0 0 1-1 1H5a1 1 0 0 1-1-1V4a1 1 0 0 1 1-1z"/><path d="M8 3v5h7V3M8 21v-7h8v7"/>',
        'velkost_pisma' => '<path d="M3 19 9 5l6 14M5 14h8M17 19l2.500-6 2.500 6M18 17h3"/>',
        'vsetko' => '<path d="m12 3 9 5-9 5-9-5z"/><path d="m3 13 9 5 9-5"/>',
        'vzhlad_webu' => '<rect x="3" y="4" width="18" height="16" rx="3"/><path d="M3 9h18M9 9v11"/>',
        'zaoblenie' => '<path d="M4 20V10a6 6 0 0 1 6-6h10"/>',
        'zobrazene_meno' => '<rect x="3" y="4" width="18" height="16" rx="3"/><circle cx="9" cy="11" r="2.500"/><path d="M5.500 17c.5-1.800 1.900-2.800 3.500-2.800s3 1 3.500 2.800M15 9.500h3.500M15 13h3.500"/>',
        'hra' => '<path d="M3 7.500 12 3l9 4.500v9L12 21l-9-4.500z"/><path d="M3 7.500 12 12l9-4.500M12 12v9"/>',
        'rozsirenie' => '<path d="M10 4a2 2 0 1 1 4 0v2h4a1 1 0 0 1 1 1v4h-2a2 2 0 1 0 0 4h2v4a1 1 0 0 1-1 1h-4v-2a2 2 0 1 0-4 0v2H6a1 1 0 0 1-1-1v-4h2a2 2 0 1 0 0-4H5V7a1 1 0 0 1 1-1h4z"/>',
        'zrusit' => '<path d="M6 6l12 12M18 6 6 18"/>',
        'moj_vzhlad' => '<path d="M12 3a9 9 0 1 0 0 18c1.300 0 2-.9 2-1.800 0-1.600-1.200-1.700-1.200-2.900 0-1 .8-1.600 1.800-1.600H17a4 4 0 0 0 4-4C21 6.500 17 3 12 3z"/><circle cx="7.500" cy="11.500" r="1" fill="currentColor"/><circle cx="10" cy="7.500" r="1" fill="currentColor"/><circle cx="14.500" cy="7.500" r="1" fill="currentColor"/>',
        'obrazok' => '<rect x="3" y="4" width="18" height="16" rx="3"/><circle cx="9" cy="10" r="1.800"/><path d="m21 16-5-5-9 9"/>',
        'udaje' => '<rect x="3" y="4" width="18" height="16" rx="3"/><circle cx="9" cy="11" r="2.5"/><path d="M5.5 17c.5-1.8 1.9-2.8 3.5-2.8s3 1 3.5 2.8M15 9.5h3.5M15 13h3.5"/>',
        'zabezpecenie' => '<rect x="4" y="10" width="16" height="11" rx="3"/><path d="M8 10V7a4 4 0 0 1 8 0v3"/><circle cx="12" cy="15.5" r="1.2" fill="currentColor" stroke="none"/>',
        'opravnenia' => '<path d="M12 3 4.5 6v5.5c0 4.5 3 8 7.5 9.5 4.5-1.5 7.5-5 7.5-9.5V6z"/><path d="m8.8 12 2.4 2.4 4-4.8"/>',
        'pozvanky' => '<rect x="3" y="5" width="18" height="14" rx="3"/><path d="m4 7.5 8 6 8-6"/>',
        'roly' => '<rect x="3" y="4" width="18" height="16" rx="3"/><path d="M3 9h18"/><path d="M8 14.5h2.5M8 17h5"/><circle cx="17" cy="15.5" r="1.8"/>',
        'moduly' => '<rect x="3" y="3" width="8" height="8" rx="2"/><rect x="13" y="3" width="8" height="8" rx="2"/><rect x="3" y="13" width="8" height="8" rx="2"/><path d="M17 13v8M13 17h8"/>',
        'texty' => '<path d="M4 5.5A2.5 2.5 0 0 1 6.5 3h11A2.5 2.5 0 0 1 20 5.5v8a2.5 2.5 0 0 1-2.5 2.5H11l-4.5 4v-4A2.5 2.5 0 0 1 4 13.5z"/><path d="M8 8h8M8 11.5h5"/>',
        'nastavenia_hier' => '<rect x="3" y="3" width="13" height="13" rx="3.5"/><circle cx="7.5" cy="7.5" r="1" fill="currentColor" stroke="none"/><circle cx="11.5" cy="11.5" r="1" fill="currentColor" stroke="none"/><circle cx="18.5" cy="17.5" r="3"/><path d="M18.5 12.5v1M18.5 21.5v1M13.5 17.5h1M22.5 17.5h1"/>',
        'zbalit' => '<path d="m11 7-5 5 5 5M18 7l-5 5 5 5"/>',
        'rozbalit' => '<path d="m13 7 5 5-5 5M6 7l5 5-5 5"/>',
        'rozlozenie' => '<rect x="3" y="3" width="7" height="18" rx="2"/><rect x="14" y="3" width="7" height="8" rx="2"/><rect x="14" y="15" width="7" height="6" rx="2"/>',
        'vzhlad' => '<rect x="3" y="4" width="18" height="16" rx="3"/><path d="M3 9h18M9 9v11"/>',
        'vzhlad_moj' => '<path d="M12 3a9 9 0 1 0 0 18c1.300 0 2-.9 2-1.800 0-1.600-1.200-1.700-1.200-2.900 0-1 .8-1.600 1.800-1.600H17a4 4 0 0 0 4-4C21 6.500 17 3 12 3z"/><circle cx="7.500" cy="11.500" r="1" fill="currentColor"/><circle cx="10" cy="7.500" r="1" fill="currentColor"/><circle cx="14.500" cy="7.500" r="1" fill="currentColor"/>',
        'kos' => '<path d="M5 7h14M10 7V5h4v2M7 7l1 13h8l1-13M10 11v5M14 11v5"/>',
        'externy' => '<path d="M14 4h6v6M20 4l-9 9M18 14v4a2 2 0 0 1-2 2H6a2 2 0 0 1-2-2V8a2 2 0 0 1 2-2h4"/>',
    ];

    public static function svg(string $nazov, string $trieda = 'ikona iko'): string
    {
        $tvar = self::TVARY[$nazov] ?? null;
        if ($tvar === null) {
            return '';
        }
        return '<svg class="' . Sablona::e($trieda) . '" viewBox="0 0 24 24" aria-hidden="true" focusable="false">' . $tvar . '</svg>';
    }
}
