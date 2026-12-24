-- 075: hodnota do nesmie byť menšia ako od (Martin 24. 12.: chyba kontrola)
SET NAMES utf8mb4;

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

  -- hodnota "do" musí mať vyplnené "od" a nesmie byť menšia
  IF EXISTS (SELECT 1 FROM (
        SELECT JSON_VALUE(p_data, '$.hraci_od') AS od, JSON_VALUE(p_data, '$.hraci_do') AS po
        UNION ALL SELECT JSON_VALUE(p_data, '$.minuty_od'), JSON_VALUE(p_data, '$.minuty_do')
        UNION ALL SELECT JSON_VALUE(p_data, '$.rok_originalu'), JSON_VALUE(p_data, '$.rok_originalu_do')
      ) r WHERE r.po IS NOT NULL AND (r.od IS NULL OR CAST(r.po AS SIGNED) < CAST(r.od AS SIGNED))) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'CHYBA_ROZSAH';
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

INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, max_dlzka, popis)
  SELECT k.id, 'stolove_hry.chyba_rozsah', 'text', 'Hodnota „do“ musí byť rovnaká alebo väčšia ako „od“.', 'Hodnota „do“ musí byť rovnaká alebo väčšia ako „od“.', 200, 'Stolové hry: editor'
    FROM komponenty k WHERE k.kod = 'stolove_hry';
