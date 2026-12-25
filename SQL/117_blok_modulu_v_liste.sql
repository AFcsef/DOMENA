-- 117: nadpis bloku modulu Hry v ľavej lište a v ponuke
SET NAMES utf8mb4;

INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, max_dlzka, popis)
  SELECT k.id, 'stolove_hry.modul_nadpis', 'text', 'Modul Hry', 'Modul Hry', 60, 'Stolové hry: nadpis bloku v ponuke'
    FROM komponenty k
   WHERE k.kod = 'stolove_hry' AND NOT EXISTS (SELECT 1 FROM texty t WHERE t.kluc = 'stolove_hry.modul_nadpis');