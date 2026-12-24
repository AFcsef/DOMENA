-- 055: matica oprávnení (variant C) – počet zapnutých práv v hlavičke modulu
SET NAMES utf8mb4;
INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, parametre, povinne_parametre, max_dlzka, popis)
  SELECT id_komponenty, 'matica.zapnute', 'text', 'zapnuté {pocet} z {spolu}', 'zapnuté {pocet} z {spolu}', 'pocet,spolu', 'pocet', 60, 'Matica oprávnení: hlavička modulu'
    FROM texty WHERE kluc = 'matica.vyzaduje_2fa';