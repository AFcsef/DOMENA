-- 066: rozšírenie vyžaduje základnú hru, zákaz duplicít, ponuka názvov v editore (Martin 24. 12.)
SET NAMES utf8mb4;

ALTER TABLE stolove_hry
  ADD COLUMN nazov_kluc VARCHAR(150) AS (REPLACE(REPLACE(REPLACE(nazov, ' ', ''), CHAR(9 USING utf8mb3), ''), _utf8mb3 0xC2A0, '')) PERSISTENT,
  ADD UNIQUE KEY uq_stolove_hry_nazov_kluc (nazov_kluc);

DROP PROCEDURE IF EXISTS sp_stolove_hry_over_zaklad;

-- rozšírenie mimo rozpracovaného stavu musí mať základnú hru; hra s rozšíreniami musí ostať základná
CREATE PROCEDURE sp_stolove_hry_over_zaklad(IN p_id_hry INT UNSIGNED)
BEGIN
  DECLARE v_typ TINYINT DEFAULT NULL;
  DECLARE v_stav TINYINT DEFAULT NULL;
  SELECT typ, stav INTO v_typ, v_stav FROM stolove_hry WHERE id = p_id_hry;
  IF v_typ <> 1 AND EXISTS (SELECT 1 FROM stolove_hry_vazby WHERE id_stolove_hry = p_id_hry) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'MA_ROZSIRENIA';
  END IF;
  IF v_typ IN (2, 3) AND v_stav <> 0 AND NOT EXISTS (SELECT 1 FROM stolove_hry_vazby v JOIN stolove_hry z ON z.id = v.id_stolove_hry
       WHERE v.id_stolove_hry_rozsirenie = p_id_hry AND z.typ = 1 AND (v_stav <> 2 OR z.stav = 2)) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'CHYBA_ZAKLAD';
  END IF;
  IF v_typ = 1 AND EXISTS (SELECT 1 FROM stolove_hry_vazby WHERE id_stolove_hry_rozsirenie = p_id_hry) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'JE_ROZSIRENIE';
  END IF;
END;

DROP PROCEDURE IF EXISTS sp_stolove_hry_zaklad_pridaj;

CREATE PROCEDURE sp_stolove_hry_zaklad_pridaj(IN p_id_konajuci INT UNSIGNED, IN p_id_hry INT UNSIGNED, IN p_id_zaklad INT UNSIGNED)
BEGIN
  CALL sp_stolove_hry_over_upravu(p_id_konajuci, p_id_hry, 'stolove_hry.zaklad_pridaj');
  IF p_id_zaklad = p_id_hry OR NOT EXISTS (SELECT 1 FROM stolove_hry z WHERE z.id = p_id_zaklad AND z.typ = 1
       AND fn_stolove_hry_vidi(p_id_konajuci, z.stav, z.id_pouzivatelia_vytvoril) = 1) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'CHYBA_VAZBA';
  END IF;
  INSERT IGNORE INTO stolove_hry_vazby (id_stolove_hry, id_stolove_hry_rozsirenie) VALUES (p_id_zaklad, p_id_hry);
END;

DROP PROCEDURE IF EXISTS sp_stolove_hry_vazba_pridaj;

CREATE PROCEDURE sp_stolove_hry_vazba_pridaj(IN p_id_konajuci INT UNSIGNED, IN p_id_hry INT UNSIGNED, IN p_nazov VARCHAR(400))
BEGIN
  DECLARE v_id INT UNSIGNED DEFAULT NULL;
  CALL sp_stolove_hry_over_upravu(p_id_konajuci, p_id_hry, 'stolove_hry.vazba_pridaj');
  SET v_id = (SELECT id FROM stolove_hry h WHERE h.nazov = TRIM(p_nazov) AND fn_stolove_hry_vidi(p_id_konajuci, h.stav, h.id_pouzivatelia_vytvoril) = 1);
  IF v_id IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'HRA_NEEXISTUJE';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM stolove_hry WHERE id = p_id_hry AND typ = 1) OR NOT EXISTS (SELECT 1 FROM stolove_hry WHERE id = v_id AND typ <> 1) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'CHYBA_VAZBA';
  END IF;
  IF EXISTS (SELECT 1 FROM stolove_hry_vazby WHERE id_stolove_hry = p_id_hry AND id_stolove_hry_rozsirenie = v_id) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'VAZBA_UZ_JE';
  END IF;
  INSERT INTO stolove_hry_vazby (id_stolove_hry, id_stolove_hry_rozsirenie) VALUES (p_id_hry, v_id);
  CALL sp_stolove_hry_zaznam(p_id_konajuci, 'stolove_hry.vazba_pridaj', p_id_hry, NULL);
