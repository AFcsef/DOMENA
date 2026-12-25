<?php
declare(strict_types=1);

// Odkaz modulu v ponuke; kód je zároveň predpona šablón, štýlu a skriptu.
return ['kod' => 'stolove_hry', 'pravo' => 'stolove_hry.zobrazit', 'cesta' => 'stolove_hry/index.php', 'text' => 'stolove_hry.menu', 'domov' => true, 'verejne' => true,
    'sprava' => ['pravo' => 'stolove_hry.upravit_rozsahy', 'cesta' => 'stolove_hry/nastavenia.php', 'text' => 'stolove_hry.nastavenia', 'sablona' => 'stolove_hry_nastavenia', 'ikona' => 'nastavenia_hier',
        'karta' => ['stolove_hry_rozsahy', 'sp_stolove_hry_rozsahy']]];