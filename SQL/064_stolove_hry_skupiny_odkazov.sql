-- 064: vlastný nadpis skupiny odkazov (Martin: "pri odkazoch moznost pridania nadpisu napr. pocitacove verzie")
SET NAMES utf8mb4;

ALTER TABLE stolove_hry_prilohy ADD COLUMN skupina VARCHAR(150) NULL AFTER nazov;

DROP PROCEDURE IF EXISTS sp_stolove_hry_priloha_uloz;

CREATE PROCEDURE sp_stolove_hry_priloha_uloz(IN p_id_konajuci INT UNSIGNED, IN p_id_hry INT UNSIGNED, IN p_id INT UNSIGNED,
  IN p_druh VARCHAR(12), IN p_nazov VARCHAR(400), IN p_cesta VARCHAR(600), IN p_jazyk VARCHAR(20), IN p_hlavny TINYINT, IN p_skupina VARCHAR(400))
BEGIN
  DECLARE EXIT HANDLER FOR 4025, 1264, 1265, 1366, 1406
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  CALL sp_stolove_hry_over_upravu(p_id_konajuci, p_id_hry, 'stolove_hry.priloha_uloz');
  IF p_druh IS NULL OR p_druh NOT IN ('obrazok', 'odkaz', 'video', 'subor', 'pocitacova') OR IFNULL(p_hlavny, 0) NOT IN (0, 1) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  IF p_hlavny = 1 THEN
    UPDATE stolove_hry_prilohy SET hlavny = 0 WHERE id_stolove_hry = p_id_hry;
  END IF;
  IF p_id IS NULL THEN
    IF (SELECT COUNT(*) FROM stolove_hry_prilohy WHERE id_stolove_hry = p_id_hry) >= 200 THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRILIS_VELA';
    END IF;
    INSERT INTO stolove_hry_prilohy (id_stolove_hry, druh, nazov, cesta, jazyk, hlavny, skupina, id_pouzivatelia_vytvoril, poradie)
      SELECT p_id_hry, p_druh, TRIM(p_nazov), TRIM(p_cesta), NULLIF(TRIM(p_jazyk), ''), IFNULL(p_hlavny, 0), NULLIF(TRIM(p_skupina), ''), p_id_konajuci, IFNULL(MAX(poradie), 0) + 10
        FROM stolove_hry_prilohy WHERE id_stolove_hry = p_id_hry;
  ELSE
    UPDATE stolove_hry_prilohy SET druh = p_druh, nazov = TRIM(p_nazov), cesta = TRIM(p_cesta), jazyk = NULLIF(TRIM(p_jazyk), ''), hlavny = IFNULL(p_hlavny, 0), skupina = NULLIF(TRIM(p_skupina), '')
     WHERE id = p_id AND id_stolove_hry = p_id_hry;
  END IF;
  CALL sp_stolove_hry_zaznam(p_id_konajuci, 'stolove_hry.priloha_uloz', p_id_hry, NULL);
END;

DROP PROCEDURE IF EXISTS sp_stolove_hry_casti;

CREATE PROCEDURE sp_stolove_hry_casti(IN p_id_konajuci INT UNSIGNED, IN p_id_hry INT UNSIGNED, IN p_cast VARCHAR(12))
BEGIN
  CALL sp_stolove_hry_over_citat(p_id_konajuci, p_id_hry);
  IF p_cast = 'komponenty' THEN
    SELECT id, id_stolove_hry_komponenty AS id_nad, druh, nazov, pocet, viac_nez, poradie
      FROM stolove_hry_komponenty WHERE id_stolove_hry = p_id_hry ORDER BY poradie, id LIMIT 500;
  ELSEIF p_cast = 'sekcie' THEN
    SELECT id, nadpis, uvod, stlpce FROM stolove_hry_sekcie WHERE id_stolove_hry = p_id_hry ORDER BY poradie, id LIMIT 100;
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
    SELECT v.id, 1 AS smer, h.id AS id_hry, h.nazov, IFNULL(h.rok_czsk, h.rok_originalu) AS rok
      FROM stolove_hry_vazby v JOIN stolove_hry h ON h.id = v.id_stolove_hry_rozsirenie
     WHERE v.id_stolove_hry = p_id_hry AND fn_stolove_hry_vidi(p_id_konajuci, h.stav, h.id_pouzivatelia_vytvoril) = 1
    UNION ALL
    SELECT v.id, 0, h.id, h.nazov, IFNULL(h.rok_czsk, h.rok_originalu)
      FROM stolove_hry_vazby v JOIN stolove_hry h ON h.id = v.id_stolove_hry
     WHERE v.id_stolove_hry_rozsirenie = p_id_hry AND fn_stolove_hry_vidi(p_id_konajuci, h.stav, h.id_pouzivatelia_vytvoril) = 1
     ORDER BY smer DESC, rok, nazov LIMIT 200;
  ELSEIF p_cast = 'druhy' THEN
    SELECT d.id, d.nazov, d.popis FROM stolove_hry_hry_druhy x JOIN stolove_hry_druhy d ON d.id = x.id_stolove_hry_druhy
     WHERE x.id_stolove_hry = p_id_hry ORDER BY d.id LIMIT 100;
  ELSE
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
END;

INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, max_dlzka, popis)
  SELECT k.id, v.kluc, 'text', v.text, v.text, 600, 'Stolové hry: nadpis skupiny odkazov'
    FROM komponenty k
    JOIN (
      SELECT 'stolove_hry.pole.skupina' AS kluc, 'Vlastný nadpis skupiny' AS text
      UNION ALL SELECT 'stolove_hry.skupina_popis', 'Odkazy, videá a súbory s rovnakým nadpisom sa na stránke zobrazia spolu, napríklad Počítačové verzie. Bez nadpisu sa zaradia podľa druhu.'
    ) v
   WHERE k.kod = 'stolove_hry';