END;

DROP PROCEDURE IF EXISTS sp_stolove_hry_nazvy;

-- ponuka pre editor: základné hry, rozšírenia alebo už použité názvy komponentov (len z hier, ktoré prihlásený vidí)
CREATE PROCEDURE sp_stolove_hry_nazvy(IN p_id_konajuci INT UNSIGNED, IN p_co VARCHAR(12))
BEGIN
  IF fn_ma_pravo(p_id_konajuci, 'stolove_hry.zobrazit') = 0 THEN
    CALL sp_stolove_hry_zakaz(p_id_konajuci, 'stolove_hry.nazvy', NULL);
  END IF;
  IF p_co = 'komponenty' THEN
    SELECT DISTINCT 0 AS id, k.nazov FROM stolove_hry_komponenty k JOIN stolove_hry h ON h.id = k.id_stolove_hry
     WHERE k.druh = 'polozka' AND fn_stolove_hry_vidi(p_id_konajuci, h.stav, h.id_pouzivatelia_vytvoril) = 1 ORDER BY k.nazov LIMIT 1000;
  ELSE
    SELECT id, nazov FROM stolove_hry h
     WHERE IF(p_co = 'zaklady', h.typ = 1, h.typ <> 1) AND fn_stolove_hry_vidi(p_id_konajuci, h.stav, h.id_pouzivatelia_vytvoril) = 1 ORDER BY nazov LIMIT 1000;
  END IF;
END;

DROP PROCEDURE IF EXISTS sp_stolove_hry_podla_nazvu;

CREATE PROCEDURE sp_stolove_hry_podla_nazvu(IN p_id_konajuci INT UNSIGNED, IN p_nazov VARCHAR(400))
BEGIN
  SELECT id, nazov FROM stolove_hry h
   WHERE h.nazov_kluc = REPLACE(REPLACE(REPLACE(p_nazov, ' ', ''), CHAR(9 USING utf8mb3), ''), _utf8mb3 0xC2A0, '')
     AND fn_stolove_hry_vidi(p_id_konajuci, h.stav, h.id_pouzivatelia_vytvoril) = 1 LIMIT 1;
END;

DROP PROCEDURE IF EXISTS sp_stolove_hry_uloz;

