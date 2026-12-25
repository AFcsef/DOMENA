-- 116: mazanie hier, rozšírení a komponentov príznakom; obnova a trvalé zmazanie v Zmazaných
SET NAMES utf8mb4;

ALTER TABLE stolove_hry
  ADD COLUMN IF NOT EXISTS zmazane DATETIME NULL,
  ADD COLUMN IF NOT EXISTS id_pouzivatelia_zmazal INT UNSIGNED NULL,
  ADD COLUMN IF NOT EXISTS stav_pred TINYINT UNSIGNED NULL;

ALTER TABLE stolove_hry DROP CONSTRAINT ck_stolove_hry;

ALTER TABLE stolove_hry ADD CONSTRAINT ck_stolove_hry CHECK (char_length(trim(`nazov`)) >= 1 and `typ` between 1 and 4 and `stav` in (0,1,2,3,4) and (`rok_originalu` is null or `rok_originalu` between 1800 and 2200) and (`rok_originalu_do` is null or `rok_originalu` is not null and `rok_originalu_do` between `rok_originalu` and 2200) and (`rok_czsk` is null or `czsk_stav` = 'vydane' and `rok_czsk` between 1800 and 2200) and (`nahoda` is null or `nahoda` between 1 and 5) and (`hraci_od` is null or `hraci_od` >= 1) and (`hraci_do` is null or `hraci_od` is not null and `hraci_do` >= `hraci_od`) and (`minuty_od` is null or `minuty_od` >= 1) and (`minuty_do` is null or `minuty_od` is not null and `minuty_do` >= `minuty_od`) and (`vek_od` is null or `vek_od` between 1 and 99));

ALTER TABLE stolove_hry_komponenty
  ADD COLUMN IF NOT EXISTS zmazane DATETIME NULL,
  ADD COLUMN IF NOT EXISTS id_pouzivatelia_zmazal INT UNSIGNED NULL;
CREATE OR REPLACE FUNCTION fn_stolove_hry_vidi(p_id INT UNSIGNED, p_stav TINYINT, p_vytvoril INT UNSIGNED) RETURNS tinyint(4)
    READS SQL DATA
BEGIN
  -- zmazanú hru (stav 4) nevidí nikto; spravuje sa len v Zmazaných
  IF p_stav = 4 THEN
    RETURN 0;
  END IF;
  -- neprihlásený: len zverejnené (schválené) hry
  IF p_id IS NULL THEN
    RETURN IF(p_stav = 2 AND fn_stolove_hry_verejne() = 1, 1, 0);
  END IF;
  RETURN IF(fn_ma_pravo(p_id, 'stolove_hry.zobrazit') = 1
    AND (p_stav = 2 OR IFNULL(p_vytvoril = p_id, 0) OR (p_stav = 1 AND fn_ma_pravo(p_id, 'stolove_hry.schvalit') = 1)), 1, 0);
END;

CREATE OR REPLACE FUNCTION fn_stolove_hry_otlacok(p_id_hry INT UNSIGNED, p_cast VARCHAR(12), p_id INT UNSIGNED) RETURNS char(64) CHARSET utf8mb3 COLLATE utf8mb3_general_ci
    READS SQL DATA
BEGIN
  -- otlačok upraviteľných stĺpcov (bez poradia); súbežné úpravy jednej hry radí zámok v sp_stolove_hry_over_upravu
  DECLARE v_data LONGTEXT DEFAULT NULL;
  DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_data = NULL;
  IF p_cast = 'komponenty' THEN
    SELECT JSON_ARRAY(druh, nazov, pocet, viac_nez) INTO v_data FROM stolove_hry_komponenty WHERE id = p_id AND id_stolove_hry = p_id_hry AND zmazane IS NULL;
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

CREATE OR REPLACE PROCEDURE sp_stolove_hry_casti(IN p_id_konajuci INT UNSIGNED, IN p_id_hry INT UNSIGNED, IN p_cast VARCHAR(12))
BEGIN
  CALL sp_stolove_hry_over_citat(p_id_konajuci, p_id_hry);
  IF p_cast = 'komponenty' THEN
    SELECT id, id_stolove_hry_komponenty AS id_nad, druh, nazov, pocet, viac_nez, poradie
      FROM stolove_hry_komponenty WHERE id_stolove_hry = p_id_hry AND zmazane IS NULL ORDER BY poradie, id LIMIT 500;
  ELSEIF p_cast = 'sekcie' THEN
    SELECT id, nadpis, uvod, stlpce, obrazok_vedla FROM stolove_hry_sekcie WHERE id_stolove_hry = p_id_hry ORDER BY poradie, id LIMIT 100;
  ELSEIF p_cast = 'polozky' THEN
    SELECT i.id, i.id_stolove_hry_sekcie AS id_sekcie, i.nazov, i.text, i.id_stolove_hry_prilohy AS id_prilohy, p.cesta AS obrazok
      FROM stolove_hry_sekcie_polozky i
      JOIN stolove_hry_sekcie s ON s.id = i.id_stolove_hry_sekcie AND s.id_stolove_hry = p_id_hry
      LEFT JOIN stolove_hry_prilohy p ON p.id = i.id_stolove_hry_prilohy
     ORDER BY i.poradie, i.id LIMIT 500;
  ELSEIF p_cast = 'prilohy' THEN
    SELECT id, druh, nazov, cesta, jazyk, hlavny, skupina FROM stolove_hry_prilohy WHERE id_stolove_hry = p_id_hry ORDER BY poradie, id LIMIT 200;
  ELSEIF p_cast = 'vazby' THEN
    -- rozšírenia tejto hry (smer 1) aj hry, ku ktorým táto patrí (smer 0)
    SELECT v.id, 1 AS smer, h.id AS id_hry, h.nazov, IFNULL(h.rok_czsk, h.rok_originalu) AS rok,
           h.typ, h.hraci_od, h.hraci_do, h.minuty_od, h.minuty_do, h.vek_od, h.nahoda, h.rok_originalu, h.rok_czsk,
           (SELECT p.cesta FROM stolove_hry_prilohy p WHERE p.id_stolove_hry = h.id AND p.druh = 'obrazok' ORDER BY p.hlavny DESC, p.poradie, p.id LIMIT 1) AS obrazok
      FROM stolove_hry_vazby v JOIN stolove_hry h ON h.id = v.id_stolove_hry_rozsirenie
     WHERE v.id_stolove_hry = p_id_hry AND fn_stolove_hry_vidi(p_id_konajuci, h.stav, h.id_pouzivatelia_vytvoril) = 1
    UNION ALL
    SELECT v.id, 0, h.id, h.nazov, IFNULL(h.rok_czsk, h.rok_originalu),
           h.typ, h.hraci_od, h.hraci_do, h.minuty_od, h.minuty_do, h.vek_od, h.nahoda, h.rok_originalu, h.rok_czsk,
           (SELECT p.cesta FROM stolove_hry_prilohy p WHERE p.id_stolove_hry = h.id AND p.druh = 'obrazok' ORDER BY p.hlavny DESC, p.poradie, p.id LIMIT 1)
      FROM stolove_hry_vazby v JOIN stolove_hry h ON h.id = v.id_stolove_hry
     WHERE v.id_stolove_hry_rozsirenie = p_id_hry AND fn_stolove_hry_vidi(p_id_konajuci, h.stav, h.id_pouzivatelia_vytvoril) = 1
     ORDER BY smer DESC, IF(nazov RLIKE '[0-9]+[.] ?roz', CAST(REGEXP_SUBSTR(nazov, '[0-9]+(?=[.] ?roz)') AS UNSIGNED), 1000), rok, nazov LIMIT 200;
  ELSEIF p_cast = 'druhy' THEN
    SELECT d.id, d.nazov, d.popis FROM stolove_hry_hry_druhy x JOIN stolove_hry_druhy d ON d.id = x.id_stolove_hry_druhy
     WHERE x.id_stolove_hry = p_id_hry ORDER BY d.id LIMIT 100;
  ELSE
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
END;

