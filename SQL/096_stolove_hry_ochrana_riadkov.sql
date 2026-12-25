-- 096: editor neprepíše riadok, ktorý medzitým zmenil alebo zmazal niekto iný (Martin 25. 12.)
SET NAMES utf8mb4;
CREATE OR REPLACE FUNCTION fn_stolove_hry_otlacok(p_id_hry INT UNSIGNED, p_cast VARCHAR(12), p_id INT UNSIGNED) RETURNS CHAR(64) READS SQL DATA
BEGIN
  -- otlačok upraviteľných stĺpcov (bez poradia); súbežné úpravy jednej hry radí zámok v sp_stolove_hry_over_upravu
  DECLARE v_data LONGTEXT DEFAULT NULL;
  DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_data = NULL;
  IF p_cast = 'komponenty' THEN
    SELECT JSON_ARRAY(druh, nazov, pocet, viac_nez) INTO v_data FROM stolove_hry_komponenty WHERE id = p_id AND id_stolove_hry = p_id_hry;
  ELSEIF p_cast = 'sekcie' THEN
    SELECT JSON_ARRAY(nadpis, uvod, stlpce, obrazok_vedla) INTO v_data FROM stolove_hry_sekcie WHERE id = p_id AND id_stolove_hry = p_id_hry;
  ELSEIF p_cast = 'polozky' THEN
    SELECT JSON_ARRAY(i.nazov, i.text, i.id_stolove_hry_prilohy) INTO v_data FROM stolove_hry_sekcie_polozky i
      JOIN stolove_hry_sekcie s ON s.id = i.id_stolove_hry_sekcie WHERE i.id = p_id AND s.id_stolove_hry = p_id_hry;
  ELSEIF p_cast = 'prilohy' THEN
    SELECT JSON_ARRAY(druh, nazov, skupina, cesta, jazyk, hlavny) INTO v_data FROM stolove_hry_prilohy WHERE id = p_id AND id_stolove_hry = p_id_hry;
  END IF;
  RETURN SHA2(v_data, 256);
END;

CREATE OR REPLACE PROCEDURE sp_stolove_hry_otlacky(IN p_id_konajuci INT UNSIGNED, IN p_id_hry INT UNSIGNED)
BEGIN
  CALL sp_stolove_hry_over_upravu(p_id_konajuci, p_id_hry, 'stolove_hry.uloz');
  SELECT 'komponenty' AS cast, id, fn_stolove_hry_otlacok(p_id_hry, 'komponenty', id) AS otlacok FROM stolove_hry_komponenty WHERE id_stolove_hry = p_id_hry
  UNION ALL SELECT 'sekcie', id, fn_stolove_hry_otlacok(p_id_hry, 'sekcie', id) FROM stolove_hry_sekcie WHERE id_stolove_hry = p_id_hry
  UNION ALL SELECT 'polozky', i.id, fn_stolove_hry_otlacok(p_id_hry, 'polozky', i.id) FROM stolove_hry_sekcie_polozky i
    JOIN stolove_hry_sekcie s ON s.id = i.id_stolove_hry_sekcie WHERE s.id_stolove_hry = p_id_hry
  UNION ALL SELECT 'prilohy', id, fn_stolove_hry_otlacok(p_id_hry, 'prilohy', id) FROM stolove_hry_prilohy WHERE id_stolove_hry = p_id_hry;
END;

CREATE OR REPLACE PROCEDURE sp_stolove_hry_riadok_over(IN p_id_konajuci INT UNSIGNED, IN p_id_hry INT UNSIGNED, IN p_cast VARCHAR(12), IN p_id INT UNSIGNED, IN p_otlacok CHAR(64))
BEGIN
  CALL sp_stolove_hry_over_upravu(p_id_konajuci, p_id_hry, 'stolove_hry.uloz');
  IF NOT (fn_stolove_hry_otlacok(p_id_hry, p_cast, p_id) <=> p_otlacok) OR p_otlacok IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'KONFLIKT_ZMENY';
  END IF;
END;