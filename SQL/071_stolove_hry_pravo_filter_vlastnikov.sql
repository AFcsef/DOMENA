-- 071: filter podľa iných vlastníkov len s právom (Martin 24. 12.); bez práva len svoje hry
SET NAMES utf8mb4;

INSERT INTO prava (id_komponenty, kod, nazov, akcia, poradie, vyzaduje_2fa, popis)
  SELECT k.id, 'stolove_hry.filter_vlastnikov', 'Filtrovať hry podľa vlastníka', 'vidi', 15, 0, 'Výber hier podľa iných vlastníkov a ich mená vo filtri. Bez neho len svoje hry.'
    FROM komponenty k WHERE k.kod = 'stolove_hry';

INSERT INTO role_prava (id_role, id_prava)
  SELECT r.id, p.id FROM role r
    JOIN prava p ON p.kod = 'stolove_hry.filter_vlastnikov'
   WHERE r.kod = 'admin' AND NOT EXISTS (SELECT 1 FROM role_prava rp WHERE rp.id_role = r.id AND rp.id_prava = p.id);

INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, max_dlzka, popis)
  SELECT k.id, 'stolove_hry.len_moje', 'text', 'Len moje hry', 'Len moje hry', 200, 'Stolové hry: filter vlastníkov'
    FROM komponenty k WHERE k.kod = 'stolove_hry';

DROP PROCEDURE IF EXISTS sp_stolove_hry_zoznam;

CREATE PROCEDURE sp_stolove_hry_zoznam(IN p_id_konajuci INT UNSIGNED, IN p_hladaj VARCHAR(100), IN p_id_druh INT UNSIGNED,
  IN p_hraci INT UNSIGNED, IN p_filter VARCHAR(10), IN p_strana INT UNSIGNED, IN p_na_stranu INT UNSIGNED,
  IN p_vlastnici VARCHAR(1000), IN p_vsetci TINYINT)
BEGIN
  DECLARE v_schvalit TINYINT;
  DECLARE v_limit INT UNSIGNED;
  DECLARE v_od INT UNSIGNED;
  IF p_id_konajuci IS NULL OR fn_ma_pravo(p_id_konajuci, 'stolove_hry.zobrazit') = 0 THEN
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
     -- vlastníci: stačí jeden z vybraných, alebo (p_vsetci = 1) ju musia mať všetci
     AND (p_vlastnici IS NULL OR (SELECT COUNT(*) FROM stolove_hry_pouzivatelia o JOIN pouzivatelia u ON u.id = o.id_pouzivatelia AND u.aktivny = 1
            WHERE o.id_stolove_hry = h.id AND o.mam = 1
              AND o.id_pouzivatelia IN (SELECT t.v FROM JSON_TABLE(p_vlastnici, '$[*]' COLUMNS (v INT PATH '$')) t))
          >= IF(p_vsetci = 1, JSON_LENGTH(p_vlastnici), 1))
   ORDER BY h.nazov, h.id
   LIMIT v_od, v_limit;
END;

DROP PROCEDURE IF EXISTS sp_stolove_hry_vlastnici;

CREATE PROCEDURE sp_stolove_hry_vlastnici(IN p_id_konajuci INT UNSIGNED)
BEGIN
  IF p_id_konajuci IS NULL OR fn_ma_pravo(p_id_konajuci, 'stolove_hry.filter_vlastnikov') = 0 THEN
    CALL sp_stolove_hry_zakaz(p_id_konajuci, 'stolove_hry.vlastnici', NULL);
  END IF;
  SELECT u.id, IFNULL(NULLIF(u.zobrazene_meno, ''), u.prihlasovacie_meno) AS meno, COUNT(*) AS pocet
    FROM stolove_hry_pouzivatelia o
    JOIN pouzivatelia u ON u.id = o.id_pouzivatelia AND u.aktivny = 1
    JOIN stolove_hry h ON h.id = o.id_stolove_hry
   WHERE o.mam = 1 AND fn_stolove_hry_vidi(p_id_konajuci, h.stav, h.id_pouzivatelia_vytvoril) = 1
   GROUP BY u.id
   ORDER BY meno
   LIMIT 500;
END;
