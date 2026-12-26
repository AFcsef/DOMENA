-- 128: prázdne záložky rozloženia (bez modulu, návštevníci ich nevidia)
SET NAMES utf8mb4;
CREATE TABLE IF NOT EXISTS prazdne_zalozky (
  id_prazdne_zalozky SMALLINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
  nazov VARCHAR(40) NULL,
  miesto SMALLINT UNSIGNED NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE OR REPLACE PROCEDURE sp_prazdne_zalozky_zoznam(IN p_id_konajuci INT UNSIGNED)
BEGIN
  SELECT nazov, miesto FROM prazdne_zalozky
   WHERE p_id_konajuci IS NOT NULL AND fn_ma_pravo(p_id_konajuci, 'nastavenia.rozlozenie') = 1
   ORDER BY miesto;
END;
CREATE OR REPLACE PROCEDURE sp_prazdne_zalozky_nastav(IN p_id_konajuci INT UNSIGNED, IN p_zoznam TEXT)
BEGIN
  IF p_id_konajuci IS NULL OR fn_ma_pravo(p_id_konajuci, 'nastavenia.rozlozenie') = 0 THEN
    CALL sp_audit_zapis(p_id_konajuci, 'modul.zmena_zobrazenia', 'prazdne_zalozky', NULL, NULL, 0);
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRISTUP_ZAMIETNUTY';
  END IF;
  IF p_zoznam IS NULL OR JSON_VALID(p_zoznam) = 0 OR JSON_LENGTH(p_zoznam) > 20
     OR EXISTS (SELECT 1 FROM JSON_TABLE(p_zoznam, '$[*]' COLUMNS (i INT PATH '$.i', n VARCHAR(200) PATH '$.n')) j
                 WHERE j.i IS NULL OR j.i < 0 OR j.i > 100 OR CHAR_LENGTH(IFNULL(j.n, '')) > 40) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  DELETE FROM prazdne_zalozky;
  INSERT INTO prazdne_zalozky (nazov, miesto)
    SELECT NULLIF(TRIM(IFNULL(j.n, '')), ''), j.i
      FROM JSON_TABLE(p_zoznam, '$[*]' COLUMNS (i INT PATH '$.i', n VARCHAR(200) PATH '$.n')) j;
  CALL sp_audit_zapis(p_id_konajuci, 'modul.zmena_zobrazenia', 'prazdne_zalozky', NULL, NULL, 1);
END;
UPDATE texty SET kluc = 'moduly.zalozku_nemozno_odobrat', text = 'Moduly nemajú kam prejsť. Najprv dajte modul do inej záložky.', predvoleny_text = 'Moduly nemajú kam prejsť. Najprv dajte modul do inej záložky.'
 WHERE kluc = 'moduly.vsetky_maju_zalozku';
INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, max_dlzka, popis)
  SELECT id_komponenty, 'moduly.odobrat_zalozku', typ, 'Odobrať záložku (moduly prejdú do susednej)', 'Odobrať záložku (moduly prejdú do susednej)', max_dlzka, popis
    FROM texty WHERE kluc = 'moduly.nova_zalozka' AND jazyk = 'sk'
    AND NOT EXISTS (SELECT 1 FROM texty t WHERE t.kluc = 'moduly.odobrat_zalozku');
