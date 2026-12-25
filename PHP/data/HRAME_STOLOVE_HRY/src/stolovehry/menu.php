<?php
declare(strict_types=1);

// Odkaz modulu v ponuke; kód je zároveň predpona šablón, štýlu a skriptu.
return ['kod' => 'stolove_hry', 'pravo' => 'stolove_hry.zobrazit', 'cesta' => 'stolove_hry/index.php', 'text' => 'stolove_hry.menu', 'domov' => true, 'verejne' => true,
    // editačné položky modulu: vlastný blok v ľavej lište a v ponuke; stačí jedno z práv, 'aj' musí platiť tiež
    'blok' => ['nadpis' => 'stolove_hry.modul_nadpis', 'polozky' => [
        ['prava' => ['stolove_hry.navrhnut', 'stolove_hry.upravit'], 'cesta' => 'stolove_hry/uprava.php', 'text' => 'stolove_hry.pridat', 'ikona' => 'pridat'],
        ['prava' => ['stolove_hry.navrhnut', 'stolove_hry.upravit'], 'cesta' => 'stolove_hry/ziadosti.php?cast=upravy', 'text' => 'stolove_hry.upravy_hier', 'ikona' => 'upravit_hru'],
        ['prava' => ['stolove_hry.schvalit'], 'cesta' => 'stolove_hry/ziadosti.php?cast=schvalit', 'text' => 'stolove_hry.stav.navrhy', 'ikona' => 'na_schvalenie'],
        ['prava' => ['stolove_hry.navrhnut', 'stolove_hry.upravit'], 'cesta' => 'stolove_hry/ziadosti.php?cast=cakajuce', 'text' => 'stolove_hry.cakajuce', 'ikona' => 'pozvanky'],
        ['prava' => ['stolove_hry.navrhnut', 'stolove_hry.upravit'], 'cesta' => 'stolove_hry/index.php?vyber=koncepty', 'text' => 'stolove_hry.stav.koncepty', 'ikona' => 'rozpracovane'],
        ['prava' => ['stolove_hry.zmazat'], 'cesta' => 'stolove_hry/zmazane.php', 'text' => 'stolove_hry.kos_nadpis', 'ikona' => 'kos'],
    ]],
    // upozornenia pri mene v hornej ponuke; každá procedúra vracia len to, na čo má prihlásený právo
    'upozornenia' => [
        ['citaj' => 'sp_stolove_hry_upozornenia', 'druh' => 'schvalit', 'nadpis' => 'stolove_hry.stav.navrhy', 'ikona' => 'na_schvalenie', 'ikona_riadku' => 'pridat',
            'cesta' => 'stolove_hry/ziadosti.php?cast=schvalit&id=', 'vsetky' => 'stolove_hry/ziadosti.php?cast=schvalit', 'text_vsetky' => 'stolove_hry.upozornenie_vsetky', 'pocet_nazov' => 'stolove_hry.upozornenie_pocet'],
        ['citaj' => 'sp_stolove_hry_vratene', 'druh' => 'vratene', 'nadpis' => 'stolove_hry.upozornenie_vratene', 'ikona' => 'vratit', 'ikona_riadku' => 'vratit',
            'cesta' => 'stolove_hry/hra.php?id=', 'vsetky' => 'stolove_hry/index.php?vyber=koncepty', 'text_vsetky' => 'stolove_hry.upozornenie_vsetky', 'pocet_nazov' => 'stolove_hry.upozornenie_pocet'],
        ['citaj' => 'sp_stolove_hry_schvalene', 'druh' => 'schvalene', 'nadpis' => 'stolove_hry.upozornenie_schvalene', 'ikona' => 'aktivna', 'ikona_riadku' => 'aktivna',
            'cesta' => 'stolove_hry/hra.php?id=', 'vsetky' => 'stolove_hry/index.php', 'text_vsetky' => 'stolove_hry.upozornenie_vsetky', 'pocet_nazov' => 'stolove_hry.upozornenie_pocet'],
    ],
    'sukromie' => ['pravo' => 'stolove_hry.zobrazit', 'citaj' => 'sp_stolove_hry_sukromie', 'uloz' => 'sp_stolove_hry_sukromie_uloz',
        'nadpis' => 'stolove_hry.sukromie_nadpis', 'text' => 'stolove_hry.sukromie_zbierka', 'popis' => 'stolove_hry.sukromie_popis'],
    'profil' => ['kod' => 'stolove_hry_ludia', 'pravo' => 'stolove_hry.filter_vlastnikov', 'cesta' => 'stolove_hry/ludia.php', 'text' => 'stolove_hry.ludia_nadpis', 'ikona' => 'hviezda'],
    'sprava' => ['pravo' => 'stolove_hry.upravit_rozsahy', 'cesta' => 'stolove_hry/nastavenia.php', 'text' => 'stolove_hry.nastavenia', 'sablona' => 'stolove_hry_nastavenia', 'ikona' => 'nastavenia_hier',
        'karta' => ['stolove_hry_rozsahy', 'sp_stolove_hry_rozsahy']]];