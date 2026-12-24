-- 068: kto a kedy schválil; upravil sa nemení len zmenou stavu (Martin: "Db si bude pamatat aj kto editoval a kto schvalil a datum")
SET NAMES utf8mb4;

ALTER TABLE stolove_hry
  ADD COLUMN id_pouzivatelia_schvalil INT UNSIGNED NULL AFTER id_pouzivatelia_upravil,
  ADD COLUMN schvalene DATETIME NULL AFTER upravene,
  ADD CONSTRAINT fk_stolove_hry_schvalil FOREIGN KEY (id_pouzivatelia_schvalil) REFERENCES pouzivatelia (id) ON DELETE SET NULL;

DROP PROCEDURE IF EXISTS sp_stolove_hry_zaznam;

CREATE PROCEDURE sp_stolove_hry_zaznam(IN p_id_konajuci INT UNSIGNED, IN p_akcia VARCHAR(60), IN p_id_hry INT UNSIGNED, IN p_zmeny VARCHAR(500))
BEGIN
  UPDATE stolove_hry SET id_pouzivatelia_upravil = p_id_konajuci, upravene = NOW() WHERE id = p_id_hry AND p_akcia <> 'stolove_hry.stav';
  CALL sp_audit_zapis(p_id_konajuci, p_akcia, 'stolove_hry', p_id_hry, p_zmeny, 1);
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
  UPDATE stolove_hry SET stav = p_stav, verzia = verzia + 1, oznamenie = v_oznamit, upravene = upravene,
      id_pouzivatelia_schvalil = IF(p_stav = 2, p_id_konajuci, NULL), schvalene = IF(p_stav = 2, NOW(), NULL),
      schvalenie_poznamka = IF(p_stav = 0, NULLIF(TRIM(p_poznamka), ''), NULL)
    WHERE id = p_id_hry;
  CALL sp_stolove_hry_over_zaklad(p_id_hry);
  CALL sp_stolove_hry_zaznam(p_id_konajuci, 'stolove_hry.stav', p_id_hry, CONCAT('stav ', p_stav));
  SELECT u.email, IFNULL(NULLIF(u.zobrazene_meno, ''), u.prihlasovacie_meno) AS meno, h.nazov, h.schvalenie_poznamka AS poznamka, v_oznamit AS oznamenie
    FROM stolove_hry h JOIN pouzivatelia u ON u.id = h.id_pouzivatelia_vytvoril AND u.aktivny = 1 AND u.email_overeny_o IS NOT NULL
   WHERE h.id = p_id_hry AND v_oznamit > 0;
END;

DROP PROCEDURE IF EXISTS sp_stolove_hry_nacitaj;

CREATE PROCEDURE sp_stolove_hry_nacitaj(IN p_id_konajuci INT UNSIGNED, IN p_id_hry INT UNSIGNED)
BEGIN
  DECLARE v_vidi_zaznam TINYINT;
  CALL sp_stolove_hry_over_citat(p_id_konajuci, p_id_hry);
  -- mená a dátumy zmien vidí len ten, kto hru upravuje, schvaľuje alebo ju založil
  SET v_vidi_zaznam = (SELECT IF(fn_stolove_hry_smie_upravit(p_id_konajuci, stav, id_pouzivatelia_vytvoril) = 1 OR fn_ma_pravo(p_id_konajuci, 'stolove_hry.schvalit') = 1
      OR IFNULL(id_pouzivatelia_vytvoril = p_id_konajuci, 0), 1, 0) FROM stolove_hry WHERE id = p_id_hry);
  SELECT h.id, h.nazov, h.typ, h.stav, h.rok_originalu, h.rok_originalu_do, h.czsk_stav, h.rok_czsk, h.nahoda,
         h.hraci_od, h.hraci_do, h.minuty_od, h.minuty_do, h.vek_od, h.popis, h.verzia,
         IF(h.id_pouzivatelia_vytvoril = p_id_konajuci, 1, 0) AS moja,
         IF(h.id_pouzivatelia_vytvoril = p_id_konajuci, h.schvalenie_poznamka, NULL) AS poznamka,
         IF(v_vidi_zaznam = 1, h.vytvorene, NULL) AS vytvorene, IF(v_vidi_zaznam = 1, h.upravene, NULL) AS upravene, IF(v_vidi_zaznam = 1, h.schvalene, NULL) AS schvalene,
         IF(v_vidi_zaznam = 1, (SELECT IFNULL(NULLIF(u.zobrazene_meno, ''), u.prihlasovacie_meno) FROM pouzivatelia u WHERE u.id = h.id_pouzivatelia_vytvoril), NULL) AS vytvoril,
         IF(v_vidi_zaznam = 1, (SELECT IFNULL(NULLIF(u.zobrazene_meno, ''), u.prihlasovacie_meno) FROM pouzivatelia u WHERE u.id = h.id_pouzivatelia_upravil), NULL) AS upravil,
         IF(v_vidi_zaznam = 1, (SELECT IFNULL(NULLIF(u.zobrazene_meno, ''), u.prihlasovacie_meno) FROM pouzivatelia u WHERE u.id = h.id_pouzivatelia_schvalil), NULL) AS schvalil,
         IFNULL(hp.mam, 0) AS mam, IFNULL(hp.chcem, 0) AS chcem,
         (SELECT GROUP_CONCAT(a.nazov ORDER BY x.id SEPARATOR ', ') FROM stolove_hry_hry_autori x JOIN stolove_hry_autori a ON a.id = x.id_stolove_hry_autori WHERE x.id_stolove_hry = h.id) AS autori,
         (SELECT GROUP_CONCAT(a.nazov ORDER BY x.id SEPARATOR ', ') FROM stolove_hry_hry_vydavatelia x JOIN stolove_hry_vydavatelia a ON a.id = x.id_stolove_hry_vydavatelia WHERE x.id_stolove_hry = h.id) AS vydavatelia,
         fn_stolove_hry_smie_upravit(p_id_konajuci, h.stav, h.id_pouzivatelia_vytvoril) AS moze_upravit,
         fn_ma_pravo(p_id_konajuci, 'stolove_hry.schvalit') AS moze_schvalit,
         fn_ma_pravo(p_id_konajuci, 'stolove_hry.zmazat') AS moze_zmazat
    FROM stolove_hry h
    LEFT JOIN stolove_hry_pouzivatelia hp ON hp.id_stolove_hry = h.id AND hp.id_pouzivatelia = p_id_konajuci
   WHERE h.id = p_id_hry;
END;

INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, max_dlzka, popis)
  SELECT k.id, v.kluc, 'text', v.text, v.text, 200, 'Stolové hry: kto a kedy'
    FROM komponenty k
    JOIN (
      SELECT 'stolove_hry.zaznam.nadpis' AS kluc, 'Kto a kedy' AS text
      UNION ALL SELECT 'stolove_hry.zaznam.vytvoril', 'Vytvoril'
      UNION ALL SELECT 'stolove_hry.zaznam.upravil', 'Naposledy upravil'
      UNION ALL SELECT 'stolove_hry.zaznam.schvalil', 'Schválil'
    ) v
   WHERE k.kod = 'stolove_hry';
