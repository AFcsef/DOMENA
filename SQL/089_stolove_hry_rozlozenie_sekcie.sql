-- 089: rozloženie sekcie v popise hry: obrázok položky vedľa textu ako v pôvodnom webe (Martin 25. 12.)
SET NAMES utf8mb4;

ALTER TABLE stolove_hry_sekcie ADD COLUMN IF NOT EXISTS obrazok_vedla TINYINT UNSIGNED NOT NULL DEFAULT 1 AFTER stlpce;
CREATE OR REPLACE PROCEDURE sp_stolove_hry_sekcia_uloz(IN p_id_konajuci INT UNSIGNED, IN p_id_hry INT UNSIGNED, IN p_id INT UNSIGNED,
  IN p_nadpis VARCHAR(400), IN p_uvod TEXT, IN p_stlpce TINYINT, IN p_obrazok_vedla TINYINT)
BEGIN
  DECLARE EXIT HANDLER FOR 4025, 1264, 1366, 1406
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  CALL sp_stolove_hry_over_upravu(p_id_konajuci, p_id_hry, 'stolove_hry.sekcia_uloz');
  IF p_id IS NULL THEN
    IF (SELECT COUNT(*) FROM stolove_hry_sekcie WHERE id_stolove_hry = p_id_hry) >= 50 THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRILIS_VELA';
    END IF;
    INSERT INTO stolove_hry_sekcie (id_stolove_hry, nadpis, uvod, stlpce, obrazok_vedla, poradie)
      SELECT p_id_hry, TRIM(p_nadpis), NULLIF(TRIM(p_uvod), ''), IFNULL(p_stlpce, 1), IF(IFNULL(p_obrazok_vedla, 1) = 1, 1, 0), IFNULL(MAX(poradie), 0) + 10
        FROM stolove_hry_sekcie WHERE id_stolove_hry = p_id_hry;
  ELSE
    UPDATE stolove_hry_sekcie SET nadpis = TRIM(p_nadpis), uvod = NULLIF(TRIM(p_uvod), ''), stlpce = IFNULL(p_stlpce, 1), obrazok_vedla = IF(IFNULL(p_obrazok_vedla, 1) = 1, 1, 0)
     WHERE id = p_id AND id_stolove_hry = p_id_hry;
  END IF;
  CALL sp_stolove_hry_zaznam(p_id_konajuci, 'stolove_hry.sekcia_uloz', p_id_hry, NULL);
END;

CREATE OR REPLACE PROCEDURE sp_stolove_hry_casti(IN p_id_konajuci INT UNSIGNED, IN p_id_hry INT UNSIGNED, IN p_cast VARCHAR(12))
BEGIN
  CALL sp_stolove_hry_over_citat(p_id_konajuci, p_id_hry);
  IF p_cast = 'komponenty' THEN
    SELECT id, id_stolove_hry_komponenty AS id_nad, druh, nazov, pocet, viac_nez, poradie
      FROM stolove_hry_komponenty WHERE id_stolove_hry = p_id_hry ORDER BY poradie, id LIMIT 500;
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
           (SELECT p.cesta FROM stolove_hry_prilohy p WHERE p.id_stolove_hry = h.id AND p.druh = 'obrazok' ORDER BY p.hlavny DESC, p.poradie, p.id LIMIT 1) AS obrazok
      FROM stolove_hry_vazby v JOIN stolove_hry h ON h.id = v.id_stolove_hry_rozsirenie
     WHERE v.id_stolove_hry = p_id_hry AND fn_stolove_hry_vidi(p_id_konajuci, h.stav, h.id_pouzivatelia_vytvoril) = 1
    UNION ALL
    SELECT v.id, 0, h.id, h.nazov, IFNULL(h.rok_czsk, h.rok_originalu),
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

INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, max_dlzka, popis)
  SELECT k.id, 'stolove_hry.obrazok_vedla', 'text', 'Obrázok vedľa textu', 'Obrázok vedľa textu', 200, 'Stolové hry: rozloženie sekcie'
    FROM komponenty k WHERE k.kod = 'stolove_hry';
