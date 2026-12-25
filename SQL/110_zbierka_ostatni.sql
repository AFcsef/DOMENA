-- 110: zbierka u ostatných: súkromie zbierky, blok Majú / Chcú, filter vlastníkov aj pre Chcem
SET NAMES utf8mb4;

CREATE TABLE IF NOT EXISTS stolove_hry_sukromie (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
  id_pouzivatelia INT UNSIGNED NOT NULL,
  zbierka_verejna TINYINT(1) NOT NULL DEFAULT 1,
  vytvorene DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  upravene DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  UNIQUE KEY uq_stolove_hry_sukromie (id_pouzivatelia),
  CONSTRAINT fk_stolove_hry_sukromie_pouz FOREIGN KEY (id_pouzivatelia) REFERENCES pouzivatelia (id) ON DELETE CASCADE
);


CREATE OR REPLACE FUNCTION fn_stolove_hry_zbierka_verejna(p_id INT UNSIGNED) RETURNS TINYINT READS SQL DATA
BEGIN
  RETURN IFNULL((SELECT zbierka_verejna FROM stolove_hry_sukromie WHERE id_pouzivatelia = p_id), 1);
END;

CREATE OR REPLACE PROCEDURE sp_stolove_hry_sukromie(IN p_id_konajuci INT UNSIGNED)
BEGIN
  SELECT fn_stolove_hry_zbierka_verejna(p_id_konajuci) AS zapnute;
END;

CREATE OR REPLACE PROCEDURE sp_stolove_hry_sukromie_uloz(IN p_id_konajuci INT UNSIGNED, IN p_zapnute TINYINT)
BEGIN
  IF p_id_konajuci IS NULL OR fn_ma_pravo(p_id_konajuci, 'stolove_hry.zobrazit') = 0 THEN
    CALL sp_stolove_hry_zakaz(p_id_konajuci, 'stolove_hry.sukromie', NULL);
  END IF;
  INSERT INTO stolove_hry_sukromie (id_pouzivatelia, zbierka_verejna) VALUES (p_id_konajuci, IF(p_zapnute = 1, 1, 0))
    ON DUPLICATE KEY UPDATE zbierka_verejna = IF(p_zapnute = 1, 1, 0);
END;

-- kto hru má a kto ju chce; bez práva na filter vlastníkov prázdne
CREATE OR REPLACE PROCEDURE sp_stolove_hry_zbierky(IN p_id_konajuci INT UNSIGNED, IN p_id_hry INT UNSIGNED)
BEGIN
  SELECT u.id, IFNULL(NULLIF(u.zobrazene_meno, ''), u.prihlasovacie_meno) AS meno, o.mam, o.chcem
    FROM stolove_hry_pouzivatelia o
    JOIN pouzivatelia u ON u.id = o.id_pouzivatelia AND u.aktivny = 1
    JOIN stolove_hry h ON h.id = o.id_stolove_hry
   WHERE o.id_stolove_hry = p_id_hry AND (o.mam = 1 OR o.chcem = 1) AND p_id_konajuci IS NOT NULL
     AND fn_ma_pravo(p_id_konajuci, 'stolove_hry.filter_vlastnikov') = 1
     AND fn_stolove_hry_vidi(p_id_konajuci, h.stav, h.id_pouzivatelia_vytvoril) = 1
     AND fn_stolove_hry_zbierka_verejna(u.id) = 1
   ORDER BY meno
   LIMIT 500;
END;