CREATE PROCEDURE sp_stolove_hry_uloz(IN p_id_konajuci INT UNSIGNED, IN p_id_hry INT UNSIGNED, IN p_data LONGTEXT, IN p_verzia INT UNSIGNED, OUT p_id INT UNSIGNED)
BEGIN
  DECLARE v_nazov VARCHAR(400);
  DECLARE v_druhy LONGTEXT;
  -- porušené obmedzenie tabuľky, rozsah čísla alebo dĺžka textu je neplatná hodnota, obsadený názov vlastná hláška
  DECLARE EXIT HANDLER FOR 4025, 1264, 1265, 1292, 1366, 1406, 1452
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  DECLARE EXIT HANDLER FOR 1062
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NAZOV_OBSADENY';

  IF @@in_transaction = 0 OR p_data IS NULL OR NOT JSON_VALID(p_data) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  SET v_nazov = TRIM(JSON_VALUE(p_data, '$.nazov'));
  SET v_druhy = IFNULL(JSON_EXTRACT(p_data, '$.druhy'), '[]');
  IF v_nazov IS NULL OR CHAR_LENGTH(v_nazov) NOT BETWEEN 1 AND 150 OR CHAR_LENGTH(IFNULL(JSON_VALUE(p_data, '$.popis'), '')) > 10000
     OR EXISTS (SELECT 1 FROM JSON_TABLE(v_druhy, '$[*]' COLUMNS (d INT PATH '$')) t WHERE t.d IS NULL OR NOT EXISTS (SELECT 1 FROM stolove_hry_druhy x WHERE x.id = t.d)) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;

  IF p_id_hry IS NULL THEN
    IF p_id_konajuci IS NULL OR (fn_ma_pravo(p_id_konajuci, 'stolove_hry.navrhnut') = 0 AND fn_ma_pravo(p_id_konajuci, 'stolove_hry.upravit') = 0) THEN
      CALL sp_stolove_hry_zakaz(p_id_konajuci, 'stolove_hry.pridaj', NULL);
    END IF;
    INSERT INTO stolove_hry (nazov, id_pouzivatelia_vytvoril) VALUES (v_nazov, p_id_konajuci);
    SET p_id = LAST_INSERT_ID();
  ELSE
    CALL sp_stolove_hry_over_upravu(p_id_konajuci, p_id_hry, 'stolove_hry.uloz');
    IF NOT EXISTS (SELECT 1 FROM stolove_hry WHERE id = p_id_hry AND verzia = p_verzia) THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'KONFLIKT_ZMENY';
    END IF;
    SET p_id = p_id_hry;
  END IF;

  UPDATE stolove_hry SET
      nazov = v_nazov,
      typ = IFNULL(JSON_VALUE(p_data, '$.typ'), 1),
      rok_originalu = JSON_VALUE(p_data, '$.rok_originalu'),
      rok_originalu_do = JSON_VALUE(p_data, '$.rok_originalu_do'),
      czsk_stav = IFNULL(JSON_VALUE(p_data, '$.czsk_stav'), 'neoverene'),
      rok_czsk = JSON_VALUE(p_data, '$.rok_czsk'),
      nahoda = JSON_VALUE(p_data, '$.nahoda'),
      hraci_od = JSON_VALUE(p_data, '$.hraci_od'),
      hraci_do = JSON_VALUE(p_data, '$.hraci_do'),
      minuty_od = JSON_VALUE(p_data, '$.minuty_od'),
      minuty_do = JSON_VALUE(p_data, '$.minuty_do'),
      vek_od = JSON_VALUE(p_data, '$.vek_od'),
      popis = NULLIF(TRIM(IFNULL(JSON_VALUE(p_data, '$.popis'), '')), ''),
      verzia = verzia + IF(p_id_hry IS NULL, 0, 1)
    WHERE id = p_id;

  DELETE FROM stolove_hry_hry_druhy WHERE id_stolove_hry = p_id;
  INSERT IGNORE INTO stolove_hry_hry_druhy (id_stolove_hry, id_stolove_hry_druhy)
    SELECT p_id, t.d FROM JSON_TABLE(v_druhy, '$[*]' COLUMNS (d INT PATH '$')) t;
  IF JSON_VALUE(p_data, '$.zakladna') IS NOT NULL THEN
    CALL sp_stolove_hry_zaklad_pridaj(p_id_konajuci, p_id, JSON_VALUE(p_data, '$.zakladna'));
  END IF;
  CALL sp_stolove_hry_over_zaklad(p_id);
  CALL sp_stolove_hry_mena_uloz(p_id, 'autori', IFNULL(JSON_EXTRACT(p_data, '$.autori'), '[]'));
  CALL sp_stolove_hry_mena_uloz(p_id, 'vydavatelia', IFNULL(JSON_EXTRACT(p_data, '$.vydavatelia'), '[]'));
  CALL sp_stolove_hry_zaznam(p_id_konajuci, IF(p_id_hry IS NULL, 'stolove_hry.pridaj', 'stolove_hry.uloz'), p_id, NULL);
