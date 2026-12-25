-- 099: správa modulov označí modul, ktorý má nastavenia
SET NAMES utf8mb4;
INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, max_dlzka, popis)
  SELECT id_komponenty, 'moduly.ma_nastavenia', typ, 'Obsahuje nastavenia', 'Obsahuje nastavenia', 100, 'Správa modulov' FROM texty WHERE kluc = 'jadro.zaklad.menu_popis' AND jazyk = 'sk' AND verzia = 1;