-- 105: rozloženie hlavnej stránky ako samostatná podpoložka pod Správou modulov
SET NAMES utf8mb4;
INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, parametre, max_dlzka, popis)
  SELECT id_komponenty, 'jadro.menu.rozlozenie', typ, 'Rozloženie hlavnej stránky', 'Rozloženie hlavnej stránky', NULL, 60, 'Ponuka správy'
    FROM texty WHERE kluc = 'jadro.menu.moduly' AND jazyk = 'sk';