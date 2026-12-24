-- 062: schvaľovanie a zverejnenie hry (Martin: "poslat na schvalenie ... po schvaleni sa publikuje naostro, bude mat o tom informaciu")
SET NAMES utf8mb4;

ALTER TABLE stolove_hry
  ADD COLUMN schvalenie_poznamka VARCHAR(500) NULL AFTER stav,
  ADD COLUMN oznamenie TINYINT UNSIGNED NOT NULL DEFAULT 0 COMMENT '1 zverejnená, 2 vrátená; autor to ešte nevidel' AFTER schvalenie_poznamka;

DROP FUNCTION IF EXISTS fn_stolove_hry_vidi;

CREATE FUNCTION fn_stolove_hry_vidi(p_id INT UNSIGNED, p_stav TINYINT, p_vytvoril INT UNSIGNED) RETURNS TINYINT
  READS SQL DATA
BEGIN
  RETURN IF(fn_ma_pravo(p_id, 'stolove_hry.zobrazit') = 1
    AND (p_stav = 2 OR IFNULL(p_vytvoril = p_id, 0) OR (p_stav = 1 AND fn_ma_pravo(p_id, 'stolove_hry.schvalit') = 1)), 1, 0);
END;

DROP FUNCTION IF EXISTS fn_stolove_hry_smie_upravit;

CREATE FUNCTION fn_stolove_hry_smie_upravit(p_id INT UNSIGNED, p_stav TINYINT, p_vytvoril INT UNSIGNED) RETURNS TINYINT
  READS SQL DATA
BEGIN
  DECLARE v_upravit TINYINT DEFAULT fn_ma_pravo(p_id, 'stolove_hry.upravit');
  -- koncept a hru na schválení upravuje autor; zverejnenú ten, kto smie upravovať; poslanú aj schvaľovateľ s právom úprav
  RETURN IF((p_stav IN (0, 1) AND IFNULL(p_vytvoril = p_id, 0) AND (v_upravit = 1 OR fn_ma_pravo(p_id, 'stolove_hry.navrhnut') = 1))
    OR (p_stav = 2 AND v_upravit = 1)
    OR (p_stav = 1 AND v_upravit = 1 AND fn_ma_pravo(p_id, 'stolove_hry.schvalit') = 1), 1, 0);
END;

DROP PROCEDURE IF EXISTS sp_stolove_hry_zoznam;

CREATE PROCEDURE sp_stolove_hry_zoznam(IN p_id_konajuci INT UNSIGNED, IN p_hladaj VARCHAR(100), IN p_id_druh INT UNSIGNED,
  IN p_hraci INT UNSIGNED, IN p_filter VARCHAR(10), IN p_strana INT UNSIGNED, IN p_na_stranu INT UNSIGNED)
BEGIN
  DECLARE v_schvalit TINYINT;
  DECLARE v_limit INT UNSIGNED;
  DECLARE v_od INT UNSIGNED;
  IF p_id_konajuci IS NULL OR fn_ma_pravo(p_id_konajuci, 'stolove_hry.zobrazit') = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRISTUP_ZAMIETNUTY';
  END IF;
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
   WHERE (h.stav = 2 OR (h.stav = 1 AND v_schvalit = 1) OR h.id_pouzivatelia_vytvoril = p_id_konajuci)
     AND (IFNULL(p_hladaj, '') = '' OR INSTR(h.nazov, p_hladaj) > 0)
     AND (p_id_druh IS NULL OR EXISTS (SELECT 1 FROM stolove_hry_hry_druhy x WHERE x.id_stolove_hry = h.id AND x.id_stolove_hry_druhy = p_id_druh))
     AND (p_hraci IS NULL OR (h.hraci_od <= p_hraci AND IFNULL(h.hraci_do, h.hraci_od) >= p_hraci))
     AND (IFNULL(p_filter, '') = '' OR (p_filter = 'mam' AND hp.mam = 1) OR (p_filter = 'chcem' AND hp.chcem = 1) OR (p_filter = 'navrhy' AND h.stav = 1)
          OR (p_filter = 'koncepty' AND h.stav = 0 AND h.id_pouzivatelia_vytvoril = p_id_konajuci))
   ORDER BY h.nazov, h.id
   LIMIT v_od, v_limit;
END;

DROP PROCEDURE IF EXISTS sp_stolove_hry_nacitaj;

CREATE PROCEDURE sp_stolove_hry_nacitaj(IN p_id_konajuci INT UNSIGNED, IN p_id_hry INT UNSIGNED)
BEGIN
  CALL sp_stolove_hry_over_citat(p_id_konajuci, p_id_hry);
  SELECT h.id, h.nazov, h.typ, h.stav, h.rok_originalu, h.rok_originalu_do, h.czsk_stav, h.rok_czsk, h.nahoda,
         h.hraci_od, h.hraci_do, h.minuty_od, h.minuty_do, h.vek_od, h.popis, h.verzia,
         IF(h.id_pouzivatelia_vytvoril = p_id_konajuci, 1, 0) AS moja,
         IF(h.id_pouzivatelia_vytvoril = p_id_konajuci, h.schvalenie_poznamka, NULL) AS poznamka,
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

DROP PROCEDURE IF EXISTS sp_stolove_hry_stav;

