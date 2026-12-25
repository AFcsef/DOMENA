-- 121: značka upraveného bloku v editore
SET NAMES utf8mb4;
INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, max_dlzka, popis) SELECT k.id, 'stolove_hry.upravene', 'text', 'Upravené', 'Upravené', 100, 'editor hry' FROM komponenty k WHERE k.kod = 'stolove_hry' AND NOT EXISTS (SELECT 1 FROM texty t WHERE t.kluc = 'stolove_hry.upravene');
