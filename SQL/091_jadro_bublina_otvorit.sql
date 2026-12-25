-- 091: bublina pri šípke v riadkoch zoznamov (Martin 25. 12.: bublina na každej ikonke)
SET NAMES utf8mb4;
INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, max_dlzka, popis)
  SELECT id_komponenty, 'jadro.tlacidlo.otvorit', typ, 'Otvoriť', 'Otvoriť', max_dlzka, popis FROM texty WHERE kluc = 'jadro.tlacidlo.zrusit' AND jazyk = 'sk' AND verzia = 1;
