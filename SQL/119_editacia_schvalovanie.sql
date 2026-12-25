-- 119: editácia so schvaľovaním: pracovná kópia zverejnenej hry, priebeh žiadosti, história verzií
SET NAMES utf8mb4;

ALTER TABLE stolove_hry
  ADD COLUMN IF NOT EXISTS id_stolove_hry_povodna INT UNSIGNED NULL,
  ADD COLUMN IF NOT EXISTS povodna_verzia INT UNSIGNED NULL,
  ADD INDEX IF NOT EXISTS ix_stolove_hry_povodna (id_stolove_hry_povodna),
  DROP INDEX IF EXISTS uq_stolove_hry_nazov,
  ADD INDEX IF NOT EXISTS ix_stolove_hry_nazov (nazov),
  DROP INDEX IF EXISTS uq_stolove_hry_nazov_kluc,
  DROP COLUMN IF EXISTS nazov_kluc;

ALTER TABLE stolove_hry
  ADD COLUMN IF NOT EXISTS nazov_kluc VARCHAR(150) GENERATED ALWAYS AS (IF(id_stolove_hry_povodna IS NULL, REPLACE(REPLACE(REPLACE(nazov, ' ', ''), CHAR(9 USING utf8mb3), ''), CONVERT(X'C2A0' USING utf8mb3), ''), NULL)) STORED,
  ADD UNIQUE INDEX IF NOT EXISTS uq_stolove_hry_nazov_kluc (nazov_kluc);