CREATE OR REPLACE PROCEDURE sp_stolove_hry_vlastnici(IN p_id_konajuci INT UNSIGNED)
BEGIN
  IF p_id_konajuci IS NULL OR fn_ma_pravo(p_id_konajuci, 'stolove_hry.filter_vlastnikov') = 0 THEN
    CALL sp_stolove_hry_zakaz(p_id_konajuci, 'stolove_hry.vlastnici', NULL);
  END IF;
  SELECT u.id, IFNULL(NULLIF(u.zobrazene_meno, ''), u.prihlasovacie_meno) AS meno, CAST(SUM(o.mam = 1) AS UNSIGNED) AS pocet
    FROM stolove_hry_pouzivatelia o
    JOIN pouzivatelia u ON u.id = o.id_pouzivatelia AND u.aktivny = 1
    JOIN stolove_hry h ON h.id = o.id_stolove_hry
   WHERE (o.mam = 1 OR o.chcem = 1) AND fn_stolove_hry_vidi(p_id_konajuci, h.stav, h.id_pouzivatelia_vytvoril) = 1
     AND (u.id = p_id_konajuci OR fn_stolove_hry_zbierka_verejna(u.id) = 1)
   GROUP BY u.id
   ORDER BY meno
   LIMIT 500;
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
           WHERE v.id_stolove_hry = h.id AND NOT EXISTS (SELECT 1 FROM stolove_hry d WHERE d.id = v.id_stolove_hry_rozsirenie AND d.typ = 4)) AS moje_rozsireni,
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
   WHERE (h.stav = 2 OR (h.stav = 1 AND v_schvalit = 1) OR h.id_pouzivatelia_vytvoril = p_id_konajuci)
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


-- mená ostatných vidia predvolene všetky roly prihlásených
INSERT INTO role_prava (id_role, id_prava)
  SELECT r.id, p.id FROM role r
    JOIN prava p ON p.kod = 'stolove_hry.filter_vlastnikov'
   WHERE NOT EXISTS (SELECT 1 FROM role_prava rp WHERE rp.id_role = r.id AND rp.id_prava = p.id);

UPDATE prava SET popis = 'Mená používateľov vo filtri a pri hre: kto ju má a kto ju chce. Bez neho len svoje hry.' WHERE kod = 'stolove_hry.filter_vlastnikov';
UPDATE texty SET text = 'Vlastník / zbierka', predvoleny_text = 'Vlastník / zbierka' WHERE kluc = 'stolove_hry.vlastnici';
UPDATE texty SET text = 'majú všetci vybraní', predvoleny_text = 'majú všetci vybraní' WHERE kluc = 'stolove_hry.vlastnici_vsetci';

INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, parametre, max_dlzka, popis)
  SELECT k.id, v.kluc, 'text', v.text, v.text, v.parametre, 200, 'Stolové hry: zbierka u ostatných'
    FROM komponenty k
    JOIN (
          SELECT 'stolove_hry.vlastnici_rezim' AS kluc, 'Zobraziť hry, ktoré' AS text, NULL AS parametre
UNION ALL SELECT 'stolove_hry.vlastnici_aspon', 'má aspoň jeden', NULL
UNION ALL SELECT 'stolove_hry.pocet_hra', '{n} hra', 'n'
UNION ALL SELECT 'stolove_hry.pocet_hry', '{n} hry', 'n'
UNION ALL SELECT 'stolove_hry.pocet_hier', '{n} hier', 'n'
UNION ALL SELECT 'stolove_hry.zbierka_nadpis', 'Zbierka u používateľov', NULL
UNION ALL SELECT 'stolove_hry.zbierka_maju', 'Majú ({pocet})', 'pocet'
UNION ALL SELECT 'stolove_hry.zbierka_chcu', 'Chcú ({pocet})', 'pocet'
UNION ALL SELECT 'stolove_hry.zbierka_popis', 'Vidia len prihlásení. Používatelia, ktorí zbierku skryli, sa nezobrazia.', NULL
UNION ALL SELECT 'stolove_hry.sukromie_nadpis', 'Moje súkromie', NULL
UNION ALL SELECT 'stolove_hry.sukromie_zbierka', 'Moju zbierku vidia ostatní', NULL
UNION ALL SELECT 'stolove_hry.sukromie_popis', 'Ostatní prihlásení uvidia, ktoré hry máte a ktoré chcete, a môžu vás vybrať vo filtri. Hostia ju nevidia.', NULL
    ) v
   WHERE k.kod = 'stolove_hry' AND NOT EXISTS (SELECT 1 FROM texty t WHERE t.kluc = v.kluc);
