-- 063: zverejnenie "len pre mňa" (Martin: "zverejnena aj bez schvalenia ale uvidi ju len on")
SET NAMES utf8mb4;

ALTER TABLE stolove_hry DROP CONSTRAINT ck_stolove_hry;

ALTER TABLE stolove_hry ADD CONSTRAINT ck_stolove_hry CHECK (
        char_length(trim(nazov)) >= 1 AND typ BETWEEN 1 AND 4 AND stav IN (0,1,2,3)
    AND (rok_originalu IS NULL OR rok_originalu BETWEEN 1800 AND 2200)
    AND (rok_originalu_do IS NULL OR (rok_originalu IS NOT NULL AND rok_originalu_do BETWEEN rok_originalu AND 2200))
    AND (rok_czsk IS NULL OR (czsk_stav = 'vydane' AND rok_czsk BETWEEN 1800 AND 2200))
    AND (nahoda IS NULL OR nahoda BETWEEN 1 AND 5)
    AND (hraci_od IS NULL OR hraci_od >= 1) AND (hraci_do IS NULL OR (hraci_od IS NOT NULL AND hraci_do >= hraci_od))
    AND (minuty_od IS NULL OR minuty_od >= 1) AND (minuty_do IS NULL OR (minuty_od IS NOT NULL AND minuty_do >= minuty_od))
    AND (vek_od IS NULL OR vek_od BETWEEN 1 AND 99));

ALTER TABLE stolove_hry MODIFY stav TINYINT UNSIGNED NOT NULL DEFAULT 0 COMMENT '0 rozpracovaná, 1 na schválení, 2 zverejnená, 3 len pre autora';

DROP FUNCTION IF EXISTS fn_stolove_hry_smie_upravit;

CREATE FUNCTION fn_stolove_hry_smie_upravit(p_id INT UNSIGNED, p_stav TINYINT, p_vytvoril INT UNSIGNED) RETURNS TINYINT
  READS SQL DATA
BEGIN
  DECLARE v_upravit TINYINT DEFAULT fn_ma_pravo(p_id, 'stolove_hry.upravit');
  -- koncept a hru na schválení upravuje autor; zverejnenú ten, kto smie upravovať; poslanú aj schvaľovateľ s právom úprav
  RETURN IF((p_stav IN (0, 1, 3) AND IFNULL(p_vytvoril = p_id, 0) AND (v_upravit = 1 OR fn_ma_pravo(p_id, 'stolove_hry.navrhnut') = 1))
    OR (p_stav = 2 AND v_upravit = 1)
    OR (p_stav = 1 AND v_upravit = 1 AND fn_ma_pravo(p_id, 'stolove_hry.schvalit') = 1), 1, 0);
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
  CALL sp_stolove_hry_zaznam(p_id_konajuci, 'stolove_hry.stav', p_id_hry, CONCAT('stav ', p_stav));
  SELECT u.email, IFNULL(NULLIF(u.zobrazene_meno, ''), u.prihlasovacie_meno) AS meno, h.nazov, h.schvalenie_poznamka AS poznamka, v_oznamit AS oznamenie
    FROM stolove_hry h JOIN pouzivatelia u ON u.id = h.id_pouzivatelia_vytvoril AND u.aktivny = 1 AND u.email_overeny_o IS NOT NULL
   WHERE h.id = p_id_hry AND v_oznamit > 0;
END;

INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, max_dlzka, popis)
  SELECT k.id, v.kluc, v.typ, v.text, v.text, 600, 'Stolové hry: zverejnenie len pre mňa'
    FROM komponenty k
    JOIN (
      SELECT 'stolove_hry.stav.len_pre_mna' AS kluc, 'text' AS typ, 'len pre mňa' AS text
      UNION ALL SELECT 'stolove_hry.len_pre_mna', 'text', 'Zverejniť len pre mňa'
      UNION ALL SELECT 'stolove_hry.spat_koncept', 'text', 'Vrátiť medzi rozpracované'
    ) v
   WHERE k.kod = 'stolove_hry';