CREATE OR REPLACE PROCEDURE sp_stolove_hry_komponenty_ponuka(IN p_id_konajuci INT UNSIGNED, IN p_id_hry INT UNSIGNED)
BEGIN
  CALL sp_stolove_hry_over_citat(p_id_konajuci, p_id_hry);
  WITH rodina AS (
    SELECT p_id_hry AS id
    UNION SELECT id_stolove_hry FROM stolove_hry_vazby WHERE id_stolove_hry_rozsirenie = p_id_hry
    UNION SELECT id_stolove_hry_rozsirenie FROM stolove_hry_vazby WHERE id_stolove_hry = p_id_hry
    UNION SELECT s.id_stolove_hry_rozsirenie FROM stolove_hry_vazby z JOIN stolove_hry_vazby s ON s.id_stolove_hry = z.id_stolove_hry WHERE z.id_stolove_hry_rozsirenie = p_id_hry
  )
  SELECT k.nazov, MAX(IF(r.id IS NULL, 0, 1)) AS z_rodiny
    FROM stolove_hry_komponenty k
    JOIN stolove_hry h ON h.id = k.id_stolove_hry
    LEFT JOIN rodina r ON r.id = k.id_stolove_hry
   WHERE k.druh = 'polozka' AND k.zmazane IS NULL AND fn_stolove_hry_vidi(p_id_konajuci, h.stav, h.id_pouzivatelia_vytvoril) = 1
   GROUP BY k.nazov
   ORDER BY z_rodiny DESC, k.nazov
   LIMIT 1000;
END;

CREATE OR REPLACE PROCEDURE sp_stolove_hry_nazvy(IN p_id_konajuci INT UNSIGNED, IN p_co VARCHAR(12))
BEGIN
  IF fn_ma_pravo(p_id_konajuci, 'stolove_hry.zobrazit') = 0 THEN
    CALL sp_stolove_hry_zakaz(p_id_konajuci, 'stolove_hry.nazvy', NULL);
  END IF;
  IF p_co = 'komponenty' THEN
    SELECT DISTINCT 0 AS id, k.nazov FROM stolove_hry_komponenty k JOIN stolove_hry h ON h.id = k.id_stolove_hry
     WHERE k.druh = 'polozka' AND k.zmazane IS NULL AND fn_stolove_hry_vidi(p_id_konajuci, h.stav, h.id_pouzivatelia_vytvoril) = 1 ORDER BY k.nazov LIMIT 1000;
  ELSEIF p_co = 'autori' THEN
    SELECT DISTINCT a.id, a.nazov FROM stolove_hry_autori a JOIN stolove_hry_hry_autori x ON x.id_stolove_hry_autori = a.id JOIN stolove_hry h ON h.id = x.id_stolove_hry
     WHERE fn_stolove_hry_vidi(p_id_konajuci, h.stav, h.id_pouzivatelia_vytvoril) = 1 ORDER BY a.nazov LIMIT 1000;
  ELSEIF p_co = 'vydavatelia' THEN
    SELECT DISTINCT a.id, a.nazov FROM stolove_hry_vydavatelia a JOIN stolove_hry_hry_vydavatelia x ON x.id_stolove_hry_vydavatelia = a.id JOIN stolove_hry h ON h.id = x.id_stolove_hry
     WHERE fn_stolove_hry_vidi(p_id_konajuci, h.stav, h.id_pouzivatelia_vytvoril) = 1 ORDER BY a.nazov LIMIT 1000;
  ELSE
    SELECT id, nazov FROM stolove_hry h
     WHERE IF(p_co = 'zaklady', h.typ = 1, h.typ <> 1) AND fn_stolove_hry_vidi(p_id_konajuci, h.stav, h.id_pouzivatelia_vytvoril) = 1 ORDER BY nazov LIMIT 1000;
  END IF;
END;

