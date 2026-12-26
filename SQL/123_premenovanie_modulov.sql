-- 123: „Správa modulov s nastaveniami“ sa volá „Moduly a nastavenia“ (všade rovnako)
UPDATE texty SET text = 'Moduly a nastavenia', predvoleny_text = 'Moduly a nastavenia' WHERE kluc = 'jadro.menu.moduly';
UPDATE texty SET text = 'Späť na moduly a nastavenia', predvoleny_text = 'Späť na moduly a nastavenia' WHERE kluc = 'jadro.spat.moduly';
UPDATE texty SET text = 'Vrátite sa na stránku Moduly a nastavenia.', predvoleny_text = 'Vrátite sa na stránku Moduly a nastavenia.' WHERE kluc = 'jadro.spat.moduly_bublina';
UPDATE prava SET popis = 'Zmeníte nastavenia webu a modulov.' WHERE kod = 'nastavenia.spravovat';
UPDATE prava SET popis = 'Zapnutie alebo vypnutie celého modulu v časti Moduly a nastavenia. Údaje modulu ostanú zachované.' WHERE kod = 'stolove_hry.aktivovat';
UPDATE prava SET popis = 'Presúvanie modulov v časti Moduly a nastavenia: záložky a poradie na hlavnej stránke. Platí pre celý web.' WHERE kod = 'nastavenia.rozlozenie';
