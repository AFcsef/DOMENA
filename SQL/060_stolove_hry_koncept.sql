-- 060: rozpracovaná hra (koncept) - Martin: "mysli aj na rozpracovany editor"
SET NAMES utf8mb4;

ALTER TABLE stolove_hry DROP CONSTRAINT ck_stolove_hry;

ALTER TABLE stolove_hry MODIFY stav TINYINT UNSIGNED NOT NULL DEFAULT 0 COMMENT '0 rozpracovaná, 1 návrh, 2 schválená';

ALTER TABLE stolove_hry ADD CONSTRAINT ck_stolove_hry CHECK (
        char_length(trim(nazov)) >= 1 AND typ BETWEEN 1 AND 4 AND stav IN (0,1,2)
    AND (rok_originalu IS NULL OR rok_originalu BETWEEN 1800 AND 2200)
    AND (rok_originalu_do IS NULL OR (rok_originalu IS NOT NULL AND rok_originalu_do BETWEEN rok_originalu AND 2200))
    AND (rok_czsk IS NULL OR (czsk_stav = 'vydane' AND rok_czsk BETWEEN 1800 AND 2200))
    AND (nahoda IS NULL OR nahoda BETWEEN 1 AND 5)
    AND (hraci_od IS NULL OR hraci_od >= 1) AND (hraci_do IS NULL OR (hraci_od IS NOT NULL AND hraci_do >= hraci_od))
    AND (minuty_od IS NULL OR minuty_od >= 1) AND (minuty_do IS NULL OR (minuty_od IS NOT NULL AND minuty_do >= minuty_od))
    AND (vek_od IS NULL OR vek_od BETWEEN 1 AND 99));

DROP FUNCTION IF EXISTS fn_stolove_hry_vidi;

CREATE FUNCTION fn_stolove_hry_vidi(p_id INT UNSIGNED, p_stav TINYINT, p_vytvoril INT UNSIGNED) RETURNS TINYINT
  READS SQL DATA
BEGIN
  RETURN IF(fn_ma_pravo(p_id, 'stolove_hry.zobrazit') = 1
    AND (p_stav = 2 OR IFNULL(p_vytvoril = p_id, 0) OR (p_stav = 1 AND fn_ma_pravo(p_id, 'stolove_hry.schvalit') = 1) OR fn_ma_pravo(p_id, 'stolove_hry.upravit') = 1), 1, 0);
END;

DROP FUNCTION IF EXISTS fn_stolove_hry_smie_upravit;

CREATE FUNCTION fn_stolove_hry_smie_upravit(p_id INT UNSIGNED, p_stav TINYINT, p_vytvoril INT UNSIGNED) RETURNS TINYINT
  READS SQL DATA
BEGIN
  -- vlastný návrh smie upravovať jeho autor, kým nie je schválený
  RETURN IF(fn_ma_pravo(p_id, 'stolove_hry.upravit') = 1
    OR (fn_ma_pravo(p_id, 'stolove_hry.navrhnut') = 1 AND p_stav IN (0, 1) AND IFNULL(p_vytvoril = p_id, 0)), 1, 0);
END;

DROP PROCEDURE IF EXISTS sp_stolove_hry_zoznam;

CREATE PROCEDURE sp_stolove_hry_zoznam(IN p_id_konajuci INT UNSIGNED, IN p_hladaj VARCHAR(100), IN p_id_druh INT UNSIGNED,
  IN p_hraci INT UNSIGNED, IN p_filter VARCHAR(10), IN p_strana INT UNSIGNED, IN p_na_stranu INT UNSIGNED)