CREATE OR REPLACE PROCEDURE sp_stolove_hry_komponenty_vloz(IN p_id_konajuci INT UNSIGNED, IN p_id_hry INT UNSIGNED, IN p_riadky LONGTEXT)
BEGIN
  DECLARE v_i INT DEFAULT 0;
  DECLARE v_n INT;
  DECLARE v_nad INT UNSIGNED DEFAULT NULL;
  DECLARE v_poradie INT UNSIGNED;
  DECLARE v_nazov VARCHAR(400);
  DECLARE v_druh VARCHAR(10);
  DECLARE v_pocet INT;
  DECLARE v_viac INT;
  DECLARE v_uroven INT;
  DECLARE EXIT HANDLER FOR 4025, 1264, 1265, 1292, 1366, 1406
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  CALL sp_stolove_hry_over_upravu(p_id_konajuci, p_id_hry, 'stolove_hry.komponenty_vloz');
  IF p_riadky IS NULL OR NOT JSON_VALID(p_riadky) OR JSON_TYPE(p_riadky) <> 'ARRAY' OR JSON_LENGTH(p_riadky) NOT BETWEEN 1 AND 500 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  SET v_n = JSON_LENGTH(p_riadky);
  IF v_n + (SELECT COUNT(*) FROM stolove_hry_komponenty WHERE id_stolove_hry = p_id_hry AND zmazane IS NULL) > 500 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRILIS_VELA';
  END IF;
  SELECT IFNULL(MAX(poradie), 0) INTO v_poradie FROM stolove_hry_komponenty WHERE id_stolove_hry = p_id_hry;
  WHILE v_i < v_n DO
    SET v_nazov = TRIM(JSON_VALUE(p_riadky, CONCAT('$[', v_i, '].nazov')));
    SET v_druh = IFNULL(JSON_VALUE(p_riadky, CONCAT('$[', v_i, '].druh')), 'polozka');
    SET v_pocet = JSON_VALUE(p_riadky, CONCAT('$[', v_i, '].pocet'));
    SET v_viac = IFNULL(JSON_VALUE(p_riadky, CONCAT('$[', v_i, '].viac')), 0);
    SET v_uroven = IFNULL(JSON_VALUE(p_riadky, CONCAT('$[', v_i, '].uroven')), 0);
    IF v_nazov IS NULL OR CHAR_LENGTH(v_nazov) NOT BETWEEN 1 AND 150 OR v_druh NOT IN ('polozka', 'nadpis')
       OR (v_pocet IS NOT NULL AND v_pocet NOT BETWEEN 0 AND 100000) OR v_viac NOT IN (0, 1) THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
    END IF;
    SET v_poradie = v_poradie + 10;
    INSERT INTO stolove_hry_komponenty (id_stolove_hry, id_stolove_hry_komponenty, druh, nazov, pocet, viac_nez, poradie)
      VALUES (p_id_hry, IF(v_uroven = 1, v_nad, NULL), v_druh, v_nazov, v_pocet, v_viac, v_poradie);
    IF v_uroven <> 1 THEN
      SET v_nad = LAST_INSERT_ID();
    END IF;
    SET v_i = v_i + 1;
  END WHILE;
  CALL sp_stolove_hry_zaznam(p_id_konajuci, 'stolove_hry.komponenty_vloz', p_id_hry, CONCAT('riadkov ', v_n));
END;

CREATE OR REPLACE PROCEDURE sp_stolove_hry_komponent_uloz(IN p_id_konajuci INT UNSIGNED, IN p_id_hry INT UNSIGNED, IN p_id INT UNSIGNED,
  IN p_id_nad INT UNSIGNED, IN p_druh VARCHAR(10), IN p_nazov VARCHAR(400), IN p_pocet INT, IN p_viac TINYINT)
BEGIN
  DECLARE v_nazov VARCHAR(400) DEFAULT TRIM(p_nazov);
  CALL sp_stolove_hry_over_upravu(p_id_konajuci, p_id_hry, 'stolove_hry.komponent_uloz');
  IF v_nazov IS NULL OR CHAR_LENGTH(v_nazov) NOT BETWEEN 1 AND 150 OR p_druh IS NULL OR p_druh NOT IN ('polozka', 'nadpis')
     OR (p_pocet IS NOT NULL AND p_pocet NOT BETWEEN 0 AND 100000) OR IFNULL(p_viac, 0) NOT IN (0, 1) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  IF p_id IS NULL THEN
    IF p_id_nad IS NOT NULL AND NOT EXISTS (SELECT 1 FROM stolove_hry_komponenty WHERE id = p_id_nad AND id_stolove_hry = p_id_hry AND id_stolove_hry_komponenty IS NULL AND zmazane IS NULL) THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
    END IF;
    IF (SELECT COUNT(*) FROM stolove_hry_komponenty WHERE id_stolove_hry = p_id_hry AND zmazane IS NULL) >= 500 THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRILIS_VELA';
    END IF;
    INSERT INTO stolove_hry_komponenty (id_stolove_hry, id_stolove_hry_komponenty, druh, nazov, pocet, viac_nez, poradie)
      SELECT p_id_hry, p_id_nad, p_druh, v_nazov, p_pocet, IFNULL(p_viac, 0), IFNULL(MAX(poradie), 0) + 10
        FROM stolove_hry_komponenty WHERE id_stolove_hry = p_id_hry;
  ELSE
    UPDATE stolove_hry_komponenty SET druh = p_druh, nazov = v_nazov, pocet = p_pocet, viac_nez = IFNULL(p_viac, 0)
     WHERE id = p_id AND id_stolove_hry = p_id_hry AND zmazane IS NULL;
  END IF;
  CALL sp_stolove_hry_zaznam(p_id_konajuci, 'stolove_hry.komponent_uloz', p_id_hry, NULL);
END;

CREATE OR REPLACE PROCEDURE sp_stolove_hry_otlacky(IN p_id_konajuci INT UNSIGNED, IN p_id_hry INT UNSIGNED)
BEGIN
  CALL sp_stolove_hry_over_upravu(p_id_konajuci, p_id_hry, 'stolove_hry.uloz');
  SELECT 'komponenty' AS cast, id, fn_stolove_hry_otlacok(p_id_hry, 'komponenty', id) AS otlacok FROM stolove_hry_komponenty WHERE id_stolove_hry = p_id_hry AND zmazane IS NULL
  UNION ALL SELECT 'sekcie', id, fn_stolove_hry_otlacok(p_id_hry, 'sekcie', id) FROM stolove_hry_sekcie WHERE id_stolove_hry = p_id_hry
  UNION ALL SELECT 'polozky', i.id, fn_stolove_hry_otlacok(p_id_hry, 'polozky', i.id) FROM stolove_hry_sekcie_polozky i
    JOIN stolove_hry_sekcie s ON s.id = i.id_stolove_hry_sekcie WHERE s.id_stolove_hry = p_id_hry
  UNION ALL SELECT 'prilohy', id, fn_stolove_hry_otlacok(p_id_hry, 'prilohy', id) FROM stolove_hry_prilohy WHERE id_stolove_hry = p_id_hry;
