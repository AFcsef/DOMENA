-- 080: ponuky hodnôt (rozsahy) modulu Stolové hry sa dajú meniť v nastaveniach s osobitným právom (Martin 24. 12.)
SET NAMES utf8mb4;

CREATE TABLE stolove_hry_rozsahy (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
  kluc VARCHAR(30) NOT NULL,
  zoznam TINYINT(1) NOT NULL,
  hodnota VARCHAR(400) NOT NULL,
  predvolena VARCHAR(400) NOT NULL,
  min_hodnota INT UNSIGNED NOT NULL,
  max_hodnota INT UNSIGNED NOT NULL,
  poradie INT UNSIGNED NOT NULL,
  verzia INT UNSIGNED NOT NULL DEFAULT 1,
  id_pouzivatelia_zmenil INT UNSIGNED NULL,
  upravene DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  UNIQUE KEY uq_stolove_hry_rozsahy (kluc),
  CONSTRAINT fk_stolove_hry_rozsahy_zmenil FOREIGN KEY (id_pouzivatelia_zmenil) REFERENCES pouzivatelia (id) ON DELETE SET NULL
);

INSERT INTO stolove_hry_rozsahy (kluc, zoznam, hodnota, predvolena, min_hodnota, max_hodnota, poradie) VALUES
  ('filter_hraci_max', 0, '8', '8', 2, 99, 10),
  ('filter_minuty', 1, '30,60,90,120,180', '30,60,90,120,180', 1, 999, 20),
  ('filter_vek', 1, '6,8,10,12,14,18', '6,8,10,12,14,18', 1, 99, 30),
  ('editor_hraci', 1, '1,2,3,4,5,6,7,8,9,10,12', '1,2,3,4,5,6,7,8,9,10,12', 1, 99, 40),
  ('editor_minuty', 1, '5,10,15,20,30,40,45,60,70,75,80,90,100,120,130,140,150,180,240,300', '5,10,15,20,30,40,45,60,70,75,80,90,100,120,130,140,150,180,240,300', 1, 999, 50),
  ('editor_vek', 1, '3,4,5,6,7,8,9,10,11,12,13,14,16,18', '3,4,5,6,7,8,9,10,11,12,13,14,16,18', 1, 99, 60),
  ('rok_od', 0, '1950', '1950', 1800, 2100, 70);

DROP PROCEDURE IF EXISTS sp_stolove_hry_rozsahy;

CREATE PROCEDURE sp_stolove_hry_rozsahy(IN p_id_konajuci INT UNSIGNED)
BEGIN
  IF p_id_konajuci IS NULL OR (fn_ma_pravo(p_id_konajuci, 'stolove_hry.zobrazit') = 0 AND fn_ma_pravo(p_id_konajuci, 'stolove_hry.upravit_rozsahy') = 0) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRISTUP_ZAMIETNUTY';
  END IF;
  SELECT kluc, zoznam, hodnota, predvolena, min_hodnota, max_hodnota, verzia FROM stolove_hry_rozsahy ORDER BY poradie, id LIMIT 100;
END;

DROP PROCEDURE IF EXISTS sp_stolove_hry_rozsah_uloz;