-- 0 rozpracovaná, 1 na schválení, 2 zverejnená. Autor odosiela na schválenie, schvaľovateľ zverejní alebo vráti s poznámkou.
-- Pri zverejnení alebo vrátení cudzej hry vráti riadok s údajmi na e-mail autorovi.
CREATE PROCEDURE sp_stolove_hry_stav(IN p_id_konajuci INT UNSIGNED, IN p_id_hry INT UNSIGNED, IN p_stav TINYINT, IN p_poznamka VARCHAR(600))
BEGIN
  DECLARE v_stav TINYINT DEFAULT NULL;
  DECLARE v_vytvoril INT UNSIGNED DEFAULT NULL;
  DECLARE v_schvalit TINYINT;
  DECLARE v_oznamit TINYINT DEFAULT 0;
  SELECT stav, id_pouzivatelia_vytvoril INTO v_stav, v_vytvoril FROM stolove_hry WHERE id = p_id_hry FOR UPDATE;
  IF v_stav IS NULL OR p_stav IS NULL OR p_stav NOT IN (0, 1, 2) OR p_stav = v_stav OR CHAR_LENGTH(IFNULL(p_poznamka, '')) > 500 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  SET v_schvalit = fn_ma_pravo(p_id_konajuci, 'stolove_hry.schvalit');
  IF p_id_konajuci IS NULL OR fn_stolove_hry_vidi(p_id_konajuci, v_stav, v_vytvoril) = 0
     OR NOT ((p_stav = 1 AND v_stav = 0 AND fn_stolove_hry_smie_upravit(p_id_konajuci, v_stav, v_vytvoril) = 1)
             OR (v_schvalit = 1 AND p_stav IN (0, 2))) THEN
    CALL sp_stolove_hry_zakaz(p_id_konajuci, 'stolove_hry.stav', p_id_hry);
  END IF;
  SET v_oznamit = IF(p_stav <> 1 AND v_vytvoril IS NOT NULL AND v_vytvoril <> p_id_konajuci, IF(p_stav = 2, 1, 2), 0);
  UPDATE stolove_hry SET stav = p_stav, verzia = verzia + 1, oznamenie = v_oznamit,
      schvalenie_poznamka = IF(p_stav = 0, NULLIF(TRIM(p_poznamka), ''), NULL)
    WHERE id = p_id_hry;
  CALL sp_stolove_hry_zaznam(p_id_konajuci, 'stolove_hry.stav', p_id_hry, CONCAT('stav ', p_stav));
  SELECT u.email, IFNULL(NULLIF(u.zobrazene_meno, ''), u.prihlasovacie_meno) AS meno, h.nazov, h.schvalenie_poznamka AS poznamka, v_oznamit AS oznamenie
    FROM stolove_hry h JOIN pouzivatelia u ON u.id = h.id_pouzivatelia_vytvoril AND u.aktivny = 1 AND u.email_overeny_o IS NOT NULL
   WHERE h.id = p_id_hry AND v_oznamit > 0;
END;

DROP PROCEDURE IF EXISTS sp_stolove_hry_oznamenia;

CREATE PROCEDURE sp_stolove_hry_oznamenia(IN p_id_konajuci INT UNSIGNED)
BEGIN
  SELECT id, nazov, oznamenie, schvalenie_poznamka AS poznamka FROM stolove_hry
   WHERE id_pouzivatelia_vytvoril = p_id_konajuci AND oznamenie > 0 AND fn_ma_pravo(p_id_konajuci, 'stolove_hry.zobrazit') = 1
   ORDER BY upravene DESC LIMIT 20;
END;

DROP PROCEDURE IF EXISTS sp_stolove_hry_precitane;

CREATE PROCEDURE sp_stolove_hry_precitane(IN p_id_konajuci INT UNSIGNED, IN p_id_hry INT UNSIGNED)
BEGIN
  UPDATE stolove_hry SET oznamenie = 0, upravene = upravene WHERE id = p_id_hry AND id_pouzivatelia_vytvoril = p_id_konajuci;
END;

INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, max_dlzka, popis)
  SELECT k.id, v.kluc, v.typ, v.text, v.text, 1000, 'Stolové hry: schvaľovanie'
    FROM komponenty k
    JOIN (
      SELECT 'stolove_hry.zverejnena' AS kluc, 'hlaska' AS typ, 'Vaša hra {hra} je zverejnená.' AS text
      UNION ALL SELECT 'stolove_hry.vratena', 'hlaska', 'Vaša hra {hra} bola vrátená na dopracovanie.'
      UNION ALL SELECT 'stolove_hry.vratit', 'text', 'Vrátiť autorovi'
      UNION ALL SELECT 'stolove_hry.poznamka', 'text', 'Poznámka pre autora'
      UNION ALL SELECT 'stolove_hry.poslana', 'hlaska', 'Hra je poslaná na schválenie.'
      UNION ALL SELECT 'stolove_hry.email.zverejnena.predmet', 'email_predmet', 'Vaša hra je zverejnená'
      UNION ALL SELECT 'stolove_hry.email.zverejnena.telo', 'email_telo', 'Dobrý deň, {meno},\n\nvaša hra {hra} bola schválená a je zverejnená.'
      UNION ALL SELECT 'stolove_hry.email.vratena.predmet', 'email_predmet', 'Vaša hra bola vrátená na dopracovanie'
      UNION ALL SELECT 'stolove_hry.email.vratena.telo', 'email_telo', 'Dobrý deň, {meno},\n\nhra {hra} bola vrátená na dopracovanie.\n\nPoznámka: {poznamka}'
    ) v
   WHERE k.kod = 'stolove_hry';

UPDATE texty SET parametre = IF(kluc LIKE '%.vratena.telo', 'meno,hra,poznamka', IF(kluc LIKE '%.telo', 'meno,hra', 'hra'))
 WHERE kluc LIKE 'stolove\_hry.%' AND text LIKE '%{%';

UPDATE texty SET text = 'Vrátiť na dopracovanie', predvoleny_text = 'Vrátiť na dopracovanie' WHERE kluc = 'stolove_hry.do_navrhu';