END;

CREATE OR REPLACE PROCEDURE sp_stolove_hry_posun(IN p_id_konajuci INT UNSIGNED, IN p_id_hry INT UNSIGNED, IN p_cast VARCHAR(12), IN p_id INT UNSIGNED, IN p_smer TINYINT)
BEGIN
  DECLARE v_por INT UNSIGNED DEFAULT NULL;
  DECLARE v_skupina INT UNSIGNED DEFAULT NULL;
  DECLARE v_sused INT UNSIGNED DEFAULT NULL;
  DECLARE v_sused_por INT UNSIGNED DEFAULT NULL;
  CALL sp_stolove_hry_over_upravu(p_id_konajuci, p_id_hry, 'stolove_hry.posun');
  IF p_smer IS NULL OR p_smer NOT IN (-1, 1) OR p_cast IS NULL OR p_cast NOT IN ('komponenty', 'sekcie', 'polozky', 'prilohy') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  -- spoločný pohľad na riadky jednej časti: id, skupina súrodencov, poradie
  DROP TEMPORARY TABLE IF EXISTS tmp_stolove_hry_posun;
  CREATE TEMPORARY TABLE tmp_stolove_hry_posun (id INT UNSIGNED PRIMARY KEY, skupina INT UNSIGNED NOT NULL, poradie INT UNSIGNED NOT NULL);
  IF p_cast = 'komponenty' THEN
    INSERT INTO tmp_stolove_hry_posun SELECT id, IFNULL(id_stolove_hry_komponenty, 0), poradie FROM stolove_hry_komponenty WHERE id_stolove_hry = p_id_hry AND zmazane IS NULL;
  ELSEIF p_cast = 'sekcie' THEN
    INSERT INTO tmp_stolove_hry_posun SELECT id, 0, poradie FROM stolove_hry_sekcie WHERE id_stolove_hry = p_id_hry;
  ELSEIF p_cast = 'polozky' THEN
    INSERT INTO tmp_stolove_hry_posun SELECT i.id, i.id_stolove_hry_sekcie, i.poradie FROM stolove_hry_sekcie_polozky i
      JOIN stolove_hry_sekcie s ON s.id = i.id_stolove_hry_sekcie AND s.id_stolove_hry = p_id_hry;
  ELSE
    INSERT INTO tmp_stolove_hry_posun SELECT id, 0, poradie FROM stolove_hry_prilohy WHERE id_stolove_hry = p_id_hry;
  END IF;
  SELECT skupina, poradie INTO v_skupina, v_por FROM tmp_stolove_hry_posun WHERE id = p_id;
  IF v_por IS NOT NULL THEN
    IF p_smer = -1 THEN
      SET v_sused = (SELECT id FROM tmp_stolove_hry_posun WHERE skupina = v_skupina AND poradie < v_por ORDER BY poradie DESC LIMIT 1);
    ELSE
      SET v_sused = (SELECT id FROM tmp_stolove_hry_posun WHERE skupina = v_skupina AND poradie > v_por ORDER BY poradie LIMIT 1);
    END IF;
  END IF;
  IF v_sused IS NOT NULL THEN
    SET v_sused_por = (SELECT poradie FROM tmp_stolove_hry_posun WHERE id = v_sused);
    IF p_cast = 'komponenty' THEN
      UPDATE stolove_hry_komponenty SET poradie = IF(id = p_id, v_sused_por, v_por) WHERE id IN (p_id, v_sused);
    ELSEIF p_cast = 'sekcie' THEN
      UPDATE stolove_hry_sekcie SET poradie = IF(id = p_id, v_sused_por, v_por) WHERE id IN (p_id, v_sused);
    ELSEIF p_cast = 'polozky' THEN
      UPDATE stolove_hry_sekcie_polozky SET poradie = IF(id = p_id, v_sused_por, v_por) WHERE id IN (p_id, v_sused);
    ELSE
      UPDATE stolove_hry_prilohy SET poradie = IF(id = p_id, v_sused_por, v_por) WHERE id IN (p_id, v_sused);
    END IF;
    CALL sp_stolove_hry_zaznam(p_id_konajuci, 'stolove_hry.posun', p_id_hry, p_cast);
  END IF;
  DROP TEMPORARY TABLE tmp_stolove_hry_posun;
END;

CREATE OR REPLACE PROCEDURE sp_stolove_hry_oznamenia(IN p_id_konajuci INT UNSIGNED)
BEGIN
  SELECT id, nazov, oznamenie, schvalenie_poznamka AS poznamka FROM stolove_hry
   WHERE id_pouzivatelia_vytvoril = p_id_konajuci AND oznamenie > 0 AND stav <> 4 AND fn_ma_pravo(p_id_konajuci, 'stolove_hry.zobrazit') = 1
   ORDER BY upravene DESC LIMIT 20;
END;

CREATE OR REPLACE PROCEDURE sp_stolove_hry_over_zaklad(IN p_id_hry INT UNSIGNED)
BEGIN
  DECLARE v_typ TINYINT DEFAULT NULL;
  DECLARE v_stav TINYINT DEFAULT NULL;
  SELECT typ, stav INTO v_typ, v_stav FROM stolove_hry WHERE id = p_id_hry;
  IF v_typ <> 1 AND EXISTS (SELECT 1 FROM stolove_hry_vazby WHERE id_stolove_hry = p_id_hry) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'MA_ROZSIRENIA';
  END IF;
  IF v_typ IN (2, 3) AND v_stav <> 0 AND NOT EXISTS (SELECT 1 FROM stolove_hry_vazby v JOIN stolove_hry z ON z.id = v.id_stolove_hry
       WHERE v.id_stolove_hry_rozsirenie = p_id_hry AND z.typ = 1 AND z.stav <> 4 AND (v_stav <> 2 OR z.stav = 2)) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'CHYBA_ZAKLAD';
  END IF;
  IF v_typ = 1 AND EXISTS (SELECT 1 FROM stolove_hry_vazby WHERE id_stolove_hry_rozsirenie = p_id_hry) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'JE_ROZSIRENIE';
  END IF;
END;

