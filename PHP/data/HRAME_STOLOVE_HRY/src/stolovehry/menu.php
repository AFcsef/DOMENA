<?php
declare(strict_types=1);

// Odkaz modulu v ponuke; kód je zároveň predpona šablón, štýlu a skriptu.
return ['kod' => 'stolove_hry', 'pravo' => 'stolove_hry.zobrazit', 'cesta' => 'stolove_hry/index.php', 'text' => 'stolove_hry.menu', 'domov' => true, 'verejne' => true,
    'sukromie' => ['pravo' => 'stolove_hry.zobrazit', 'citaj' => 'sp_stolove_hry_sukromie', 'uloz' => 'sp_stolove_hry_sukromie_uloz',
        'nadpis' => 'stolove_hry.sukromie_nadpis', 'text' => 'stolove_hry.sukromie_zbierka', 'popis' => 'stolove_hry.sukromie_popis'],
    'profil' => ['kod' => 'stolove_hry_ludia', 'pravo' => 'stolove_hry.filter_vlastnikov', 'cesta' => 'stolove_hry/ludia.php', 'text' => 'stolove_hry.ludia_nadpis', 'ikona' => 'hviezda'],
    'sprava' => ['pravo' => 'stolove_hry.upravit_rozsahy', 'cesta' => 'stolove_hry/nastavenia.php', 'text' => 'stolove_hry.nastavenia', 'sablona' => 'stolove_hry_nastavenia', 'ikona' => 'nastavenia_hier',
        'karta' => ['stolove_hry_rozsahy', 'sp_stolove_hry_rozsahy']]];