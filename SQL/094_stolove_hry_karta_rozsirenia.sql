-- 094: popis šiesteho údaja na karte hry (Martin 25. 12.)
SET NAMES utf8mb4;
INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, max_dlzka, popis)
  SELECT id_komponenty, 'stolove_hry.karta.rozsirenia', typ, 'rozš.', 'rozš.', 20, popis FROM texty WHERE kluc = 'stolove_hry.karta.rok' AND jazyk = 'sk' AND verzia = 1;