CREATE OR REPLACE PROCEDURE sp_stolove_hry_zoznam(IN p_id_konajuci INT UNSIGNED, IN p_hladaj VARCHAR(100), IN p_druhy VARCHAR(500),
  IN p_hraci INT UNSIGNED, IN p_filter VARCHAR(10), IN p_strana INT UNSIGNED, IN p_na_stranu INT UNSIGNED,
  IN p_vlastnici VARCHAR(1000), IN p_vsetci TINYINT, IN p_minuty INT UNSIGNED, IN p_vek INT UNSIGNED, IN p_nahoda INT UNSIGNED,
  IN p_polozky TINYINT, IN p_druh_jeden TINYINT, IN p_hraci_max INT UNSIGNED, IN p_minuty_nad TINYINT, IN p_zorad VARCHAR(12), IN p_opacne TINYINT)
BEGIN
  DECLARE v_schvalit TINYINT;
  DECLARE v_limit INT UNSIGNED;
  DECLARE v_od INT UNSIGNED;
  DECLARE v_zorad VARCHAR(12);
  DECLARE v_opacne TINYINT;
  IF p_id_konajuci IS NULL THEN
    -- neprihlásený: len zverejnené hry, bez filtra vlastníkov a osobných volieb
    IF fn_stolove_hry_verejne() = 0 THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRISTUP_ZAMIETNUTY';
    END IF;
    SET p_vlastnici = NULL;
    SET p_filter = NULL;
  ELSEIF fn_ma_pravo(p_id_konajuci, 'stolove_hry.zobrazit') = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRISTUP_ZAMIETNUTY';
  END IF;
  -- bez práva na filter vlastníkov sa dá filtrovať len podľa svojich hier
  IF p_vlastnici IS NOT NULL AND fn_ma_pravo(p_id_konajuci, 'stolove_hry.filter_vlastnikov') = 0
     AND NOT (IFNULL(JSON_LENGTH(p_vlastnici), 0) = 1 AND IFNULL(JSON_VALUE(p_vlastnici, '$[0]'), 0) = p_id_konajuci) THEN
    CALL sp_stolove_hry_zakaz(p_id_konajuci, 'stolove_hry.filter_vlastnikov', NULL);
  END IF;
  SET v_zorad = IF(p_zorad IN ('rok', 'hraci', 'dlzka', 'vek', 'nahoda', 'vydavatel', 'pridane'), p_zorad, 'nazov');
  SET v_opacne = IF(p_opacne = 1, 1, 0);
  SET v_schvalit = fn_ma_pravo(p_id_konajuci, 'stolove_hry.schvalit');
  SET v_limit = LEAST(GREATEST(IFNULL(p_na_stranu, 20), 1), 200);
  SET v_od = (LEAST(GREATEST(IFNULL(p_strana, 1), 1), 100000) - 1) * v_limit;
  SELECT h.id, h.nazov, h.typ, h.stav, h.hraci_od, h.hraci_do, h.minuty_od, h.minuty_do, h.vek_od, h.rok_originalu, h.rok_czsk, h.nahoda,
         IFNULL(hp.mam, 0) AS mam, IFNULL(hp.chcem, 0) AS chcem,
         (SELECT p.cesta FROM stolove_hry_prilohy p WHERE p.id_stolove_hry = h.id AND p.druh = 'obrazok' ORDER BY p.hlavny DESC, p.poradie, p.id LIMIT 1) AS obrazok,
         (SELECT COUNT(*) FROM stolove_hry_vazby v JOIN stolove_hry r ON r.id = v.id_stolove_hry_rozsirenie
           WHERE v.id_stolove_hry = h.id AND fn_stolove_hry_vidi(p_id_konajuci, r.stav, r.id_pouzivatelia_vytvoril) = 1 AND r.typ <> 4) AS rozsireni,
         -- z toho tie, ktoré má prihlásený vo svojej zbierke
         (SELECT COUNT(*) FROM stolove_hry_vazby v JOIN stolove_hry_pouzivatelia x ON x.id_stolove_hry = v.id_stolove_hry_rozsirenie AND x.id_pouzivatelia = p_id_konajuci AND x.mam = 1
           WHERE v.id_stolove_hry = h.id AND NOT EXISTS (SELECT 1 FROM stolove_hry d WHERE d.id = v.id_stolove_hry_rozsirenie AND (d.typ = 4 OR d.stav = 4))) AS moje_rozsireni,
         -- ku ktorej hre rozšírenie patrí
         (SELECT z.nazov FROM stolove_hry_vazby v JOIN stolove_hry z ON z.id = v.id_stolove_hry
           WHERE v.id_stolove_hry_rozsirenie = h.id AND fn_stolove_hry_vidi(p_id_konajuci, z.stav, z.id_pouzivatelia_vytvoril) = 1
           ORDER BY z.nazov LIMIT 1) AS zaklad,
         -- hľadaný text sa našiel len v názve rozšírenia: ktorého
         (SELECT GROUP_CONCAT(r.nazov ORDER BY r.nazov SEPARATOR ', ') FROM stolove_hry_vazby v JOIN stolove_hry r ON r.id = v.id_stolove_hry_rozsirenie
           WHERE IFNULL(p_hladaj, '') <> '' AND INSTR(h.nazov, p_hladaj) = 0 AND v.id_stolove_hry = h.id AND INSTR(r.nazov, p_hladaj) > 0
             AND fn_stolove_hry_vidi(p_id_konajuci, r.stav, r.id_pouzivatelia_vytvoril) = 1) AS najdene,
         -- zvolený počet hráčov umožní až rozšírenie: ktoré
         (SELECT GROUP_CONCAT(r.nazov ORDER BY r.nazov SEPARATOR ', ') FROM stolove_hry_vazby v JOIN stolove_hry r ON r.id = v.id_stolove_hry_rozsirenie
           WHERE (p_hraci IS NOT NULL OR p_hraci_max IS NOT NULL) AND IFNULL(h.hraci_od <= IFNULL(p_hraci, 1) AND IFNULL(h.hraci_do, h.hraci_od) >= IFNULL(p_hraci_max, p_hraci), 0) = 0 AND v.id_stolove_hry = h.id
             AND r.hraci_od <= IFNULL(p_hraci, 1) AND IFNULL(r.hraci_do, r.hraci_od) >= IFNULL(p_hraci_max, p_hraci)
             AND fn_stolove_hry_vidi(p_id_konajuci, r.stav, r.id_pouzivatelia_vytvoril) = 1) AS s_rozsirenim,
         (SELECT MIN(y.nazov) FROM stolove_hry_hry_vydavatelia x JOIN stolove_hry_vydavatelia y ON y.id = x.id_stolove_hry_vydavatelia
           WHERE x.id_stolove_hry = h.id) AS vydavatel,
         COUNT(*) OVER () AS celkom
    FROM stolove_hry h
    LEFT JOIN stolove_hry_pouzivatelia hp ON hp.id_stolove_hry = h.id AND hp.id_pouzivatelia = p_id_konajuci
   WHERE h.stav <> 4 AND (h.stav = 2 OR (h.stav = 1 AND v_schvalit = 1) OR h.id_pouzivatelia_vytvoril = p_id_konajuci)
     -- 1 základné hry, 2 rozšírenia a doplnky, 3 všetko
     AND (IFNULL(p_polozky, 3) = 3 OR (p_polozky = 1 AND h.typ = 1) OR (p_polozky = 2 AND h.typ IN (2, 3)))
     AND (IFNULL(p_hladaj, '') = '' OR INSTR(h.nazov, p_hladaj) > 0 OR EXISTS (SELECT 1 FROM stolove_hry_vazby v JOIN stolove_hry r ON r.id = v.id_stolove_hry_rozsirenie
           WHERE v.id_stolove_hry = h.id AND INSTR(r.nazov, p_hladaj) > 0 AND fn_stolove_hry_vidi(p_id_konajuci, r.stav, r.id_pouzivatelia_vytvoril) = 1))
     -- druhy: hra má všetky zvolené, alebo (p_druh_jeden = 1) aspoň jeden
     AND (p_druhy IS NULL OR (SELECT COUNT(*) FROM stolove_hry_hry_druhy x WHERE x.id_stolove_hry = h.id
            AND x.id_stolove_hry_druhy IN (SELECT t.v FROM JSON_TABLE(p_druhy, '$[*]' COLUMNS (v INT PATH '$')) t))
          >= IF(p_druh_jeden = 1, 1, JSON_LENGTH(p_druhy)))
     AND ((p_hraci IS NULL AND p_hraci_max IS NULL) OR (h.hraci_od <= IFNULL(p_hraci, 1) AND IFNULL(h.hraci_do, h.hraci_od) >= IFNULL(p_hraci_max, p_hraci))
          OR EXISTS (SELECT 1 FROM stolove_hry_vazby v JOIN stolove_hry r ON r.id = v.id_stolove_hry_rozsirenie
               WHERE v.id_stolove_hry = h.id AND r.hraci_od <= IFNULL(p_hraci, 1) AND IFNULL(r.hraci_do, r.hraci_od) >= IFNULL(p_hraci_max, p_hraci)
                 AND fn_stolove_hry_vidi(p_id_konajuci, r.stav, r.id_pouzivatelia_vytvoril) = 1))
     -- dĺžka: najdlhšia partia sa zmestí do zvoleného času; p_minuty_nad = 1: aspoň p_minuty
     AND (p_minuty IS NULL OR IF(p_minuty_nad = 1, IFNULL(h.minuty_do, h.minuty_od) >= p_minuty, IFNULL(h.minuty_do, h.minuty_od) <= p_minuty))
     AND (p_vek IS NULL OR h.vek_od <= p_vek)
     AND (p_nahoda IS NULL OR h.nahoda = p_nahoda)
     -- pri vybraných vlastníkoch Mám / Chcem určuje, čo majú alebo chcú oni, nie prihlásený
     AND (IFNULL(p_filter, '') = '' OR (p_vlastnici IS NOT NULL AND p_filter IN ('mam', 'chcem', 'mam_chcem')) OR (p_filter = 'mam' AND hp.mam = 1) OR (p_filter = 'chcem' AND hp.chcem = 1) OR (p_filter = 'mam_chcem' AND (hp.mam = 1 OR hp.chcem = 1)) OR (p_filter = 'navrhy' AND h.stav = 1)
          OR (p_filter = 'koncepty' AND h.stav = 0 AND h.id_pouzivatelia_vytvoril = p_id_konajuci))
     -- vlastníci: stačí jeden z vybraných, alebo (p_vsetci = 1) ju musia mať všetci
     AND (p_vlastnici IS NULL OR (SELECT COUNT(*) FROM stolove_hry_pouzivatelia o JOIN pouzivatelia u ON u.id = o.id_pouzivatelia AND u.aktivny = 1
            WHERE o.id_stolove_hry = h.id AND IF(p_filter = 'chcem', o.chcem = 1, IF(p_filter = 'mam_chcem', o.mam = 1 OR o.chcem = 1, o.mam = 1))
              -- kto zbierku skryl, toho vidí len on sám
              AND (o.id_pouzivatelia = p_id_konajuci OR fn_stolove_hry_zbierka_verejna(o.id_pouzivatelia) = 1)
              AND o.id_pouzivatelia IN (SELECT t.v FROM JSON_TABLE(p_vlastnici, '$[*]' COLUMNS (v INT PATH '$')) t))
          >= IF(p_vsetci = 1, JSON_LENGTH(p_vlastnici), 1))
   -- hry bez údaja sú vždy na konci; pri rovnakej hodnote rozhoduje názov
   ORDER BY CASE v_zorad WHEN 'rok' THEN COALESCE(h.rok_originalu, h.rok_czsk) IS NULL WHEN 'hraci' THEN h.hraci_od IS NULL
              WHEN 'dlzka' THEN h.minuty_od IS NULL WHEN 'vek' THEN h.vek_od IS NULL WHEN 'nahoda' THEN h.nahoda IS NULL
              WHEN 'vydavatel' THEN vydavatel IS NULL ELSE 0 END,
            IF(v_opacne = 1, -1, 1) * CASE v_zorad WHEN 'rok' THEN CAST(COALESCE(h.rok_originalu, h.rok_czsk) AS SIGNED)
              WHEN 'hraci' THEN h.hraci_od * 1000 + IFNULL(h.hraci_do, h.hraci_od) WHEN 'dlzka' THEN h.minuty_od * 100000 + IFNULL(h.minuty_do, h.minuty_od)
              WHEN 'vek' THEN CAST(h.vek_od AS SIGNED) WHEN 'nahoda' THEN CAST(h.nahoda AS SIGNED)
              -- naposledy pridané: predvolene najnovšie prvé
              WHEN 'pridane' THEN -CAST(h.id AS SIGNED) ELSE 0 END,
            IF(v_zorad = 'vydavatel' AND v_opacne = 0, vydavatel, NULL), IF(v_zorad = 'vydavatel' AND v_opacne = 1, vydavatel, NULL) DESC,
            IF(v_zorad = 'nazov' AND v_opacne = 1, IF(h.typ = 1, h.nazov, REGEXP_REPLACE(h.nazov, '[0-9]+[.] ?roz.*$', '')), NULL) DESC,
            IF(h.typ = 1, h.nazov, REGEXP_REPLACE(h.nazov, '[0-9]+[.] ?roz.*$', '')),
            IF(h.nazov RLIKE '[0-9]+[.] ?roz', CAST(REGEXP_SUBSTR(h.nazov, '[0-9]+(?=[.] ?roz)') AS UNSIGNED), 0), h.nazov, h.id
   LIMIT v_od, v_limit;