CREATE TABLE IF NOT EXISTS stolove_hry_priebeh (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
  id_stolove_hry INT UNSIGNED NOT NULL,
  id_pouzivatelia INT UNSIGNED NULL,
  id_pouzivatelia_autor INT UNSIGNED NULL,
  druh ENUM('odoslane','vratene','schvalene','stiahnute') NOT NULL,
  poznamka VARCHAR(500) NULL,
  videne TINYINT(1) NOT NULL DEFAULT 0,
  vytvorene DATETIME NOT NULL DEFAULT current_timestamp(),
  upravene DATETIME NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  KEY ix_stolove_hry_priebeh_hra (id_stolove_hry),
  KEY ix_stolove_hry_priebeh_autor (id_pouzivatelia_autor, videne),
  CONSTRAINT fk_stolove_hry_priebeh_hra FOREIGN KEY (id_stolove_hry) REFERENCES stolove_hry (id) ON DELETE CASCADE,
  CONSTRAINT fk_stolove_hry_priebeh_kto FOREIGN KEY (id_pouzivatelia) REFERENCES pouzivatelia (id) ON DELETE SET NULL,
  CONSTRAINT fk_stolove_hry_priebeh_autor FOREIGN KEY (id_pouzivatelia_autor) REFERENCES pouzivatelia (id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb3;

CREATE TABLE IF NOT EXISTS stolove_hry_verzie (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
  id_stolove_hry INT UNSIGNED NOT NULL,
  id_pouzivatelia INT UNSIGNED NULL,
  id_pouzivatelia_schvalil INT UNSIGNED NULL,
  zmeny LONGTEXT NOT NULL,
  vytvorene DATETIME NOT NULL DEFAULT current_timestamp(),
  upravene DATETIME NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  KEY ix_stolove_hry_verzie_hra (id_stolove_hry),
  CONSTRAINT fk_stolove_hry_verzie_hra FOREIGN KEY (id_stolove_hry) REFERENCES stolove_hry (id) ON DELETE CASCADE,
  CONSTRAINT fk_stolove_hry_verzie_kto FOREIGN KEY (id_pouzivatelia) REFERENCES pouzivatelia (id) ON DELETE SET NULL,
  CONSTRAINT fk_stolove_hry_verzie_schvalil FOREIGN KEY (id_pouzivatelia_schvalil) REFERENCES pouzivatelia (id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb3;

INSERT INTO nastavenia (id_komponenty, kod, hodnota, predvolena, min_hodnota, max_hodnota, nazov, popis, citlive)
  SELECT k.id, 'stolove_hry.historia_verzii', 10, 10, 1, 100, 'Počet uchovaných verzií hry', 'Staršie verzie z histórie sa pri ďalšej zmene odstránia.', 0
    FROM komponenty k
   WHERE k.kod = 'stolove_hry' AND NOT EXISTS (SELECT 1 FROM nastavenia n WHERE n.kod = 'stolove_hry.historia_verzii');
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
   WHERE h.stav <> 4 AND (h.id_stolove_hry_povodna IS NULL OR IFNULL(p_filter, '') IN ('koncepty', 'navrhy')) AND (h.stav = 2 OR (h.stav = 1 AND v_schvalit = 1) OR h.id_pouzivatelia_vytvoril = p_id_konajuci)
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

CREATE OR REPLACE PROCEDURE sp_stolove_hry_pocty(IN p_id_konajuci INT UNSIGNED)
BEGIN
  IF IF(p_id_konajuci IS NULL, fn_stolove_hry_verejne(), fn_ma_pravo(p_id_konajuci, 'stolove_hry.zobrazit')) = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRISTUP_ZAMIETNUTY';
  END IF;
  SELECT IFNULL(SUM(typ IN (1, 3)), 0) AS hry, IFNULL(SUM(typ = 2), 0) AS rozsirenia
    FROM stolove_hry WHERE id_stolove_hry_povodna IS NULL AND fn_stolove_hry_vidi(p_id_konajuci, stav, id_pouzivatelia_vytvoril) = 1;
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
     WHERE h.id_stolove_hry_povodna IS NULL AND IF(p_co = 'zaklady', h.typ = 1, h.typ <> 1) AND fn_stolove_hry_vidi(p_id_konajuci, h.stav, h.id_pouzivatelia_vytvoril) = 1 ORDER BY nazov LIMIT 1000;
  END IF;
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
     WHERE v.id_stolove_hry = p_id_hry AND h.id_stolove_hry_povodna IS NULL AND fn_stolove_hry_vidi(p_id_konajuci, h.stav, h.id_pouzivatelia_vytvoril) = 1
    UNION ALL
    SELECT v.id, 0, h.id, h.nazov, IFNULL(h.rok_czsk, h.rok_originalu),
           h.typ, h.hraci_od, h.hraci_do, h.minuty_od, h.minuty_do, h.vek_od, h.nahoda, h.rok_originalu, h.rok_czsk,
           (SELECT p.cesta FROM stolove_hry_prilohy p WHERE p.id_stolove_hry = h.id AND p.druh = 'obrazok' ORDER BY p.hlavny DESC, p.poradie, p.id LIMIT 1)
      FROM stolove_hry_vazby v JOIN stolove_hry h ON h.id = v.id_stolove_hry
     WHERE v.id_stolove_hry_rozsirenie = p_id_hry AND h.id_stolove_hry_povodna IS NULL AND fn_stolove_hry_vidi(p_id_konajuci, h.stav, h.id_pouzivatelia_vytvoril) = 1
     ORDER BY smer DESC, IF(nazov RLIKE '[0-9]+[.] ?roz', CAST(REGEXP_SUBSTR(nazov, '[0-9]+(?=[.] ?roz)') AS UNSIGNED), 1000), rok, nazov LIMIT 200;
  ELSEIF p_cast = 'druhy' THEN
    SELECT d.id, d.nazov, d.popis FROM stolove_hry_hry_druhy x JOIN stolove_hry_druhy d ON d.id = x.id_stolove_hry_druhy
     WHERE x.id_stolove_hry = p_id_hry ORDER BY d.id LIMIT 100;
  ELSE
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
END;

CREATE OR REPLACE PROCEDURE sp_stolove_hry_vazba_pridaj(IN p_id_konajuci INT UNSIGNED, IN p_id_hry INT UNSIGNED, IN p_nazov VARCHAR(400))
BEGIN
  DECLARE v_id INT UNSIGNED DEFAULT NULL;
  CALL sp_stolove_hry_over_upravu(p_id_konajuci, p_id_hry, 'stolove_hry.vazba_pridaj');
  SET v_id = (SELECT id FROM stolove_hry h WHERE h.nazov = TRIM(p_nazov) AND h.id_stolove_hry_povodna IS NULL AND fn_stolove_hry_vidi(p_id_konajuci, h.stav, h.id_pouzivatelia_vytvoril) = 1);
  IF v_id IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'HRA_NEEXISTUJE';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM stolove_hry WHERE id = p_id_hry AND typ = 1) OR NOT EXISTS (SELECT 1 FROM stolove_hry WHERE id = v_id AND typ <> 1) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'CHYBA_VAZBA';
  END IF;
  IF EXISTS (SELECT 1 FROM stolove_hry_vazby WHERE id_stolove_hry = p_id_hry AND id_stolove_hry_rozsirenie = v_id) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'VAZBA_UZ_JE';
  END IF;
  INSERT INTO stolove_hry_vazby (id_stolove_hry, id_stolove_hry_rozsirenie) VALUES (p_id_hry, v_id);
  CALL sp_stolove_hry_zaznam(p_id_konajuci, 'stolove_hry.vazba_pridaj', p_id_hry, NULL);
END;

CREATE OR REPLACE PROCEDURE sp_stolove_hry_podla_nazvu(IN p_id_konajuci INT UNSIGNED, IN p_nazov VARCHAR(400))
BEGIN
  SELECT id, nazov FROM stolove_hry h
   WHERE h.nazov_kluc = REPLACE(REPLACE(REPLACE(p_nazov, ' ', ''), CHAR(9 USING utf8mb3), ''), _utf8mb3 0xC2A0, '')
     AND h.id_stolove_hry_povodna IS NULL AND fn_stolove_hry_vidi(p_id_konajuci, h.stav, h.id_pouzivatelia_vytvoril) = 1 LIMIT 1;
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
       WHERE v.id_stolove_hry_rozsirenie = p_id_hry AND z.typ = 1 AND z.stav <> 4 AND z.id_stolove_hry_povodna IS NULL AND (v_stav <> 2 OR z.stav = 2)) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'CHYBA_ZAKLAD';
  END IF;
  IF v_typ = 1 AND EXISTS (SELECT 1 FROM stolove_hry_vazby WHERE id_stolove_hry_rozsirenie = p_id_hry) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'JE_ROZSIRENIE';
  END IF;
END;

CREATE OR REPLACE PROCEDURE sp_stolove_hry_nacitaj(IN p_id_konajuci INT UNSIGNED, IN p_id_hry INT UNSIGNED)
BEGIN
  DECLARE v_vidi_zaznam TINYINT;
  CALL sp_stolove_hry_over_citat(p_id_konajuci, p_id_hry);
  -- mená a dátumy zmien vidí len ten, kto hru upravuje, schvaľuje alebo ju založil
  SET v_vidi_zaznam = (SELECT IF(fn_stolove_hry_smie_upravit(p_id_konajuci, stav, id_pouzivatelia_vytvoril) = 1 OR fn_ma_pravo(p_id_konajuci, 'stolove_hry.schvalit') = 1
      OR IFNULL(id_pouzivatelia_vytvoril = p_id_konajuci, 0), 1, 0) FROM stolove_hry WHERE id = p_id_hry);
  SELECT h.id, h.nazov, h.typ, h.stav, h.rok_originalu, h.rok_originalu_do, h.czsk_stav, h.rok_czsk, h.nahoda,
         h.hraci_od, h.hraci_do, h.minuty_od, h.minuty_do, h.vek_od, h.popis, h.verzia, h.id_stolove_hry_povodna AS povodna, h.povodna_verzia,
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

CREATE OR REPLACE PROCEDURE sp_stolove_hry_precitane(IN p_id_konajuci INT UNSIGNED, IN p_id_hry INT UNSIGNED)
BEGIN
  UPDATE stolove_hry SET oznamenie = 0, upravene = upravene WHERE id = p_id_hry AND id_pouzivatelia_vytvoril = p_id_konajuci;
  UPDATE stolove_hry_priebeh SET videne = 1 WHERE id_stolove_hry = p_id_hry AND id_pouzivatelia_autor = p_id_konajuci AND videne = 0;
END;

CREATE OR REPLACE PROCEDURE sp_stolove_hry_stav(IN p_id_konajuci INT UNSIGNED, IN p_id_hry INT UNSIGNED, IN p_stav TINYINT, IN p_poznamka VARCHAR(600))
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
  IF v_stav = 1 AND p_stav = 2 AND IFNULL(v_vytvoril = p_id_konajuci, 0) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'VLASTNY_NAVRH';
  END IF;
  -- pracovná kópia sa zverejňuje len prenesením do pôvodnej hry (sp_stolove_hry_rozhodni)
  IF p_stav = 2 AND EXISTS (SELECT 1 FROM stolove_hry WHERE id = p_id_hry AND id_stolove_hry_povodna IS NOT NULL) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  IF v_stav = 1 AND p_stav = 0 AND NOT IFNULL(v_vytvoril = p_id_konajuci, 0) AND TRIM(IFNULL(p_poznamka, '')) = '' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'CHYBA_DOVOD';
  END IF;
  IF p_stav = 1 OR v_stav = 1 OR (v_stav = 2 AND p_stav = 0) THEN
    INSERT INTO stolove_hry_priebeh (id_stolove_hry, id_pouzivatelia, id_pouzivatelia_autor, druh, poznamka, videne)
      VALUES (p_id_hry, p_id_konajuci, v_vytvoril,
        CASE WHEN p_stav = 1 THEN 'odoslane' WHEN p_stav = 2 THEN 'schvalene' WHEN IFNULL(v_vytvoril = p_id_konajuci, 0) AND v_stav = 1 THEN 'stiahnute' ELSE 'vratene' END,
        NULLIF(TRIM(IFNULL(p_poznamka, '')), ''), IF(IFNULL(v_vytvoril = p_id_konajuci, 0), 1, 0));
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
    DELETE FROM stolove_hry WHERE id_stolove_hry_povodna = p_id;
    DELETE FROM stolove_hry WHERE id = p_id;
  ELSE
    DELETE FROM stolove_hry_komponenty WHERE id = p_id;
  END IF;
  CALL sp_audit_zapis(p_id_konajuci, 'stolove_hry.zmaz_natrvalo', IF(p_druh = 'hra', 'stolove_hry', 'stolove_hry_komponenty'), p_id, NULL, 1);
END;

CREATE OR REPLACE PROCEDURE sp_stolove_hry_kopia(IN p_id_konajuci INT UNSIGNED, IN p_id_hry INT UNSIGNED, OUT p_id INT UNSIGNED)
BEGIN
  DECLARE v_stav TINYINT DEFAULT NULL;
  DECLARE v_verzia INT UNSIGNED;
  DECLARE v_povodna INT UNSIGNED;
  DECLARE v_stary INT UNSIGNED;
  DECLARE v_koniec TINYINT DEFAULT 0;
  DECLARE c_komp CURSOR FOR SELECT id FROM stolove_hry_komponenty WHERE id_stolove_hry = p_id_hry AND zmazane IS NULL ORDER BY id_stolove_hry_komponenty IS NOT NULL, id;
  DECLARE c_pril CURSOR FOR SELECT id FROM stolove_hry_prilohy WHERE id_stolove_hry = p_id_hry ORDER BY id;
  DECLARE c_sek CURSOR FOR SELECT id FROM stolove_hry_sekcie WHERE id_stolove_hry = p_id_hry ORDER BY id;
  DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_koniec = 1;
  IF @@in_transaction = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  SELECT stav, verzia, id_stolove_hry_povodna INTO v_stav, v_verzia, v_povodna FROM stolove_hry WHERE id = p_id_hry FOR UPDATE;
  IF v_stav IS NULL OR v_stav <> 2 OR v_povodna IS NOT NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'HRA_NEEXISTUJE';
  END IF;
  IF p_id_konajuci IS NULL OR fn_ma_pravo(p_id_konajuci, 'stolove_hry.zobrazit') = 0
     OR (fn_ma_pravo(p_id_konajuci, 'stolove_hry.navrhnut') = 0 AND fn_ma_pravo(p_id_konajuci, 'stolove_hry.upravit') = 0) THEN
    CALL sp_stolove_hry_zakaz(p_id_konajuci, 'stolove_hry.kopia', p_id_hry);
  END IF;
  SET p_id = (SELECT MAX(id) FROM stolove_hry WHERE id_stolove_hry_povodna = p_id_hry AND id_pouzivatelia_vytvoril = p_id_konajuci AND stav <> 4);
  IF p_id IS NULL THEN
    INSERT INTO stolove_hry (nazov, typ, rok_originalu, rok_originalu_do, czsk_stav, rok_czsk, nahoda, stav, hraci_od, hraci_do, minuty_od, minuty_do, vek_od, popis, id_pouzivatelia_vytvoril, id_stolove_hry_povodna, povodna_verzia)
      SELECT nazov, typ, rok_originalu, rok_originalu_do, czsk_stav, rok_czsk, nahoda, 0, hraci_od, hraci_do, minuty_od, minuty_do, vek_od, popis, p_id_konajuci, id, verzia FROM stolove_hry WHERE id = p_id_hry;
    SET p_id = LAST_INSERT_ID();
    INSERT INTO stolove_hry_hry_druhy (id_stolove_hry, id_stolove_hry_druhy) SELECT p_id, id_stolove_hry_druhy FROM stolove_hry_hry_druhy WHERE id_stolove_hry = p_id_hry;
    INSERT INTO stolove_hry_hry_autori (id_stolove_hry, id_stolove_hry_autori) SELECT p_id, id_stolove_hry_autori FROM stolove_hry_hry_autori WHERE id_stolove_hry = p_id_hry ORDER BY id;
    INSERT INTO stolove_hry_hry_vydavatelia (id_stolove_hry, id_stolove_hry_vydavatelia) SELECT p_id, id_stolove_hry_vydavatelia FROM stolove_hry_hry_vydavatelia WHERE id_stolove_hry = p_id_hry ORDER BY id;
    INSERT IGNORE INTO stolove_hry_vazby (id_stolove_hry, id_stolove_hry_rozsirenie)
      SELECT p_id, v.id_stolove_hry_rozsirenie FROM stolove_hry_vazby v JOIN stolove_hry h ON h.id = v.id_stolove_hry_rozsirenie AND h.id_stolove_hry_povodna IS NULL WHERE v.id_stolove_hry = p_id_hry;
    INSERT IGNORE INTO stolove_hry_vazby (id_stolove_hry, id_stolove_hry_rozsirenie)
      SELECT v.id_stolove_hry, p_id FROM stolove_hry_vazby v JOIN stolove_hry h ON h.id = v.id_stolove_hry AND h.id_stolove_hry_povodna IS NULL WHERE v.id_stolove_hry_rozsirenie = p_id_hry;

    CREATE OR REPLACE TEMPORARY TABLE tmp_stolove_hry_mapa (cast CHAR(1) NOT NULL, stary INT UNSIGNED NOT NULL, novy INT UNSIGNED NOT NULL, PRIMARY KEY (cast, stary));
    SET v_koniec = 0;
    OPEN c_komp;
    komp: LOOP
      FETCH c_komp INTO v_stary;
      IF v_koniec THEN LEAVE komp; END IF;
      INSERT INTO stolove_hry_komponenty (id_stolove_hry, id_stolove_hry_komponenty, druh, nazov, pocet, viac_nez, poradie)
        SELECT p_id, (SELECT m.novy FROM tmp_stolove_hry_mapa m WHERE m.cast = 'k' AND m.stary = k.id_stolove_hry_komponenty), k.druh, k.nazov, k.pocet, k.viac_nez, k.poradie
          FROM stolove_hry_komponenty k WHERE k.id = v_stary;
      INSERT INTO tmp_stolove_hry_mapa VALUES ('k', v_stary, LAST_INSERT_ID());
      SET v_koniec = 0;
    END LOOP;
    CLOSE c_komp;
    SET v_koniec = 0;
    OPEN c_pril;
    pril: LOOP
      FETCH c_pril INTO v_stary;
      IF v_koniec THEN LEAVE pril; END IF;
      INSERT INTO stolove_hry_prilohy (id_stolove_hry, druh, nazov, skupina, cesta, ulozisko, velkost, jazyk, poradie, hlavny, id_pouzivatelia_vytvoril)
        SELECT p_id, druh, nazov, skupina, cesta, ulozisko, velkost, jazyk, poradie, hlavny, id_pouzivatelia_vytvoril FROM stolove_hry_prilohy WHERE id = v_stary;
      INSERT INTO tmp_stolove_hry_mapa VALUES ('p', v_stary, LAST_INSERT_ID());
      SET v_koniec = 0;
    END LOOP;
    CLOSE c_pril;
    SET v_koniec = 0;
    OPEN c_sek;
    sek: LOOP
      FETCH c_sek INTO v_stary;
      IF v_koniec THEN LEAVE sek; END IF;
      INSERT INTO stolove_hry_sekcie (id_stolove_hry, nadpis, uvod, stlpce, obrazok_vedla, poradie)
        SELECT p_id, nadpis, uvod, stlpce, obrazok_vedla, poradie FROM stolove_hry_sekcie WHERE id = v_stary;
      INSERT INTO stolove_hry_sekcie_polozky (id_stolove_hry_sekcie, nazov, text, id_stolove_hry_prilohy, poradie)
        SELECT LAST_INSERT_ID(), i.nazov, i.text, (SELECT m.novy FROM tmp_stolove_hry_mapa m WHERE m.cast = 'p' AND m.stary = i.id_stolove_hry_prilohy), i.poradie
          FROM stolove_hry_sekcie_polozky i WHERE i.id_stolove_hry_sekcie = v_stary ORDER BY i.id;
      SET v_koniec = 0;
    END LOOP;
    CLOSE c_sek;
    DROP TEMPORARY TABLE tmp_stolove_hry_mapa;
    CALL sp_audit_zapis(p_id_konajuci, 'stolove_hry.kopia', 'stolove_hry', p_id_hry, NULL, 1);
  END IF;
END;

CREATE OR REPLACE PROCEDURE sp_stolove_hry_kopia_zrus(IN p_id_konajuci INT UNSIGNED, IN p_id_hry INT UNSIGNED)
BEGIN
  -- autor zahodí svoje neschválené zmeny; zmaže sa len jeho pracovná kópia, nie hra
  IF NOT EXISTS (SELECT 1 FROM stolove_hry WHERE id = p_id_hry AND id_stolove_hry_povodna IS NOT NULL AND id_pouzivatelia_vytvoril = p_id_konajuci AND stav IN (0, 1, 3))
     OR fn_ma_pravo(p_id_konajuci, 'stolove_hry.zobrazit') = 0 THEN
    CALL sp_stolove_hry_zakaz(p_id_konajuci, 'stolove_hry.kopia_zrus', p_id_hry);
  END IF;
  DELETE FROM stolove_hry WHERE id = p_id_hry AND id_stolove_hry_povodna IS NOT NULL;
  CALL sp_audit_zapis(p_id_konajuci, 'stolove_hry.kopia_zrus', 'stolove_hry', p_id_hry, NULL, 1);
END;

CREATE OR REPLACE PROCEDURE sp_stolove_hry_verzia_uloz(IN p_id_konajuci INT UNSIGNED, IN p_id_hry INT UNSIGNED, IN p_autor INT UNSIGNED, IN p_zmeny LONGTEXT)
BEGIN
  DECLARE v_pocet INT DEFAULT IFNULL((SELECT hodnota FROM nastavenia WHERE kod = 'stolove_hry.historia_verzii'), 10);
  IF p_id_konajuci IS NULL OR (fn_ma_pravo(p_id_konajuci, 'stolove_hry.upravit') = 0 AND fn_ma_pravo(p_id_konajuci, 'stolove_hry.schvalit') = 0) THEN
    CALL sp_stolove_hry_zakaz(p_id_konajuci, 'stolove_hry.verzia', p_id_hry);
  END IF;
  IF p_zmeny IS NOT NULL AND JSON_VALID(p_zmeny) AND CHAR_LENGTH(p_zmeny) <= 1000000 AND JSON_LENGTH(p_zmeny) > 0 THEN
    INSERT INTO stolove_hry_verzie (id_stolove_hry, id_pouzivatelia, id_pouzivatelia_schvalil, zmeny) VALUES (p_id_hry, p_autor, p_id_konajuci, p_zmeny);
    DELETE FROM stolove_hry_verzie WHERE id_stolove_hry = p_id_hry
       AND id NOT IN (SELECT id FROM (SELECT id FROM stolove_hry_verzie WHERE id_stolove_hry = p_id_hry ORDER BY id DESC LIMIT v_pocet) t);
  END IF;
END;

CREATE OR REPLACE PROCEDURE sp_stolove_hry_rozhodni(IN p_id_konajuci INT UNSIGNED, IN p_id_hry INT UNSIGNED, IN p_verzia INT UNSIGNED, IN p_stav TINYINT,
  IN p_poznamka VARCHAR(600), IN p_aj_subeh TINYINT, IN p_zmeny LONGTEXT)
BEGIN
  DECLARE v_stav TINYINT DEFAULT NULL;
  DECLARE v_verzia INT UNSIGNED;
  DECLARE v_povodna INT UNSIGNED;
  DECLARE v_pov_verzia INT UNSIGNED;
  DECLARE v_autor INT UNSIGNED;
  DECLARE v_teraz INT UNSIGNED DEFAULT NULL;
  DECLARE EXIT HANDLER FOR 1062
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NAZOV_OBSADENY';
  IF @@in_transaction = 0 OR p_stav IS NULL OR p_stav NOT IN (0, 2) OR CHAR_LENGTH(IFNULL(p_poznamka, '')) > 500 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  IF p_id_konajuci IS NULL OR fn_ma_pravo(p_id_konajuci, 'stolove_hry.schvalit') = 0 OR fn_ma_pravo(p_id_konajuci, 'stolove_hry.zobrazit') = 0 THEN
    CALL sp_stolove_hry_zakaz(p_id_konajuci, 'stolove_hry.rozhodni', p_id_hry);
  END IF;
  SELECT stav, verzia, id_stolove_hry_povodna, povodna_verzia, id_pouzivatelia_vytvoril INTO v_stav, v_verzia, v_povodna, v_pov_verzia, v_autor
    FROM stolove_hry WHERE id = p_id_hry FOR UPDATE;
  -- žiadosť medzitým autor stiahol, upravil alebo už o nej niekto rozhodol
  IF v_stav IS NULL OR v_stav <> 1 OR IFNULL(v_verzia <> p_verzia, 1) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'ZIADOST_ZMENENA';
  END IF;
  IF p_stav = 0 OR v_povodna IS NULL THEN
    CALL sp_stolove_hry_stav(p_id_konajuci, p_id_hry, p_stav, p_poznamka);
  ELSE
    IF IFNULL(v_autor = p_id_konajuci, 0) THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'VLASTNY_NAVRH';
    END IF;
    SELECT verzia INTO v_teraz FROM stolove_hry WHERE id = v_povodna AND stav = 2 FOR UPDATE;
    IF v_teraz IS NULL THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'HRA_NEEXISTUJE';
    END IF;
    IF v_teraz <> v_pov_verzia AND IFNULL(p_aj_subeh, 0) = 0 THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'SUBEH';
    END IF;
    CALL sp_stolove_hry_verzia_uloz(p_id_konajuci, v_povodna, v_autor, p_zmeny);
    UPDATE stolove_hry o JOIN stolove_hry k ON k.id = p_id_hry
       SET o.nazov = k.nazov, o.typ = k.typ, o.rok_originalu = k.rok_originalu, o.rok_originalu_do = k.rok_originalu_do, o.czsk_stav = k.czsk_stav,
           o.rok_czsk = k.rok_czsk, o.nahoda = k.nahoda, o.hraci_od = k.hraci_od, o.hraci_do = k.hraci_do, o.minuty_od = k.minuty_od,
           o.minuty_do = k.minuty_do, o.vek_od = k.vek_od, o.popis = k.popis, o.verzia = o.verzia + 1,
           o.id_pouzivatelia_upravil = v_autor, o.id_pouzivatelia_schvalil = p_id_konajuci, o.schvalene = NOW()
     WHERE o.id = v_povodna;
    DELETE FROM stolove_hry_hry_druhy WHERE id_stolove_hry = v_povodna;
    UPDATE stolove_hry_hry_druhy SET id_stolove_hry = v_povodna WHERE id_stolove_hry = p_id_hry;
    DELETE FROM stolove_hry_hry_autori WHERE id_stolove_hry = v_povodna;
    UPDATE stolove_hry_hry_autori SET id_stolove_hry = v_povodna WHERE id_stolove_hry = p_id_hry;
    DELETE FROM stolove_hry_hry_vydavatelia WHERE id_stolove_hry = v_povodna;
    UPDATE stolove_hry_hry_vydavatelia SET id_stolove_hry = v_povodna WHERE id_stolove_hry = p_id_hry;
    DELETE v FROM stolove_hry_vazby v JOIN stolove_hry h ON h.id = v.id_stolove_hry_rozsirenie WHERE v.id_stolove_hry = v_povodna AND h.id_stolove_hry_povodna IS NULL;
    DELETE v FROM stolove_hry_vazby v JOIN stolove_hry h ON h.id = v.id_stolove_hry WHERE v.id_stolove_hry_rozsirenie = v_povodna AND h.id_stolove_hry_povodna IS NULL;
    UPDATE IGNORE stolove_hry_vazby SET id_stolove_hry = v_povodna WHERE id_stolove_hry = p_id_hry;
    UPDATE IGNORE stolove_hry_vazby SET id_stolove_hry_rozsirenie = v_povodna WHERE id_stolove_hry_rozsirenie = p_id_hry;
    DELETE FROM stolove_hry_komponenty WHERE id_stolove_hry = v_povodna AND zmazane IS NULL;
    UPDATE stolove_hry_komponenty SET id_stolove_hry = v_povodna WHERE id_stolove_hry = p_id_hry;
    DELETE FROM stolove_hry_sekcie WHERE id_stolove_hry = v_povodna;
    UPDATE stolove_hry_sekcie SET id_stolove_hry = v_povodna WHERE id_stolove_hry = p_id_hry;
    DELETE FROM stolove_hry_prilohy WHERE id_stolove_hry = v_povodna;
    UPDATE stolove_hry_prilohy SET id_stolove_hry = v_povodna WHERE id_stolove_hry = p_id_hry;
    UPDATE stolove_hry_priebeh SET id_stolove_hry = v_povodna WHERE id_stolove_hry = p_id_hry;
    INSERT INTO stolove_hry_priebeh (id_stolove_hry, id_pouzivatelia, id_pouzivatelia_autor, druh, poznamka)
      VALUES (v_povodna, p_id_konajuci, v_autor, 'schvalene', NULLIF(TRIM(IFNULL(p_poznamka, '')), ''));
    DELETE FROM stolove_hry WHERE id = p_id_hry;
    CALL sp_stolove_hry_over_zaklad(v_povodna);
    CALL sp_audit_zapis(p_id_konajuci, 'stolove_hry.schvalena_uprava', 'stolove_hry', v_povodna, NULL, 1);
    SELECT u.email, IFNULL(NULLIF(u.zobrazene_meno, ''), u.prihlasovacie_meno) AS meno, h.nazov, NULL AS poznamka, 1 AS oznamenie
      FROM stolove_hry h JOIN pouzivatelia u ON u.id = v_autor AND u.aktivny = 1 AND u.email_overeny_o IS NOT NULL
     WHERE h.id = v_povodna;
  END IF;
END;

CREATE OR REPLACE PROCEDURE sp_stolove_hry_ziadosti(IN p_id_konajuci INT UNSIGNED, IN p_cast VARCHAR(12))
BEGIN
  IF p_id_konajuci IS NULL OR fn_ma_pravo(p_id_konajuci, 'stolove_hry.zobrazit') = 0
     OR (p_cast = 'schvalit' AND fn_ma_pravo(p_id_konajuci, 'stolove_hry.schvalit') = 0) THEN
    CALL sp_stolove_hry_zakaz(p_id_konajuci, 'stolove_hry.ziadosti', NULL);
  END IF;
  SELECT h.id, h.nazov, h.typ, h.verzia, h.id_stolove_hry_povodna AS povodna, IF(h.id_pouzivatelia_vytvoril = p_id_konajuci, 1, 0) AS moja,
         IFNULL(NULLIF(u.zobrazene_meno, ''), u.prihlasovacie_meno) AS autor, h.upravene AS kedy,
         (SELECT COUNT(*) FROM stolove_hry_priebeh p WHERE p.id_stolove_hry = h.id AND p.druh = 'odoslane') AS odoslani
    FROM stolove_hry h LEFT JOIN pouzivatelia u ON u.id = h.id_pouzivatelia_vytvoril
   WHERE h.stav = 1 AND IF(p_cast = 'schvalit', 1, h.id_pouzivatelia_vytvoril = p_id_konajuci)
   ORDER BY h.upravene DESC, h.id DESC LIMIT 100;
END;

CREATE OR REPLACE PROCEDURE sp_stolove_hry_priebeh(IN p_id_konajuci INT UNSIGNED, IN p_id_hry INT UNSIGNED)
BEGIN
  CALL sp_stolove_hry_over_citat(p_id_konajuci, p_id_hry);
  SELECT p.druh, p.poznamka, p.vytvorene AS kedy, IFNULL(NULLIF(u.zobrazene_meno, ''), u.prihlasovacie_meno) AS kto
    FROM stolove_hry_priebeh p JOIN stolove_hry h ON h.id = p.id_stolove_hry LEFT JOIN pouzivatelia u ON u.id = p.id_pouzivatelia
   WHERE p.id_stolove_hry = p_id_hry
     AND (fn_ma_pravo(p_id_konajuci, 'stolove_hry.schvalit') = 1 OR p.id_pouzivatelia_autor = p_id_konajuci OR fn_ma_pravo(p_id_konajuci, 'stolove_hry.upravit') = 1)
   ORDER BY p.id DESC LIMIT 20;
END;

CREATE OR REPLACE PROCEDURE sp_stolove_hry_verzie(IN p_id_konajuci INT UNSIGNED, IN p_id_hry INT UNSIGNED)
BEGIN
  CALL sp_stolove_hry_over_citat(p_id_konajuci, p_id_hry);
  SELECT v.zmeny, v.vytvorene AS kedy, IFNULL(NULLIF(a.zobrazene_meno, ''), a.prihlasovacie_meno) AS kto,
         IFNULL(NULLIF(s.zobrazene_meno, ''), s.prihlasovacie_meno) AS schvalil
    FROM stolove_hry_verzie v JOIN stolove_hry h ON h.id = v.id_stolove_hry
    LEFT JOIN pouzivatelia a ON a.id = v.id_pouzivatelia LEFT JOIN pouzivatelia s ON s.id = v.id_pouzivatelia_schvalil
   WHERE v.id_stolove_hry = p_id_hry
     AND (fn_ma_pravo(p_id_konajuci, 'stolove_hry.upravit') = 1 OR fn_ma_pravo(p_id_konajuci, 'stolove_hry.schvalit') = 1 OR h.id_pouzivatelia_vytvoril = p_id_konajuci)
   ORDER BY v.id DESC LIMIT 100;
END;

CREATE OR REPLACE PROCEDURE sp_stolove_hry_schvalene(IN p_id_konajuci INT UNSIGNED)
BEGIN
  SELECT 'schvalene' AS druh, h.id, h.nazov, p.vytvorene AS kedy, '' AS autor, COUNT(*) OVER () AS spolu
    FROM stolove_hry_priebeh p JOIN stolove_hry h ON h.id = p.id_stolove_hry AND h.stav = 2
   WHERE p.id_pouzivatelia_autor = p_id_konajuci AND p.druh = 'schvalene' AND p.videne = 0 AND fn_ma_pravo(p_id_konajuci, 'stolove_hry.zobrazit') = 1
   ORDER BY p.id DESC LIMIT 3;
END;

CREATE OR REPLACE PROCEDURE sp_stolove_hry_upravuju(IN p_id_konajuci INT UNSIGNED, IN p_id_hry INT UNSIGNED)
BEGIN
  -- kto ďalší má rozpracovanú kópiu tej istej hry (upozornenie pri súbežnej úprave)
  CALL sp_stolove_hry_over_citat(p_id_konajuci, p_id_hry);
  SELECT IFNULL(NULLIF(u.zobrazene_meno, ''), u.prihlasovacie_meno) AS meno
    FROM stolove_hry z
    JOIN stolove_hry k ON k.id_stolove_hry_povodna = IFNULL(z.id_stolove_hry_povodna, z.id) AND k.stav IN (0, 1) AND k.id_pouzivatelia_vytvoril <> p_id_konajuci
    JOIN pouzivatelia u ON u.id = k.id_pouzivatelia_vytvoril
   WHERE z.id = p_id_hry
   ORDER BY k.id LIMIT 10;
END;

INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, max_dlzka, popis)
  SELECT k.id, v.kluc, 'text', v.text, v.text, 300, 'Stolové hry: editácia a schvaľovanie'
    FROM komponenty k
    JOIN (
          SELECT 'stolove_hry.upravy_hier' AS kluc, 'Úpravy hier' AS text
UNION ALL SELECT 'stolove_hry.cakajuce', 'Moje čakajúce žiadosti'
UNION ALL SELECT 'stolove_hry.ziadost_od', 'Žiadosť od: {autor}'
UNION ALL SELECT 'stolove_hry.ziadost_caka', 'Čaká'
UNION ALL SELECT 'stolove_hry.ziadost_ziadna', 'Žiadna žiadosť nečaká.'
UNION ALL SELECT 'stolove_hry.ziadost_uprava', 'úprava'
UNION ALL SELECT 'stolove_hry.ziadost_nova', 'nová hra'
UNION ALL SELECT 'stolove_hry.zmenene_bloky', 'Zmenené bloky: {bloky}'
UNION ALL SELECT 'stolove_hry.bez_zmien', 'Zatiaľ bez zmien.'
UNION ALL SELECT 'stolove_hry.povodne', 'Pôvodne'
UNION ALL SELECT 'stolove_hry.navrhovane', 'Navrhované'
UNION ALL SELECT 'stolove_hry.priebeh', 'História žiadosti'
UNION ALL SELECT 'stolove_hry.priebeh_odoslane', 'Odoslané'
UNION ALL SELECT 'stolove_hry.priebeh_vratene', 'Vrátené'
UNION ALL SELECT 'stolove_hry.priebeh_schvalene', 'Schválené'
UNION ALL SELECT 'stolove_hry.priebeh_stiahnute', 'Stiahnuté autorom'
UNION ALL SELECT 'stolove_hry.dovod', 'Dôvod vrátenia (povinný pri vrátení)'
UNION ALL SELECT 'stolove_hry.poslat_email', 'Poslať autorovi e-mail'
UNION ALL SELECT 'stolove_hry.schvalit_zverejnit', 'Schváliť a zverejniť'
UNION ALL SELECT 'stolove_hry.vratit_dopracovanie', 'Vrátiť na dopracovanie'
UNION ALL SELECT 'stolove_hry.upravit_publikovat', 'Upraviť pred schválením'
UNION ALL SELECT 'stolove_hry.stiahnut', 'Stiahnuť na dopracovanie'
UNION ALL SELECT 'stolove_hry.stiahnut_popis', 'Žiadosť sa vráti medzi rozpracované a schvaľovateľovi zmizne. Po úprave ju pošlete znova.'
UNION ALL SELECT 'stolove_hry.subeh', 'Zverejnená hra sa od začiatku tejto úpravy zmenila. Schválením sa nahradí navrhovanou verziou.'
UNION ALL SELECT 'stolove_hry.subeh_suhlas', 'Schváliť aj tak'
UNION ALL SELECT 'stolove_hry.upravuje_aj', 'Túto hru práve upravuje aj: {mena}'
UNION ALL SELECT 'stolove_hry.vlastny_navrh', 'Vlastný návrh nemožno schváliť, musí ho schváliť niekto iný.'
UNION ALL SELECT 'stolove_hry.chyba_dovod', 'Pri vrátení napíšte dôvod.'
UNION ALL SELECT 'stolove_hry.chyba_ziadost_zmenena', 'Žiadosť sa medzitým zmenila alebo ju autor stiahol. Otvorte ju znova.'
UNION ALL SELECT 'stolove_hry.rezim_uprav', 'Režim úprav'
UNION ALL SELECT 'stolove_hry.vidite_len_vy', 'zmeny vidíte len vy'
UNION ALL SELECT 'stolove_hry.nahlad', 'Náhľad'
UNION ALL SELECT 'stolove_hry.spat_uprava', 'Späť na úpravy'
UNION ALL SELECT 'stolove_hry.zrusit_zmeny', 'Zrušiť moje zmeny'
UNION ALL SELECT 'stolove_hry.zrusit_zmeny_naozaj', 'Naozaj zahodiť všetky neschválené zmeny tejto hry?'
UNION ALL SELECT 'stolove_hry.poslat_schvalit', 'Poslať na schválenie'
UNION ALL SELECT 'stolove_hry.sprava_k_ziadosti', 'Správa pre schvaľovateľa (nepovinná)'
UNION ALL SELECT 'stolove_hry.upravene_bloky', 'Upravené bloky: {bloky}'
UNION ALL SELECT 'stolove_hry.historia_verzii', 'História verzií'
UNION ALL SELECT 'stolove_hry.navrhnut_upravu', 'Upraviť'
UNION ALL SELECT 'stolove_hry.upozornenie_schvalene', 'Schválené'
UNION ALL SELECT 'stolove_hry.otvorit_ziadost', 'Otvoriť žiadosť'
UNION ALL SELECT 'stolove_hry.blok_zaklad', 'Základné údaje'
UNION ALL SELECT 'stolove_hry.blok_popis', 'Popis'
UNION ALL SELECT 'stolove_hry.blok_druhy', 'Druhy hry'
UNION ALL SELECT 'stolove_hry.blok_obsah', 'Obsah balenia'
UNION ALL SELECT 'stolove_hry.blok_sekcie', 'Sekcie'
UNION ALL SELECT 'stolove_hry.blok_prilohy', 'Obrázky a prílohy'
UNION ALL SELECT 'stolove_hry.blok_vazby', 'Rozšírenia'
    ) v
   WHERE k.kod = 'stolove_hry' AND NOT EXISTS (SELECT 1 FROM texty t WHERE t.kluc = v.kluc);

INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, max_dlzka, popis)
  SELECT k.id, 'stolove_hry.nahlad_hry', 'text', 'Náhľad', 'Náhľad', 300, 'editor hry' FROM komponenty k WHERE k.kod = 'stolove_hry' AND NOT EXISTS (SELECT 1 FROM texty t WHERE t.kluc = 'stolove_hry.nahlad_hry');

INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, max_dlzka, popis)
  SELECT k.id, 'stolove_hry.nove', 'text', 'Nové', 'Nové', 300, 'editor hry' FROM komponenty k WHERE k.kod = 'stolove_hry' AND NOT EXISTS (SELECT 1 FROM texty t WHERE t.kluc = 'stolove_hry.nove');