CREATE PROCEDURE sp_stolove_hry_rozsah_uloz(IN p_id_konajuci INT UNSIGNED, IN p_kluc VARCHAR(30), IN p_hodnota VARCHAR(400), IN p_verzia INT UNSIGNED)
BEGIN
  DECLARE v_zoznam TINYINT;
  DECLARE v_min INT UNSIGNED;
  DECLARE v_max INT UNSIGNED;
  DECLARE v_hodnota VARCHAR(400);
  IF p_id_konajuci IS NULL OR fn_ma_pravo(p_id_konajuci, 'stolove_hry.upravit_rozsahy') = 0 THEN
    CALL sp_stolove_hry_zakaz(p_id_konajuci, 'stolove_hry.rozsah', NULL);
  END IF;
  SELECT zoznam, min_hodnota, max_hodnota INTO v_zoznam, v_min, v_max FROM stolove_hry_rozsahy WHERE kluc = p_kluc;
  SET v_hodnota = REPLACE(IFNULL(p_hodnota, ''), ' ', '');
  -- len čísla oddelené čiarkou (najviac 60), pri jednom čísle bez čiarky
  IF v_zoznam IS NULL OR v_hodnota NOT RLIKE '^[0-9]{1,4}(,[0-9]{1,4}){0,59}$' OR (v_zoznam = 0 AND INSTR(v_hodnota, ',') > 0)
     OR EXISTS (SELECT 1 FROM JSON_TABLE(CONCAT('[', v_hodnota, ']'), '$[*]' COLUMNS (c INT PATH '$')) t WHERE t.c IS NULL OR t.c NOT BETWEEN v_min AND v_max) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  -- zoradené a bez opakovania
  IF v_zoznam = 1 THEN
    SELECT GROUP_CONCAT(DISTINCT t.c ORDER BY t.c SEPARATOR ',') INTO v_hodnota
      FROM JSON_TABLE(CONCAT('[', v_hodnota, ']'), '$[*]' COLUMNS (c INT PATH '$')) t;
  END IF;
  UPDATE stolove_hry_rozsahy SET hodnota = v_hodnota, id_pouzivatelia_zmenil = p_id_konajuci, verzia = verzia + 1
   WHERE kluc = p_kluc AND verzia = p_verzia;
  IF ROW_COUNT() = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'KONFLIKT_ZMENY';
  END IF;
  CALL sp_audit_zapis(p_id_konajuci, 'stolove_hry.rozsah', 'stolove_hry', NULL, LEFT(CONCAT(p_kluc, '=', v_hodnota), 500), 1);
END;

INSERT INTO prava (id_komponenty, kod, nazov, akcia, poradie, vyzaduje_2fa, popis)
  SELECT id_komponenty, 'stolove_hry.upravit_rozsahy', 'Upraviť ponuky hodnôt (rozsahy)', 'osobitne', 90, 0,
         'Počty hráčov, dĺžky, vek a roky, z ktorých sa vyberá vo filtri a v editore.'
    FROM prava WHERE kod = 'stolove_hry.zobrazit';

INSERT INTO role_prava (id_role, id_prava)
  SELECT r.id, p.id FROM role r JOIN prava p ON p.kod = 'stolove_hry.upravit_rozsahy' WHERE r.kod = 'admin';

INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, parametre, max_dlzka, popis)
  SELECT k.id, v.kluc, 'text', v.hodnota, v.hodnota, v.parametre, 200, 'Stolové hry: nastavenia'
    FROM komponenty k
    JOIN (
      SELECT 'stolove_hry.nastavenia' AS kluc, 'Nastavenia hier' AS hodnota, NULL AS parametre
      UNION ALL SELECT 'stolove_hry.nastavenia_popis', 'Ponuky hodnôt, z ktorých sa vyberá vo filtri a v editore hier.', NULL
      UNION ALL SELECT 'stolove_hry.viac_ako', 'viac ako {pocet}', 'pocet'
      UNION ALL SELECT 'stolove_hry.rozsah.filter_hraci_max', 'Filter: najvyšší počet hráčov v ponuke', NULL
      UNION ALL SELECT 'stolove_hry.rozsah.filter_minuty', 'Filter: dĺžky hry v minútach', NULL
      UNION ALL SELECT 'stolove_hry.rozsah.filter_vek', 'Filter: vek najmladšieho hráča', NULL
      UNION ALL SELECT 'stolove_hry.rozsah.editor_hraci', 'Editor: počty hráčov', NULL
      UNION ALL SELECT 'stolove_hry.rozsah.editor_minuty', 'Editor: dĺžky v minútach', NULL
      UNION ALL SELECT 'stolove_hry.rozsah.editor_vek', 'Editor: vek hráča od', NULL
      UNION ALL SELECT 'stolove_hry.rozsah.rok_od', 'Editor: najstarší rok vydania', NULL
      UNION ALL SELECT 'stolove_hry.rozsah_chyba', 'Zadajte čísla od {min} do {max}, viac čísel oddeľte čiarkou.', 'min,max'
      UNION ALL SELECT 'stolove_hry.rozsah_povodne', 'Pôvodná hodnota: {hodnota}', 'hodnota'
    ) v
   WHERE k.kod = 'stolove_hry';