END;

CREATE OR REPLACE PROCEDURE sp_stolove_hry_cast_zmaz(IN p_id_konajuci INT UNSIGNED, IN p_id_hry INT UNSIGNED, IN p_cast VARCHAR(12), IN p_id INT UNSIGNED, IN p_aj_podriadene TINYINT)
BEGIN
  DECLARE v_roz INT UNSIGNED DEFAULT NULL;
  CALL sp_stolove_hry_over_upravu(p_id_konajuci, p_id_hry, 'stolove_hry.cast_zmaz');
  IF p_cast = 'komponenty' THEN
    -- komponent s podradenými sa zmaže len spolu s nimi, a to treba potvrdiť voľbou
    IF IFNULL(p_aj_podriadene, 0) = 0 AND EXISTS (SELECT 1 FROM stolove_hry_komponenty WHERE id_stolove_hry_komponenty = p_id AND id_stolove_hry = p_id_hry AND zmazane IS NULL) THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'MA_PODRADENE';
    END IF;
    -- len príznak: riadok aj s podradenými sa dá obnoviť zo Zmazaných
    UPDATE stolove_hry_komponenty SET zmazane = NOW(), id_pouzivatelia_zmazal = p_id_konajuci
     WHERE (id = p_id OR id_stolove_hry_komponenty = p_id) AND id_stolove_hry = p_id_hry AND zmazane IS NULL;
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