END;

DROP PROCEDURE IF EXISTS sp_stolove_hry_stav;

CREATE PROCEDURE sp_stolove_hry_stav(IN p_id_konajuci INT UNSIGNED, IN p_id_hry INT UNSIGNED, IN p_stav TINYINT, IN p_poznamka VARCHAR(600))
BEGIN
  DECLARE v_stav TINYINT DEFAULT NULL;
  DECLARE v_vytvoril INT UNSIGNED DEFAULT NULL;
  DECLARE v_schvalit TINYINT;
  DECLARE v_oznamit TINYINT DEFAULT 0;
  SELECT stav, id_pouzivatelia_vytvoril INTO v_stav, v_vytvoril FROM stolove_hry WHERE id = p_id_hry FOR UPDATE;
  IF v_stav IS NULL OR p_stav IS NULL OR p_stav NOT IN (0, 1, 2, 3) OR p_stav = v_stav OR CHAR_LENGTH(IFNULL(p_poznamka, '')) > 500 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  SET v_schvalit = fn_ma_pravo(p_id_konajuci, 'stolove_hry.schvalit');
  IF p_id_konajuci IS NULL OR fn_stolove_hry_vidi(p_id_konajuci, v_stav, v_vytvoril) = 0
     OR NOT ((v_stav IN (0, 1, 3) AND p_stav IN (0, 1, 3) AND IFNULL(v_vytvoril = p_id_konajuci, 0)
              AND fn_stolove_hry_smie_upravit(p_id_konajuci, v_stav, v_vytvoril) = 1)
             OR (v_schvalit = 1 AND p_stav IN (0, 2))) THEN
    CALL sp_stolove_hry_zakaz(p_id_konajuci, 'stolove_hry.stav', p_id_hry);
  END IF;
  SET v_oznamit = IF(p_stav IN (0, 2) AND v_vytvoril IS NOT NULL AND v_vytvoril <> p_id_konajuci, IF(p_stav = 2, 1, 2), 0);
  UPDATE stolove_hry SET stav = p_stav, verzia = verzia + 1, oznamenie = v_oznamit,
      schvalenie_poznamka = IF(p_stav = 0, NULLIF(TRIM(p_poznamka), ''), NULL)
    WHERE id = p_id_hry;
  CALL sp_stolove_hry_over_zaklad(p_id_hry);
  CALL sp_stolove_hry_zaznam(p_id_konajuci, 'stolove_hry.stav', p_id_hry, CONCAT('stav ', p_stav));
  SELECT u.email, IFNULL(NULLIF(u.zobrazene_meno, ''), u.prihlasovacie_meno) AS meno, h.nazov, h.schvalenie_poznamka AS poznamka, v_oznamit AS oznamenie
    FROM stolove_hry h JOIN pouzivatelia u ON u.id = h.id_pouzivatelia_vytvoril AND u.aktivny = 1 AND u.email_overeny_o IS NOT NULL
   WHERE h.id = p_id_hry AND v_oznamit > 0;
END;

DROP PROCEDURE IF EXISTS sp_stolove_hry_cast_zmaz;