BEGIN
  DECLARE v_upravit TINYINT;
  DECLARE v_schvalit TINYINT;
  DECLARE v_limit INT UNSIGNED;
  DECLARE v_od INT UNSIGNED;
  IF p_id_konajuci IS NULL OR fn_ma_pravo(p_id_konajuci, 'stolove_hry.zobrazit') = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRISTUP_ZAMIETNUTY';
  END IF;
  SET v_upravit = fn_ma_pravo(p_id_konajuci, 'stolove_hry.upravit');
  SET v_schvalit = fn_ma_pravo(p_id_konajuci, 'stolove_hry.schvalit');
  SET v_limit = LEAST(GREATEST(IFNULL(p_na_stranu, 20), 1), 200);
  SET v_od = (LEAST(GREATEST(IFNULL(p_strana, 1), 1), 100000) - 1) * v_limit;
  SELECT h.id, h.nazov, h.typ, h.stav, h.hraci_od, h.hraci_do, h.minuty_od, h.minuty_do, h.vek_od, h.rok_originalu, h.rok_czsk,
         IFNULL(hp.mam, 0) AS mam, IFNULL(hp.chcem, 0) AS chcem,
         (SELECT GROUP_CONCAT(d.nazov ORDER BY d.id SEPARATOR ', ') FROM stolove_hry_hry_druhy hd JOIN stolove_hry_druhy d ON d.id = hd.id_stolove_hry_druhy WHERE hd.id_stolove_hry = h.id) AS druhy,
         (SELECT p.cesta FROM stolove_hry_prilohy p WHERE p.id_stolove_hry = h.id AND p.druh = 'obrazok' ORDER BY p.hlavny DESC, p.poradie, p.id LIMIT 1) AS obrazok,
         (SELECT COUNT(*) FROM stolove_hry_vazby v WHERE v.id_stolove_hry = h.id) AS rozsireni,
         COUNT(*) OVER () AS celkom
    FROM stolove_hry h
    LEFT JOIN stolove_hry_pouzivatelia hp ON hp.id_stolove_hry = h.id AND hp.id_pouzivatelia = p_id_konajuci
   WHERE (h.stav = 2 OR v_upravit = 1 OR (h.stav = 1 AND v_schvalit = 1) OR h.id_pouzivatelia_vytvoril = p_id_konajuci)
     AND (IFNULL(p_hladaj, '') = '' OR INSTR(h.nazov, p_hladaj) > 0)
     AND (p_id_druh IS NULL OR EXISTS (SELECT 1 FROM stolove_hry_hry_druhy x WHERE x.id_stolove_hry = h.id AND x.id_stolove_hry_druhy = p_id_druh))
     AND (p_hraci IS NULL OR (h.hraci_od <= p_hraci AND IFNULL(h.hraci_do, h.hraci_od) >= p_hraci))
     AND (IFNULL(p_filter, '') = '' OR (p_filter = 'mam' AND hp.mam = 1) OR (p_filter = 'chcem' AND hp.chcem = 1) OR (p_filter = 'navrhy' AND h.stav = 1)
          OR (p_filter = 'koncepty' AND h.stav = 0 AND h.id_pouzivatelia_vytvoril = p_id_konajuci))
   ORDER BY h.nazov, h.id
   LIMIT v_od, v_limit;
END;

DROP PROCEDURE IF EXISTS sp_stolove_hry_stav;

-- 0 rozpracovaná (koncept), 1 návrh na schválenie, 2 schválená
CREATE PROCEDURE sp_stolove_hry_stav(IN p_id_konajuci INT UNSIGNED, IN p_id_hry INT UNSIGNED, IN p_stav TINYINT)
BEGIN
  DECLARE v_stav TINYINT DEFAULT NULL;
  DECLARE v_vytvoril INT UNSIGNED DEFAULT NULL;
  SELECT stav, id_pouzivatelia_vytvoril INTO v_stav, v_vytvoril FROM stolove_hry WHERE id = p_id_hry FOR UPDATE;
  IF v_stav IS NULL OR p_stav IS NULL OR p_stav NOT IN (1, 2) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  IF p_id_konajuci IS NULL OR fn_stolove_hry_vidi(p_id_konajuci, v_stav, v_vytvoril) = 0
     -- koncept smie na schválenie odoslať ten, kto ho smie upravovať; ostatné zmeny stavu len schvaľovateľ
     OR (fn_ma_pravo(p_id_konajuci, 'stolove_hry.schvalit') = 0
         AND NOT (v_stav = 0 AND p_stav = 1 AND fn_stolove_hry_smie_upravit(p_id_konajuci, v_stav, v_vytvoril) = 1)) THEN
    CALL sp_stolove_hry_zakaz(p_id_konajuci, 'stolove_hry.stav', p_id_hry);
  END IF;
  UPDATE stolove_hry SET stav = p_stav, verzia = verzia + 1 WHERE id = p_id_hry;
  CALL sp_stolove_hry_zaznam(p_id_konajuci, 'stolove_hry.stav', p_id_hry, CONCAT('stav ', p_stav));
END;
