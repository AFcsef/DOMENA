-- 086: neprihlásený vidí na hlavnej stránke schválené a zverejnené hry a rozšírenia (Martin 25. 12.)
SET NAMES utf8mb4;

-- verejné zobrazenie platí len pri zapnutom module
CREATE OR REPLACE FUNCTION fn_stolove_hry_verejne() RETURNS TINYINT
  READS SQL DATA
BEGIN
  RETURN EXISTS (SELECT 1 FROM komponenty WHERE kod = 'stolove_hry' AND aktivny = 1);
END;

CREATE OR REPLACE FUNCTION fn_stolove_hry_vidi(p_id INT UNSIGNED, p_stav TINYINT, p_vytvoril INT UNSIGNED) RETURNS TINYINT
  READS SQL DATA
BEGIN
  -- neprihlásený: len zverejnené (schválené) hry
  IF p_id IS NULL THEN
    RETURN IF(p_stav = 2 AND fn_stolove_hry_verejne() = 1, 1, 0);
  END IF;
  RETURN IF(fn_ma_pravo(p_id, 'stolove_hry.zobrazit') = 1
    AND (p_stav = 2 OR IFNULL(p_vytvoril = p_id, 0) OR (p_stav = 1 AND fn_ma_pravo(p_id, 'stolove_hry.schvalit') = 1)), 1, 0);
END;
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
  SELECT h.id, h.nazov, h.typ, h.stav, h.hraci_od, h.hraci_do, h.minuty_od, h.minuty_do, h.vek_od, h.rok_originalu, h.rok_czsk,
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
     AND (IFNULL(p_filter, '') = '' OR (p_filter = 'mam' AND hp.mam = 1) OR (p_filter = 'chcem' AND hp.chcem = 1) OR (p_filter = 'navrhy' AND h.stav = 1)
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

CREATE OR REPLACE PROCEDURE sp_stolove_hry_subor(IN p_id_konajuci INT UNSIGNED, IN p_cesta VARCHAR(600))
BEGIN
  IF p_id_konajuci IS NOT NULL AND fn_ma_pravo(p_id_konajuci, 'stolove_hry.zobrazit') = 0 THEN
    CALL sp_stolove_hry_zakaz(p_id_konajuci, 'stolove_hry.subor', NULL);
  END IF;
  SELECT p.nazov
    FROM stolove_hry_prilohy p JOIN stolove_hry h ON h.id = p.id_stolove_hry
   WHERE p.cesta = p_cesta AND p.ulozisko = 'server' AND fn_stolove_hry_vidi(p_id_konajuci, h.stav, h.id_pouzivatelia_vytvoril) = 1
   LIMIT 1;
END;

CREATE OR REPLACE PROCEDURE sp_stolove_hry_druhy(IN p_id_konajuci INT UNSIGNED)
BEGIN
  IF IF(p_id_konajuci IS NULL, fn_stolove_hry_verejne(), fn_ma_pravo(p_id_konajuci, 'stolove_hry.zobrazit')) = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRISTUP_ZAMIETNUTY';
  END IF;
  SELECT id, nazov, popis FROM stolove_hry_druhy WHERE aktivny = 1 ORDER BY id LIMIT 100;
END;

CREATE OR REPLACE PROCEDURE sp_stolove_hry_rozsahy(IN p_id_konajuci INT UNSIGNED)
BEGIN
  IF IF(p_id_konajuci IS NULL, fn_stolove_hry_verejne(), fn_ma_pravo(p_id_konajuci, 'stolove_hry.zobrazit') = 1 OR fn_ma_pravo(p_id_konajuci, 'stolove_hry.upravit_rozsahy') = 1) = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRISTUP_ZAMIETNUTY';
  END IF;
  SELECT kluc, zoznam, hodnota, predvolena, min_hodnota, max_hodnota, verzia FROM stolove_hry_rozsahy ORDER BY poradie, id LIMIT 100;
END;
