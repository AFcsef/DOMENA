-- 056: matica oprávnení – rozbaliť / zbaliť všetky moduly
SET NAMES utf8mb4;
INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, max_dlzka, popis)
  SELECT texty.id_komponenty, v.kluc, 'tlacidlo', v.text, v.text, 40, 'Matica oprávnení: tlačidlo'
    FROM texty
    JOIN (SELECT 'matica.rozbalit' AS kluc, 'Rozbaliť všetko' AS text UNION ALL SELECT 'matica.zbalit', 'Zbaliť všetko') v
   WHERE texty.kluc = 'matica.vyzaduje_2fa';