CREATE OR REPLACE PROCEDURE sp_stolove_hry_zmaz(IN p_id_konajuci INT UNSIGNED, IN p_id_hry INT UNSIGNED, IN p_totp_krok BIGINT UNSIGNED)
BEGIN
  IF @@in_transaction = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  IF p_id_konajuci IS NULL OR fn_ma_pravo(p_id_konajuci, 'stolove_hry.zmazat') = 0 THEN
    CALL sp_stolove_hry_zakaz(p_id_konajuci, 'stolove_hry.zmaz', p_id_hry);
  END IF;
  IF NOT EXISTS (SELECT 1 FROM stolove_hry WHERE id = p_id_hry AND stav <> 4) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'HRA_NEEXISTUJE';
  END IF;
  -- základná hra sa nezmaže, kým má pripojené rozšírenia alebo doplnky
  IF EXISTS (SELECT 1 FROM stolove_hry_vazby v JOIN stolove_hry r ON r.id = v.id_stolove_hry_rozsirenie WHERE v.id_stolove_hry = p_id_hry AND r.stav <> 4) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'ZMAZ_ROZSIRENIA';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pouzivatelia WHERE id = p_id_konajuci AND dvojfaktor_zapnuty = 1) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'DVOJFAKTOR_POTREBNY';
  END IF;
  CALL sp_totp_krok_over(p_id_konajuci, p_totp_krok, 'stolove_hry.zmaz', 'stolove_hry', p_id_hry);
  -- len príznak: hra ostáva v databáze aj so všetkým, čo k nej patrí
  UPDATE stolove_hry SET stav_pred = stav, stav = 4, zmazane = NOW(), id_pouzivatelia_zmazal = p_id_konajuci, verzia = verzia + 1, oznamenie = 0 WHERE id = p_id_hry;
  CALL sp_audit_zapis(p_id_konajuci, 'stolove_hry.zmaz', 'stolove_hry', p_id_hry, NULL, 1);
END;

CREATE OR REPLACE PROCEDURE sp_stolove_hry_kos(IN p_id_konajuci INT UNSIGNED)
BEGIN
  IF p_id_konajuci IS NULL OR fn_ma_pravo(p_id_konajuci, 'stolove_hry.zmazat') = 0 THEN
    CALL sp_stolove_hry_zakaz(p_id_konajuci, 'stolove_hry.kos', NULL);
  END IF;
  SELECT 'hra' AS druh, h.id, h.id AS id_hry, h.nazov, h.nazov AS hra, h.typ, h.zmazane,
         IFNULL(NULLIF(u.zobrazene_meno, ''), u.prihlasovacie_meno) AS kto
    FROM stolove_hry h LEFT JOIN pouzivatelia u ON u.id = h.id_pouzivatelia_zmazal
   WHERE h.stav = 4
  UNION ALL
  SELECT 'komponent', k.id, h.id, k.nazov, h.nazov, h.typ, k.zmazane,
         IFNULL(NULLIF(u.zobrazene_meno, ''), u.prihlasovacie_meno)
    FROM stolove_hry_komponenty k
    JOIN stolove_hry h ON h.id = k.id_stolove_hry AND h.stav <> 4
    LEFT JOIN stolove_hry_komponenty n ON n.id = k.id_stolove_hry_komponenty
    LEFT JOIN pouzivatelia u ON u.id = k.id_pouzivatelia_zmazal
   WHERE k.zmazane IS NOT NULL AND (n.id IS NULL OR n.zmazane IS NULL OR n.zmazane <> k.zmazane)
   ORDER BY zmazane DESC, id DESC
   LIMIT 500;
END;

