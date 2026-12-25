-- 114: nadpis bloku Moja zbierka na stránke hry
SET NAMES utf8mb4;

INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, max_dlzka, popis)
  SELECT k.id, 'stolove_hry.moja_zbierka', 'text', 'Moja zbierka', 'Moja zbierka', 200, 'Stolové hry: stránka hry'
    FROM komponenty k WHERE k.kod = 'stolove_hry' AND NOT EXISTS (SELECT 1 FROM texty t WHERE t.kluc = 'stolove_hry.moja_zbierka');
