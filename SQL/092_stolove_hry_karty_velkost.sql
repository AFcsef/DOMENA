-- 092: nový vzhľad kariet hier (schválený návrh) a veľkosť obrázkov (Martin 25. 12.)
SET NAMES utf8mb4;

-- osobná voľba veľkosti obrázkov; bez záznamu platí predvolená zo správy
CREATE TABLE IF NOT EXISTS stolove_hry_zobrazenie (
  id_pouzivatelia INT UNSIGNED NOT NULL PRIMARY KEY,
  velkost TINYINT UNSIGNED NULL,
  stlpce TINYINT UNSIGNED NULL,
  upravene DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  CONSTRAINT fk_stolove_hry_zobrazenie_pouzivatelia FOREIGN KEY (id_pouzivatelia) REFERENCES pouzivatelia (id) ON DELETE CASCADE,
  CONSTRAINT ck_stolove_hry_zobrazenie CHECK ((velkost IS NULL OR velkost BETWEEN 1 AND 3) AND (stlpce IS NULL OR stlpce BETWEEN 1 AND 2))
);

CREATE OR REPLACE PROCEDURE sp_stolove_hry_zobrazenie(IN p_id_konajuci INT UNSIGNED)
BEGIN
  SELECT velkost, stlpce FROM stolove_hry_zobrazenie WHERE id_pouzivatelia = p_id_konajuci;
END;

CREATE OR REPLACE PROCEDURE sp_stolove_hry_zobrazenie_uloz(IN p_id_konajuci INT UNSIGNED, IN p_velkost INT, IN p_stlpce INT)
BEGIN
  IF p_id_konajuci IS NULL OR fn_ma_pravo(p_id_konajuci, 'stolove_hry.zobrazit') = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRISTUP_ZAMIETNUTY';
  END IF;
  IF (p_velkost IS NOT NULL AND p_velkost NOT BETWEEN 1 AND 3) OR (p_stlpce IS NOT NULL AND p_stlpce NOT BETWEEN 1 AND 2) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  INSERT INTO stolove_hry_zobrazenie (id_pouzivatelia, velkost, stlpce) VALUES (p_id_konajuci, p_velkost, p_stlpce)
    ON DUPLICATE KEY UPDATE velkost = IFNULL(p_velkost, velkost), stlpce = IFNULL(p_stlpce, stlpce);
END;

INSERT INTO stolove_hry_rozsahy (kluc, zoznam, hodnota, predvolena, min_hodnota, max_hodnota, poradie) VALUES
  ('nahlady_velkost', 0, '2', '2', 1, 3, 80),
  ('nahlady_stlpce', 0, '1', '1', 1, 2, 90);

INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, max_dlzka, popis)
  SELECT id_komponenty, 'stolove_hry.karta.rok', typ, 'rok', 'rok', 200, 'Stolové hry: hlavná stránka' FROM texty WHERE kluc = 'stolove_hry.filter_vek' AND jazyk = 'sk' AND verzia = 1;
INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, max_dlzka, popis)
  SELECT id_komponenty, 'stolove_hry.velkost_nahladov', typ, 'Veľkosť náhľadov', 'Veľkosť náhľadov', 200, 'Stolové hry: hlavná stránka' FROM texty WHERE kluc = 'stolove_hry.filter_vek' AND jazyk = 'sk' AND verzia = 1;
INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, max_dlzka, popis)
  SELECT id_komponenty, 'stolove_hry.stlpce_jeden', typ, '1 stĺpec', '1 stĺpec', 200, 'Stolové hry: hlavná stránka' FROM texty WHERE kluc = 'stolove_hry.filter_vek' AND jazyk = 'sk' AND verzia = 1;
INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, max_dlzka, popis)
  SELECT id_komponenty, 'stolove_hry.stlpce_dva', typ, '2 stĺpce', '2 stĺpce', 200, 'Stolové hry: hlavná stránka' FROM texty WHERE kluc = 'stolove_hry.filter_vek' AND jazyk = 'sk' AND verzia = 1;
INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, max_dlzka, popis)
  SELECT id_komponenty, 'stolove_hry.rozsah.nahlady_velkost', typ, 'Predvolená veľkosť obrázkov na PC (1 malé, 2 stredné, 3 veľké)', 'Predvolená veľkosť obrázkov na PC (1 malé, 2 stredné, 3 veľké)', 200, 'Stolové hry: nastavenia' FROM texty WHERE kluc = 'stolove_hry.filter_vek' AND jazyk = 'sk' AND verzia = 1;
INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, max_dlzka, popis)
  SELECT id_komponenty, 'stolove_hry.rozsah.nahlady_stlpce', typ, 'Predvolený počet stĺpcov na telefóne (1 alebo 2)', 'Predvolený počet stĺpcov na telefóne (1 alebo 2)', 200, 'Stolové hry: nastavenia' FROM texty WHERE kluc = 'stolove_hry.filter_vek' AND jazyk = 'sk' AND verzia = 1;

CREATE OR REPLACE PROCEDURE sp_stolove_hry_zoznam(IN p_id_konajuci INT UNSIGNED, IN p_hladaj VARCHAR(100), IN p_druhy VARCHAR(500),
  IN p_hraci INT UNSIGNED, IN p_filter VARCHAR(10), IN p_strana INT UNSIGNED, IN p_na_stranu INT UNSIGNED,
  IN p_vlastnici VARCHAR(1000), IN p_vsetci TINYINT, IN p_minuty INT UNSIGNED, IN p_vek INT UNSIGNED, IN p_nahoda INT UNSIGNED,
  IN p_polozky TINYINT, IN p_druh_jeden TINYINT, IN p_hraci_max INT UNSIGNED, IN p_minuty_nad TINYINT)
BEGIN
  DECLARE v_schvalit TINYINT;
  DECLARE v_limit INT UNSIGNED;
  DECLARE v_od INT UNSIGNED;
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
  SET v_schvalit = fn_ma_pravo(p_id_konajuci, 'stolove_hry.schvalit');
  SET v_limit = LEAST(GREATEST(IFNULL(p_na_stranu, 20), 1), 200);
  SET v_od = (LEAST(GREATEST(IFNULL(p_strana, 1), 1), 100000) - 1) * v_limit;
  SELECT h.id, h.nazov, h.typ, h.stav, h.hraci_od, h.hraci_do, h.minuty_od, h.minuty_do, h.vek_od, h.rok_originalu, h.rok_czsk, h.nahoda,
         IFNULL(hp.mam, 0) AS mam, IFNULL(hp.chcem, 0) AS chcem,
         (SELECT p.cesta FROM stolove_hry_prilohy p WHERE p.id_stolove_hry = h.id AND p.druh = 'obrazok' ORDER BY p.hlavny DESC, p.poradie, p.id LIMIT 1) AS obrazok,
         (SELECT COUNT(*) FROM stolove_hry_vazby v JOIN stolove_hry r ON r.id = v.id_stolove_hry_rozsirenie
           WHERE v.id_stolove_hry = h.id AND fn_stolove_hry_vidi(p_id_konajuci, r.stav, r.id_pouzivatelia_vytvoril) = 1) AS rozsireni,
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
         COUNT(*) OVER () AS celkom
    FROM stolove_hry h
    LEFT JOIN stolove_hry_pouzivatelia hp ON hp.id_stolove_hry = h.id AND hp.id_pouzivatelia = p_id_konajuci
   WHERE (h.stav = 2 OR (h.stav = 1 AND v_schvalit = 1) OR h.id_pouzivatelia_vytvoril = p_id_konajuci)
     -- 1 základné hry, 2 rozšírenia a doplnky, 3 všetko
     AND (IFNULL(p_polozky, 3) = 3 OR (p_polozky = 1 AND h.typ = 1) OR (p_polozky = 2 AND h.typ <> 1))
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
     AND (IFNULL(p_filter, '') = '' OR (p_filter = 'mam' AND hp.mam = 1) OR (p_filter = 'chcem' AND hp.chcem = 1) OR (p_filter = 'mam_chcem' AND (hp.mam = 1 OR hp.chcem = 1)) OR (p_filter = 'navrhy' AND h.stav = 1)
          OR (p_filter = 'koncepty' AND h.stav = 0 AND h.id_pouzivatelia_vytvoril = p_id_konajuci))
     -- vlastníci: stačí jeden z vybraných, alebo (p_vsetci = 1) ju musia mať všetci
     AND (p_vlastnici IS NULL OR (SELECT COUNT(*) FROM stolove_hry_pouzivatelia o JOIN pouzivatelia u ON u.id = o.id_pouzivatelia AND u.aktivny = 1
            WHERE o.id_stolove_hry = h.id AND o.mam = 1
              AND o.id_pouzivatelia IN (SELECT t.v FROM JSON_TABLE(p_vlastnici, '$[*]' COLUMNS (v INT PATH '$')) t))
          >= IF(p_vsetci = 1, JSON_LENGTH(p_vlastnici), 1))
   ORDER BY IF(h.typ = 1, h.nazov, REGEXP_REPLACE(h.nazov, '[0-9]+[.] ?roz.*$', '')),
            IF(h.nazov RLIKE '[0-9]+[.] ?roz', CAST(REGEXP_SUBSTR(h.nazov, '[0-9]+(?=[.] ?roz)') AS UNSIGNED), 0), h.nazov, h.id
   LIMIT v_od, v_limit;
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