CREATE PROCEDURE sp_stolove_hry_cast_zmaz(IN p_id_konajuci INT UNSIGNED, IN p_id_hry INT UNSIGNED, IN p_cast VARCHAR(12), IN p_id INT UNSIGNED, IN p_aj_podriadene TINYINT)
BEGIN
  DECLARE v_roz INT UNSIGNED DEFAULT NULL;
  CALL sp_stolove_hry_over_upravu(p_id_konajuci, p_id_hry, 'stolove_hry.cast_zmaz');
  IF p_cast = 'komponenty' THEN
    IF IFNULL(p_aj_podriadene, 0) = 0 THEN
      UPDATE stolove_hry_komponenty SET id_stolove_hry_komponenty = NULL WHERE id_stolove_hry_komponenty = p_id AND id_stolove_hry = p_id_hry;
    END IF;
    DELETE FROM stolove_hry_komponenty WHERE id = p_id AND id_stolove_hry = p_id_hry;
  ELSEIF p_cast = 'sekcie' THEN
    DELETE FROM stolove_hry_sekcie WHERE id = p_id AND id_stolove_hry = p_id_hry;
  ELSEIF p_cast = 'polozky' THEN
    DELETE FROM stolove_hry_sekcie_polozky WHERE id = p_id AND id_stolove_hry_sekcie IN (SELECT id FROM stolove_hry_sekcie WHERE id_stolove_hry = p_id_hry);
  ELSEIF p_cast = 'prilohy' THEN
    DELETE FROM stolove_hry_prilohy WHERE id = p_id AND id_stolove_hry = p_id_hry;
  ELSEIF p_cast = 'vazby' THEN
    SET v_roz = (SELECT id_stolove_hry_rozsirenie FROM stolove_hry_vazby WHERE id = p_id AND (id_stolove_hry = p_id_hry OR id_stolove_hry_rozsirenie = p_id_hry));
    DELETE FROM stolove_hry_vazby WHERE id = p_id AND (id_stolove_hry = p_id_hry OR id_stolove_hry_rozsirenie = p_id_hry);
    CALL sp_stolove_hry_over_zaklad(v_roz);
  ELSE
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  CALL sp_stolove_hry_zaznam(p_id_konajuci, 'stolove_hry.cast_zmaz', p_id_hry, p_cast);
END;

INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, max_dlzka, popis)
  SELECT k.id, v.kluc, v.typ, v.text, v.text, 600, 'Stolové hry: rozšírenia a duplicity'
    FROM komponenty k
    JOIN (
      SELECT 'stolove_hry.pole.zakladna' AS kluc, 'text' AS typ, 'Základná hra' AS text
      UNION ALL SELECT 'stolove_hry.vyber_zakladnu' AS kluc, 'text' AS typ, 'nevybrané' AS text
      UNION ALL SELECT 'stolove_hry.zakladna_popis' AS kluc, 'text' AS typ, 'Rozšírenie sa dá odoslať alebo zverejniť len so základnou hrou. Vyberá sa z už zapísaných hier.' AS text
      UNION ALL SELECT 'stolove_hry.chyba_zaklad' AS kluc, 'chyba' AS typ, 'Rozšírenie musí mať základnú hru. Pri zverejnení pre všetkých musí byť zverejnená aj základná hra.' AS text
      UNION ALL SELECT 'stolove_hry.chyba_ma_rozsirenia' AS kluc, 'chyba' AS typ, 'Hra má priradené rozšírenia, preto musí ostať základnou hrou.' AS text
      UNION ALL SELECT 'stolove_hry.chyba_je_rozsirenie' AS kluc, 'chyba' AS typ, 'Hra je priradená k základnej hre. Ak má byť základná, najprv väzbu zmažte.' AS text
      UNION ALL SELECT 'stolove_hry.chyba_vazba' AS kluc, 'chyba' AS typ, 'Rozšírenie sa dá priradiť len k základnej hre a vyberá sa z už zapísaných hier.' AS text
      UNION ALL SELECT 'stolove_hry.chyba_vazba_uz' AS kluc, 'chyba' AS typ, 'Táto väzba už existuje.' AS text
      UNION ALL SELECT 'stolove_hry.otvorit_existujucu' AS kluc, 'text' AS typ, 'Otvoriť existujúcu hru' AS text
      UNION ALL SELECT 'stolove_hry.komponent_popis' AS kluc, 'text' AS typ, 'Pri písaní názvu sa ponúknu už zapísané komponenty. Môžete vybrať existujúci alebo napísať nový.' AS text
      UNION ALL SELECT 'stolove_hry.zaklad_v_udajoch' AS kluc, 'text' AS typ, 'Základnú hru vyberiete hore v Základných údajoch.' AS text
    ) v
   WHERE k.kod = 'stolove_hry';