CREATE OR REPLACE PROCEDURE sp_stolove_hry_obnov(IN p_id_konajuci INT UNSIGNED, IN p_druh VARCHAR(12), IN p_id INT UNSIGNED)
BEGIN
  DECLARE v_typ TINYINT DEFAULT NULL;
  DECLARE v_stav TINYINT DEFAULT NULL;
  DECLARE v_hra INT UNSIGNED DEFAULT NULL;
  DECLARE v_nad INT UNSIGNED DEFAULT NULL;
  DECLARE v_kedy DATETIME DEFAULT NULL;
  IF @@in_transaction = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  IF p_id_konajuci IS NULL OR fn_ma_pravo(p_id_konajuci, 'stolove_hry.zmazat') = 0 THEN
    CALL sp_stolove_hry_zakaz(p_id_konajuci, 'stolove_hry.obnov', p_id);
  END IF;
  IF p_druh = 'hra' THEN
    SELECT typ, stav_pred INTO v_typ, v_stav FROM stolove_hry WHERE id = p_id AND stav = 4 FOR UPDATE;
    IF v_typ IS NULL THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'HRA_NEEXISTUJE';
    END IF;
    SET v_stav = IFNULL(v_stav, 0);
    -- rozšírenie bez vyhovujúcej základnej hry sa obnoví ako rozpracované
    IF v_typ IN (2, 3) AND v_stav <> 0 AND NOT EXISTS (SELECT 1 FROM stolove_hry_vazby v JOIN stolove_hry z ON z.id = v.id_stolove_hry
         WHERE v.id_stolove_hry_rozsirenie = p_id AND z.typ = 1 AND z.stav <> 4 AND (v_stav <> 2 OR z.stav = 2)) THEN
      SET v_stav = 0;
    END IF;
    UPDATE stolove_hry SET stav = v_stav, stav_pred = NULL, zmazane = NULL, id_pouzivatelia_zmazal = NULL, verzia = verzia + 1 WHERE id = p_id;
    CALL sp_audit_zapis(p_id_konajuci, 'stolove_hry.obnov', 'stolove_hry', p_id, NULL, 1);
  ELSEIF p_druh = 'komponent' THEN
    SELECT k.id_stolove_hry, k.id_stolove_hry_komponenty, k.zmazane INTO v_hra, v_nad, v_kedy
      FROM stolove_hry_komponenty k JOIN stolove_hry h ON h.id = k.id_stolove_hry AND h.stav <> 4
     WHERE k.id = p_id AND k.zmazane IS NOT NULL FOR UPDATE;
    IF v_hra IS NULL THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
    END IF;
    -- s komponentom sa vrátia podradené zmazané spolu s ním a prípadne aj jeho nadradený
    UPDATE stolove_hry_komponenty SET zmazane = NULL, id_pouzivatelia_zmazal = NULL
     WHERE id = p_id OR id = v_nad OR (id_stolove_hry_komponenty = p_id AND zmazane = v_kedy);
    CALL sp_stolove_hry_zaznam(p_id_konajuci, 'stolove_hry.obnov', v_hra, 'komponenty');
  ELSE
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
END;

CREATE OR REPLACE PROCEDURE sp_stolove_hry_zmaz_natrvalo(IN p_id_konajuci INT UNSIGNED, IN p_druh VARCHAR(12), IN p_id INT UNSIGNED, IN p_totp_krok BIGINT UNSIGNED)
BEGIN
  IF @@in_transaction = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  IF p_id_konajuci IS NULL OR fn_ma_pravo(p_id_konajuci, 'stolove_hry.zmazat') = 0 THEN
    CALL sp_stolove_hry_zakaz(p_id_konajuci, 'stolove_hry.zmaz_natrvalo', p_id);
  END IF;
  -- natrvalo sa dá zmazať len to, čo už je v Zmazaných
  IF NOT ((p_druh = 'hra' AND EXISTS (SELECT 1 FROM stolove_hry WHERE id = p_id AND stav = 4))
       OR (p_druh = 'komponent' AND EXISTS (SELECT 1 FROM stolove_hry_komponenty WHERE id = p_id AND zmazane IS NOT NULL))) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pouzivatelia WHERE id = p_id_konajuci AND dvojfaktor_zapnuty = 1) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'DVOJFAKTOR_POTREBNY';
  END IF;
  CALL sp_totp_krok_over(p_id_konajuci, p_totp_krok, 'stolove_hry.zmaz_natrvalo', 'stolove_hry', p_id);
  IF p_druh = 'hra' THEN
    DELETE FROM stolove_hry WHERE id = p_id;
  ELSE
    DELETE FROM stolove_hry_komponenty WHERE id = p_id;
  END IF;
  CALL sp_audit_zapis(p_id_konajuci, 'stolove_hry.zmaz_natrvalo', IF(p_druh = 'hra', 'stolove_hry', 'stolove_hry_komponenty'), p_id, NULL, 1);
END;

UPDATE texty SET text = 'Hra sa presunie do Zmazaných. Odtiaľ sa dá obnoviť alebo zmazať natrvalo.', predvoleny_text = 'Hra sa presunie do Zmazaných. Odtiaľ sa dá obnoviť alebo zmazať natrvalo.' WHERE kluc = 'stolove_hry.zmazat_popis';

INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, max_dlzka, popis)
  SELECT k.id, v.kluc, 'text', v.text, v.text, 200, 'Stolové hry: zmazané položky'
    FROM komponenty k
    JOIN (
          SELECT 'stolove_hry.kos_nadpis' AS kluc, 'Zmazané' AS text
UNION ALL SELECT 'stolove_hry.kos_prazdny', 'Nie sú tu žiadne zmazané hry ani komponenty.'
UNION ALL SELECT 'stolove_hry.kos_obnovit', 'Obnoviť'
UNION ALL SELECT 'stolove_hry.kos_natrvalo', 'Zmazať natrvalo'
UNION ALL SELECT 'stolove_hry.kos_natrvalo_popis', 'Natrvalo zmazané sa už nedá obnoviť. Potvrďte kódom z dvojfaktoru.'
UNION ALL SELECT 'stolove_hry.kos_komponent', 'Komponent'
UNION ALL SELECT 'stolove_hry.kos_hra', 'Hra'
    ) v
   WHERE k.kod = 'stolove_hry' AND NOT EXISTS (SELECT 1 FROM texty t WHERE t.kluc = v.kluc);

UPDATE prava SET popis = 'Presun hry do Zmazaných, obnova a trvalé zmazanie; treba kód z aplikácie.' WHERE kod = 'stolove_hry.zmazat';
