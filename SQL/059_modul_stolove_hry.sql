-- 059: modul Stolové hry (tabuľky, práva, procedúry) podľa MD\HRAME_STOLOVE_HRY_modul_hry_navrh.md
-- Modul je odoberateľný: všetko má predponu stolove_hry, odinštalovanie je v SQL\moduly\stolove_hry_odinstalovanie.sql
SET NAMES utf8mb4;

UPDATE komponenty SET kod = 'stolove_hry', popis = 'Katalóg stolových hier a rozšírení' WHERE kod = 'hry';

UPDATE prava p JOIN komponenty k ON k.id = p.id_komponenty AND k.kod = 'stolove_hry'
   SET p.kod = REPLACE(p.kod, 'hry.', 'stolove_hry.')
 WHERE p.kod LIKE 'hry.%';

INSERT INTO prava (id_komponenty, kod, nazov, akcia, poradie, vyzaduje_2fa, popis)
  SELECT k.id, v.kod, v.nazov, v.akcia, v.poradie, v.dvafa, v.popis
    FROM komponenty k
    JOIN (
      SELECT 'stolove_hry.zobrazit' AS kod, 'Zobraziť katalóg hier' AS nazov, 'vidi' AS akcia, 10 AS poradie, 0 AS dvafa, 'Zoznam a stránky hier, prepínače mám a chcem.' AS popis
      UNION ALL SELECT 'stolove_hry.upravit', 'Upravovať hry', 'upravi', 30, 0, 'Úprava všetkých hier, ich obsahu a číselníkov.'
      UNION ALL SELECT 'stolove_hry.zmazat', 'Zmazať hru', 'zmaze', 40, 1, 'Trvalé zmazanie hry; treba kód z aplikácie.'
    ) v
   WHERE k.kod = 'stolove_hry';

INSERT INTO role_prava (id_role, id_prava)
  SELECT r.id, p.id FROM role r
    JOIN prava p ON p.kod LIKE 'stolove\_hry.%'
   WHERE (r.kod = 'admin' OR (r.kod = 'pouzivatel' AND p.kod = 'stolove_hry.zobrazit'))
     AND NOT EXISTS (SELECT 1 FROM role_prava rp WHERE rp.id_role = r.id AND rp.id_prava = p.id);

CREATE TABLE stolove_hry (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
  nazov VARCHAR(150) NOT NULL,
  typ TINYINT UNSIGNED NOT NULL DEFAULT 1 COMMENT '1 základná, 2 rozšírenie, 3 samostatné rozšírenie, 4 doplnok',
  rok_originalu SMALLINT UNSIGNED NULL,
  rok_originalu_do SMALLINT UNSIGNED NULL,
  czsk_stav ENUM('neoverene','nevydane','vydane') NOT NULL DEFAULT 'neoverene',
  rok_czsk SMALLINT UNSIGNED NULL,
  nahoda TINYINT UNSIGNED NULL COMMENT '1 až 5, NULL neuvedené',
  stav TINYINT UNSIGNED NOT NULL DEFAULT 1 COMMENT '1 návrh, 2 schválená',
  hraci_od TINYINT UNSIGNED NULL,
  hraci_do TINYINT UNSIGNED NULL,
  minuty_od SMALLINT UNSIGNED NULL,
  minuty_do SMALLINT UNSIGNED NULL,
  vek_od TINYINT UNSIGNED NULL,
  popis TEXT NULL,
  id_pouzivatelia_vytvoril INT UNSIGNED NULL,
  id_pouzivatelia_upravil INT UNSIGNED NULL,
  vytvorene DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  upravene DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  verzia INT UNSIGNED NOT NULL DEFAULT 1,
  UNIQUE KEY uq_stolove_hry_nazov (nazov),
  CONSTRAINT fk_stolove_hry_vytvoril FOREIGN KEY (id_pouzivatelia_vytvoril) REFERENCES pouzivatelia (id) ON DELETE SET NULL,
  CONSTRAINT fk_stolove_hry_upravil FOREIGN KEY (id_pouzivatelia_upravil) REFERENCES pouzivatelia (id) ON DELETE SET NULL,
  CONSTRAINT ck_stolove_hry CHECK (
        char_length(trim(nazov)) >= 1 AND typ BETWEEN 1 AND 4 AND stav IN (1,2)
    AND (rok_originalu IS NULL OR rok_originalu BETWEEN 1800 AND 2200)
    AND (rok_originalu_do IS NULL OR (rok_originalu IS NOT NULL AND rok_originalu_do BETWEEN rok_originalu AND 2200))
    AND (rok_czsk IS NULL OR (czsk_stav = 'vydane' AND rok_czsk BETWEEN 1800 AND 2200))
    AND (nahoda IS NULL OR nahoda BETWEEN 1 AND 5)
    AND (hraci_od IS NULL OR hraci_od >= 1) AND (hraci_do IS NULL OR (hraci_od IS NOT NULL AND hraci_do >= hraci_od))
    AND (minuty_od IS NULL OR minuty_od >= 1) AND (minuty_do IS NULL OR (minuty_od IS NOT NULL AND minuty_do >= minuty_od))
    AND (vek_od IS NULL OR vek_od BETWEEN 1 AND 99))
);

CREATE TABLE stolove_hry_vazby (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
  id_stolove_hry INT UNSIGNED NOT NULL,
  id_stolove_hry_rozsirenie INT UNSIGNED NOT NULL,
  UNIQUE KEY uq_stolove_hry_vazby (id_stolove_hry, id_stolove_hry_rozsirenie),
  CONSTRAINT fk_stolove_hry_vazby_hra FOREIGN KEY (id_stolove_hry) REFERENCES stolove_hry (id) ON DELETE CASCADE,
  CONSTRAINT fk_stolove_hry_vazby_rozsirenie FOREIGN KEY (id_stolove_hry_rozsirenie) REFERENCES stolove_hry (id) ON DELETE CASCADE
);

CREATE TABLE stolove_hry_pouzivatelia (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
  id_stolove_hry INT UNSIGNED NOT NULL,
  id_pouzivatelia INT UNSIGNED NOT NULL,
  mam TINYINT(1) NOT NULL DEFAULT 0,
  chcem TINYINT(1) NOT NULL DEFAULT 0,
  vytvorene DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  upravene DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  UNIQUE KEY uq_stolove_hry_pouzivatelia (id_stolove_hry, id_pouzivatelia),
  CONSTRAINT fk_stolove_hry_pouzivatelia_hra FOREIGN KEY (id_stolove_hry) REFERENCES stolove_hry (id) ON DELETE CASCADE,
  CONSTRAINT fk_stolove_hry_pouzivatelia_pouz FOREIGN KEY (id_pouzivatelia) REFERENCES pouzivatelia (id) ON DELETE CASCADE
);

CREATE TABLE stolove_hry_vydavatelia (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
  nazov VARCHAR(100) NOT NULL,
  web VARCHAR(500) NULL,
  aktivny TINYINT(1) NOT NULL DEFAULT 1,
  vytvorene DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  upravene DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  UNIQUE KEY uq_stolove_hry_vydavatelia (nazov),
  CONSTRAINT ck_stolove_hry_vydavatelia CHECK (web IS NULL OR web REGEXP '^https?://[^ <>"]+$')
);

CREATE TABLE stolove_hry_hry_vydavatelia (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
  id_stolove_hry INT UNSIGNED NOT NULL,
  id_stolove_hry_vydavatelia INT UNSIGNED NOT NULL,
  UNIQUE KEY uq_stolove_hry_hry_vydavatelia (id_stolove_hry, id_stolove_hry_vydavatelia),
  CONSTRAINT fk_stolove_hry_hv_hra FOREIGN KEY (id_stolove_hry) REFERENCES stolove_hry (id) ON DELETE CASCADE,
  CONSTRAINT fk_stolove_hry_hv_vydavatel FOREIGN KEY (id_stolove_hry_vydavatelia) REFERENCES stolove_hry_vydavatelia (id)
);

CREATE TABLE stolove_hry_autori (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
  nazov VARCHAR(100) NOT NULL,
  aktivny TINYINT(1) NOT NULL DEFAULT 1,
  vytvorene DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  upravene DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  UNIQUE KEY uq_stolove_hry_autori (nazov)
);

CREATE TABLE stolove_hry_hry_autori (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
  id_stolove_hry INT UNSIGNED NOT NULL,
  id_stolove_hry_autori INT UNSIGNED NOT NULL,
  UNIQUE KEY uq_stolove_hry_hry_autori (id_stolove_hry, id_stolove_hry_autori),
  CONSTRAINT fk_stolove_hry_ha_hra FOREIGN KEY (id_stolove_hry) REFERENCES stolove_hry (id) ON DELETE CASCADE,
  CONSTRAINT fk_stolove_hry_ha_autor FOREIGN KEY (id_stolove_hry_autori) REFERENCES stolove_hry_autori (id)
);

CREATE TABLE stolove_hry_druhy (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
  nazov VARCHAR(60) NOT NULL,
  popis VARCHAR(255) NULL,
  aktivny TINYINT(1) NOT NULL DEFAULT 1,
  vytvorene DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  upravene DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  UNIQUE KEY uq_stolove_hry_druhy (nazov)
);

CREATE TABLE stolove_hry_hry_druhy (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
  id_stolove_hry INT UNSIGNED NOT NULL,
  id_stolove_hry_druhy INT UNSIGNED NOT NULL,
  UNIQUE KEY uq_stolove_hry_hry_druhy (id_stolove_hry, id_stolove_hry_druhy),
  CONSTRAINT fk_stolove_hry_hd_hra FOREIGN KEY (id_stolove_hry) REFERENCES stolove_hry (id) ON DELETE CASCADE,
  CONSTRAINT fk_stolove_hry_hd_druh FOREIGN KEY (id_stolove_hry_druhy) REFERENCES stolove_hry_druhy (id)
);

CREATE TABLE stolove_hry_prilohy (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
  id_stolove_hry INT UNSIGNED NOT NULL,
  druh ENUM('obrazok','odkaz','video','subor','pocitacova') NOT NULL DEFAULT 'odkaz',
  nazov VARCHAR(150) NOT NULL,
  cesta VARCHAR(500) NOT NULL,
  ulozisko ENUM('server','odkaz') NOT NULL DEFAULT 'odkaz',
  velkost INT UNSIGNED NULL,
  jazyk VARCHAR(10) NULL,
  poradie INT UNSIGNED NOT NULL DEFAULT 10,
  hlavny TINYINT(1) NOT NULL DEFAULT 0,
  id_pouzivatelia_vytvoril INT UNSIGNED NULL,
  vytvorene DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  upravene DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  CONSTRAINT fk_stolove_hry_prilohy_hra FOREIGN KEY (id_stolove_hry) REFERENCES stolove_hry (id) ON DELETE CASCADE,
  CONSTRAINT fk_stolove_hry_prilohy_vytvoril FOREIGN KEY (id_pouzivatelia_vytvoril) REFERENCES pouzivatelia (id) ON DELETE SET NULL,
  CONSTRAINT ck_stolove_hry_prilohy CHECK (char_length(trim(nazov)) >= 1 AND cesta REGEXP '^(https?://|/[A-Za-z0-9_])[^ <>"]*$')
);

CREATE TABLE stolove_hry_komponenty (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
  id_stolove_hry INT UNSIGNED NOT NULL,
  id_stolove_hry_komponenty INT UNSIGNED NULL COMMENT 'nadradený riadok',
  druh ENUM('polozka','nadpis') NOT NULL DEFAULT 'polozka',
  nazov VARCHAR(150) NOT NULL,
  pocet INT UNSIGNED NULL,
  viac_nez TINYINT(1) NOT NULL DEFAULT 0,
  poradie INT UNSIGNED NOT NULL DEFAULT 10,
  vytvorene DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  upravene DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  CONSTRAINT fk_stolove_hry_komponenty_hra FOREIGN KEY (id_stolove_hry) REFERENCES stolove_hry (id) ON DELETE CASCADE,
  CONSTRAINT fk_stolove_hry_komponenty_nad FOREIGN KEY (id_stolove_hry_komponenty) REFERENCES stolove_hry_komponenty (id) ON DELETE CASCADE,
  CONSTRAINT ck_stolove_hry_komponenty CHECK (char_length(trim(nazov)) >= 1 AND (pocet IS NULL OR pocet <= 100000))
);

CREATE TABLE stolove_hry_sekcie (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
  id_stolove_hry INT UNSIGNED NOT NULL,
  nadpis VARCHAR(150) NOT NULL,
  uvod TEXT NULL,
  stlpce TINYINT UNSIGNED NOT NULL DEFAULT 1,
  poradie INT UNSIGNED NOT NULL DEFAULT 10,
  vytvorene DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  upravene DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  CONSTRAINT fk_stolove_hry_sekcie_hra FOREIGN KEY (id_stolove_hry) REFERENCES stolove_hry (id) ON DELETE CASCADE,
  CONSTRAINT ck_stolove_hry_sekcie CHECK (char_length(trim(nadpis)) >= 1 AND stlpce IN (1,2))
);

CREATE TABLE stolove_hry_sekcie_polozky (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
  id_stolove_hry_sekcie INT UNSIGNED NOT NULL,
  nazov VARCHAR(150) NULL,
  text TEXT NULL,
  id_stolove_hry_prilohy INT UNSIGNED NULL,
  poradie INT UNSIGNED NOT NULL DEFAULT 10,
  vytvorene DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  upravene DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  CONSTRAINT fk_stolove_hry_sp_sekcia FOREIGN KEY (id_stolove_hry_sekcie) REFERENCES stolove_hry_sekcie (id) ON DELETE CASCADE,
  CONSTRAINT fk_stolove_hry_sp_priloha FOREIGN KEY (id_stolove_hry_prilohy) REFERENCES stolove_hry_prilohy (id) ON DELETE SET NULL,
  CONSTRAINT ck_stolove_hry_sekcie_polozky CHECK (coalesce(nazov, '') <> '' OR coalesce(text, '') <> '')
);

INSERT INTO stolove_hry_druhy (nazov, popis) VALUES
  ('Strategická', 'O výsledku rozhoduje najmä plánovanie a premyslené ťahy, náhoda má menší vplyv.'),
  ('Rodinná', 'Zrozumiteľné pravidlá, vhodná pre deti aj dospelých pri jednom stole.'),
  ('Detská', 'Určená najmä deťom, má jednoduché pravidlá a hravé spracovanie.'),
  ('Kooperatívna', 'Hráči hrajú spolu proti hre a spoločne vyhrajú alebo prehrajú. Niektoré hry to ponúkajú len ako jeden z režimov.'),
  ('Semikooperatívna', 'Hráči spolupracujú, ale každý má aj vlastný cieľ. Vyhrať nemusia všetci.'),
  ('Tímová', 'Hrá sa na strany alebo tímy proti sebe, niekedy len v jednom z režimov.'),
  ('Tematická', 'Dôležitý je príbeh, atmosféra a svet, v ktorom sa hra odohráva.'),
  ('Kampaňová', 'Viac partií na seba nadväzuje, pokračuje v nich príbeh alebo séria misií.'),
  ('Vývoj postavy', 'Každý hrá za hrdinu, ktorý počas hry získava schopnosti, skúsenosti alebo výbavu.'),
  ('Figúrková', 'Hlavnú úlohu majú figúrky (miniatúry) postáv a jednotiek, s ktorými sa hráči pohybujú po hernom pláne alebo stole.'),
  ('Vojnová', 'Hráči velia armádam alebo jednotkám a vedú boje.'),
  ('Ovládanie území', 'Hráči súperia o prevahu v oblastiach na hernom pláne.'),
  ('Civilizačná', 'Hráč rozvíja svoj národ alebo ríšu, napríklad územie, technológie a hospodárstvo.'),
  ('Budovateľská', 'Hráč postupne stavia a rozširuje napríklad cesty, mestá alebo budovy a získava z toho výhody alebo body.'),
  ('Ekonomická', 'Dôležité je hospodáriť s peniazmi a surovinami, obchodovať alebo investovať.'),
  ('Dopravná', 'Hráči stavajú alebo využívajú dopravné trasy, napríklad železnice.'),
  ('Umiestňovanie pracovníkov', 'Hráč posiela svoje figúrky na políčka s akciami. Obsadené políčko býva pre ostatných zablokované.'),
  ('Kartová', 'Hrá sa najmä s kartami, ktoré určujú, čo môže hráč urobiť.'),
  ('Tvorba balíčka', 'Hráč má vlastný balíček kariet a počas hry si doň pridáva ďalšie, lepšie karty.'),
  ('Kocková', 'Dôležitú úlohu má hod kockami, s výsledkom hráči ďalej pracujú.'),
  ('Hoď a zapíš', 'Hodí sa kockami a každý si výsledok zapisuje alebo zakresľuje na svoj hárok.'),
  ('Zberateľská', 'Figúrky alebo karty sa dokupujú a hráč si z nich skladá vlastnú zostavu.'),
  ('Slovná', 'Z písmen sa skladajú slová, dôležitá je slovná zásoba.'),
  ('Abstraktná', 'Rozhoduje logika ťahov, téma je len doplnok, podobne ako pri šachu.'),
  ('Náučná', 'Pri hre sa hráči dozvedia skutočné fakty a zaujímavosti.');

-- ===== spoločné kontroly =====
CREATE FUNCTION fn_stolove_hry_vidi(p_id INT UNSIGNED, p_stav TINYINT, p_vytvoril INT UNSIGNED) RETURNS TINYINT
  READS SQL DATA
BEGIN
  RETURN IF(fn_ma_pravo(p_id, 'stolove_hry.zobrazit') = 1
    AND (p_stav = 2 OR IFNULL(p_vytvoril = p_id, 0) OR fn_ma_pravo(p_id, 'stolove_hry.schvalit') = 1 OR fn_ma_pravo(p_id, 'stolove_hry.upravit') = 1), 1, 0);
END;

CREATE FUNCTION fn_stolove_hry_smie_upravit(p_id INT UNSIGNED, p_stav TINYINT, p_vytvoril INT UNSIGNED) RETURNS TINYINT
  READS SQL DATA
BEGIN
  -- vlastný návrh smie upravovať jeho autor, kým nie je schválený
  RETURN IF(fn_ma_pravo(p_id, 'stolove_hry.upravit') = 1
    OR (fn_ma_pravo(p_id, 'stolove_hry.navrhnut') = 1 AND p_stav = 1 AND IFNULL(p_vytvoril = p_id, 0)), 1, 0);
END;

CREATE PROCEDURE sp_stolove_hry_zakaz(IN p_id_konajuci INT UNSIGNED, IN p_akcia VARCHAR(60), IN p_id_hry INT UNSIGNED)
BEGIN
  CALL sp_audit_zapis(p_id_konajuci, p_akcia, 'stolove_hry', p_id_hry, NULL, 0);
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRISTUP_ZAMIETNUTY';
END;

CREATE PROCEDURE sp_stolove_hry_over_citat(IN p_id_konajuci INT UNSIGNED, IN p_id_hry INT UNSIGNED)
BEGIN
  DECLARE v_stav TINYINT DEFAULT NULL;
  DECLARE v_vytvoril INT UNSIGNED DEFAULT NULL;
  SELECT stav, id_pouzivatelia_vytvoril INTO v_stav, v_vytvoril FROM stolove_hry WHERE id = p_id_hry;
  IF v_stav IS NULL OR fn_stolove_hry_vidi(p_id_konajuci, v_stav, v_vytvoril) = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'HRA_NEEXISTUJE';
  END IF;
END;

-- overí právo na zmenu hry a zamkne jej riadok do konca transakcie
CREATE PROCEDURE sp_stolove_hry_over_upravu(IN p_id_konajuci INT UNSIGNED, IN p_id_hry INT UNSIGNED, IN p_akcia VARCHAR(60))
BEGIN
  DECLARE v_stav TINYINT DEFAULT NULL;
  DECLARE v_vytvoril INT UNSIGNED DEFAULT NULL;
  IF @@in_transaction = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  SELECT stav, id_pouzivatelia_vytvoril INTO v_stav, v_vytvoril FROM stolove_hry WHERE id = p_id_hry FOR UPDATE;
  IF v_stav IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'HRA_NEEXISTUJE';
  END IF;
  IF p_id_konajuci IS NULL OR fn_stolove_hry_smie_upravit(p_id_konajuci, v_stav, v_vytvoril) = 0 THEN
    CALL sp_stolove_hry_zakaz(p_id_konajuci, p_akcia, p_id_hry);
  END IF;
END;

CREATE PROCEDURE sp_stolove_hry_zaznam(IN p_id_konajuci INT UNSIGNED, IN p_akcia VARCHAR(60), IN p_id_hry INT UNSIGNED, IN p_zmeny VARCHAR(500))
BEGIN
  UPDATE stolove_hry SET id_pouzivatelia_upravil = p_id_konajuci, upravene = NOW() WHERE id = p_id_hry;
  CALL sp_audit_zapis(p_id_konajuci, p_akcia, 'stolove_hry', p_id_hry, p_zmeny, 1);
END;

-- ===== čítanie =====
CREATE PROCEDURE sp_stolove_hry_zoznam(IN p_id_konajuci INT UNSIGNED, IN p_hladaj VARCHAR(100), IN p_id_druh INT UNSIGNED,
  IN p_hraci INT UNSIGNED, IN p_filter VARCHAR(10), IN p_strana INT UNSIGNED, IN p_na_stranu INT UNSIGNED)
BEGIN
  DECLARE v_vsetko TINYINT;
  DECLARE v_limit INT UNSIGNED;
  DECLARE v_od INT UNSIGNED;
  IF p_id_konajuci IS NULL OR fn_ma_pravo(p_id_konajuci, 'stolove_hry.zobrazit') = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRISTUP_ZAMIETNUTY';
  END IF;
  SET v_vsetko = IF(fn_ma_pravo(p_id_konajuci, 'stolove_hry.schvalit') = 1 OR fn_ma_pravo(p_id_konajuci, 'stolove_hry.upravit') = 1, 1, 0);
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
   WHERE (h.stav = 2 OR v_vsetko = 1 OR h.id_pouzivatelia_vytvoril = p_id_konajuci)
     AND (IFNULL(p_hladaj, '') = '' OR INSTR(h.nazov, p_hladaj) > 0)
     AND (p_id_druh IS NULL OR EXISTS (SELECT 1 FROM stolove_hry_hry_druhy x WHERE x.id_stolove_hry = h.id AND x.id_stolove_hry_druhy = p_id_druh))
     AND (p_hraci IS NULL OR (h.hraci_od <= p_hraci AND IFNULL(h.hraci_do, h.hraci_od) >= p_hraci))
     AND (IFNULL(p_filter, '') = '' OR (p_filter = 'mam' AND hp.mam = 1) OR (p_filter = 'chcem' AND hp.chcem = 1) OR (p_filter = 'navrhy' AND h.stav = 1))
   ORDER BY h.nazov, h.id
   LIMIT v_od, v_limit;
END;

CREATE PROCEDURE sp_stolove_hry_nacitaj(IN p_id_konajuci INT UNSIGNED, IN p_id_hry INT UNSIGNED)
BEGIN
  CALL sp_stolove_hry_over_citat(p_id_konajuci, p_id_hry);
  SELECT h.id, h.nazov, h.typ, h.stav, h.rok_originalu, h.rok_originalu_do, h.czsk_stav, h.rok_czsk, h.nahoda,
         h.hraci_od, h.hraci_do, h.minuty_od, h.minuty_do, h.vek_od, h.popis, h.verzia,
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

-- jedna časť stránky hry; každá vracia najviac 500 riadkov (obsah balenia býva dlhší ako 100)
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
    SELECT id, druh, nazov, cesta, jazyk, hlavny FROM stolove_hry_prilohy WHERE id_stolove_hry = p_id_hry ORDER BY poradie, id LIMIT 200;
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

CREATE PROCEDURE sp_stolove_hry_druhy(IN p_id_konajuci INT UNSIGNED)
BEGIN
  IF p_id_konajuci IS NULL OR fn_ma_pravo(p_id_konajuci, 'stolove_hry.zobrazit') = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRISTUP_ZAMIETNUTY';
  END IF;
  SELECT id, nazov, popis FROM stolove_hry_druhy WHERE aktivny = 1 ORDER BY id LIMIT 100;
END;

-- ===== zápis =====
CREATE PROCEDURE sp_stolove_hry_mena_uloz(IN p_id_hry INT UNSIGNED, IN p_co VARCHAR(12), IN p_mena LONGTEXT)
BEGIN
  -- mená autorov alebo vydavateľov; chýbajúce sa doplnia do číselníka
  IF p_mena IS NULL OR NOT JSON_VALID(p_mena) OR JSON_TYPE(p_mena) <> 'ARRAY' OR JSON_LENGTH(p_mena) > 20
     OR EXISTS (SELECT 1 FROM JSON_TABLE(p_mena, '$[*]' COLUMNS (n VARCHAR(400) PATH '$')) t WHERE t.n IS NULL OR CHAR_LENGTH(TRIM(t.n)) NOT BETWEEN 1 AND 100) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  IF p_co = 'autori' THEN
    INSERT IGNORE INTO stolove_hry_autori (nazov) SELECT TRIM(t.n) FROM JSON_TABLE(p_mena, '$[*]' COLUMNS (n VARCHAR(100) PATH '$')) t;
    DELETE FROM stolove_hry_hry_autori WHERE id_stolove_hry = p_id_hry;
    INSERT IGNORE INTO stolove_hry_hry_autori (id_stolove_hry, id_stolove_hry_autori)
      SELECT p_id_hry, a.id FROM JSON_TABLE(p_mena, '$[*]' COLUMNS (i FOR ORDINALITY, n VARCHAR(100) PATH '$')) t JOIN stolove_hry_autori a ON a.nazov = TRIM(t.n) ORDER BY t.i;
  ELSE
    INSERT IGNORE INTO stolove_hry_vydavatelia (nazov) SELECT TRIM(t.n) FROM JSON_TABLE(p_mena, '$[*]' COLUMNS (n VARCHAR(100) PATH '$')) t;
    DELETE FROM stolove_hry_hry_vydavatelia WHERE id_stolove_hry = p_id_hry;
    INSERT IGNORE INTO stolove_hry_hry_vydavatelia (id_stolove_hry, id_stolove_hry_vydavatelia)
      SELECT p_id_hry, a.id FROM JSON_TABLE(p_mena, '$[*]' COLUMNS (i FOR ORDINALITY, n VARCHAR(100) PATH '$')) t JOIN stolove_hry_vydavatelia a ON a.nazov = TRIM(t.n) ORDER BY t.i;
  END IF;
END;

CREATE PROCEDURE sp_stolove_hry_uloz(IN p_id_konajuci INT UNSIGNED, IN p_id_hry INT UNSIGNED, IN p_data LONGTEXT, IN p_verzia INT UNSIGNED, OUT p_id INT UNSIGNED)
BEGIN
  DECLARE v_nazov VARCHAR(400);
  DECLARE v_druhy LONGTEXT;
  -- porušené obmedzenie tabuľky, rozsah čísla alebo dĺžka textu je neplatná hodnota, obsadený názov vlastná hláška
  DECLARE EXIT HANDLER FOR 4025, 1264, 1265, 1292, 1366, 1406, 1452
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  DECLARE EXIT HANDLER FOR 1062
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NAZOV_OBSADENY';

  IF @@in_transaction = 0 OR p_data IS NULL OR NOT JSON_VALID(p_data) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  SET v_nazov = TRIM(JSON_VALUE(p_data, '$.nazov'));
  SET v_druhy = IFNULL(JSON_EXTRACT(p_data, '$.druhy'), '[]');
  IF v_nazov IS NULL OR CHAR_LENGTH(v_nazov) NOT BETWEEN 1 AND 150 OR CHAR_LENGTH(IFNULL(JSON_VALUE(p_data, '$.popis'), '')) > 10000
     OR EXISTS (SELECT 1 FROM JSON_TABLE(v_druhy, '$[*]' COLUMNS (d INT PATH '$')) t WHERE t.d IS NULL OR NOT EXISTS (SELECT 1 FROM stolove_hry_druhy x WHERE x.id = t.d)) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;

  IF p_id_hry IS NULL THEN
    IF p_id_konajuci IS NULL OR (fn_ma_pravo(p_id_konajuci, 'stolove_hry.navrhnut') = 0 AND fn_ma_pravo(p_id_konajuci, 'stolove_hry.upravit') = 0) THEN
      CALL sp_stolove_hry_zakaz(p_id_konajuci, 'stolove_hry.pridaj', NULL);
    END IF;
    INSERT INTO stolove_hry (nazov, id_pouzivatelia_vytvoril) VALUES (v_nazov, p_id_konajuci);
    SET p_id = LAST_INSERT_ID();
  ELSE
    CALL sp_stolove_hry_over_upravu(p_id_konajuci, p_id_hry, 'stolove_hry.uloz');
    IF NOT EXISTS (SELECT 1 FROM stolove_hry WHERE id = p_id_hry AND verzia = p_verzia) THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'KONFLIKT_ZMENY';
    END IF;
    SET p_id = p_id_hry;
  END IF;

  UPDATE stolove_hry SET
      nazov = v_nazov,
      typ = IFNULL(JSON_VALUE(p_data, '$.typ'), 1),
      rok_originalu = JSON_VALUE(p_data, '$.rok_originalu'),
      rok_originalu_do = JSON_VALUE(p_data, '$.rok_originalu_do'),
      czsk_stav = IFNULL(JSON_VALUE(p_data, '$.czsk_stav'), 'neoverene'),
      rok_czsk = JSON_VALUE(p_data, '$.rok_czsk'),
      nahoda = JSON_VALUE(p_data, '$.nahoda'),
      hraci_od = JSON_VALUE(p_data, '$.hraci_od'),
      hraci_do = JSON_VALUE(p_data, '$.hraci_do'),
      minuty_od = JSON_VALUE(p_data, '$.minuty_od'),
      minuty_do = JSON_VALUE(p_data, '$.minuty_do'),
      vek_od = JSON_VALUE(p_data, '$.vek_od'),
      popis = NULLIF(TRIM(IFNULL(JSON_VALUE(p_data, '$.popis'), '')), ''),
      verzia = verzia + IF(p_id_hry IS NULL, 0, 1)
    WHERE id = p_id;

  DELETE FROM stolove_hry_hry_druhy WHERE id_stolove_hry = p_id;
  INSERT IGNORE INTO stolove_hry_hry_druhy (id_stolove_hry, id_stolove_hry_druhy)
    SELECT p_id, t.d FROM JSON_TABLE(v_druhy, '$[*]' COLUMNS (d INT PATH '$')) t;
  CALL sp_stolove_hry_mena_uloz(p_id, 'autori', IFNULL(JSON_EXTRACT(p_data, '$.autori'), '[]'));
  CALL sp_stolove_hry_mena_uloz(p_id, 'vydavatelia', IFNULL(JSON_EXTRACT(p_data, '$.vydavatelia'), '[]'));
  CALL sp_stolove_hry_zaznam(p_id_konajuci, IF(p_id_hry IS NULL, 'stolove_hry.pridaj', 'stolove_hry.uloz'), p_id, NULL);
END;

CREATE PROCEDURE sp_stolove_hry_mam_chcem(IN p_id_konajuci INT UNSIGNED, IN p_id_hry INT UNSIGNED, IN p_mam TINYINT, IN p_chcem TINYINT)
BEGIN
  CALL sp_stolove_hry_over_citat(p_id_konajuci, p_id_hry);
  IF p_mam NOT IN (0, 1) OR p_chcem NOT IN (0, 1) OR p_mam IS NULL OR p_chcem IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  INSERT INTO stolove_hry_pouzivatelia (id_stolove_hry, id_pouzivatelia, mam, chcem)
    VALUES (p_id_hry, p_id_konajuci, p_mam, p_chcem)
    ON DUPLICATE KEY UPDATE mam = p_mam, chcem = p_chcem;
END;

CREATE PROCEDURE sp_stolove_hry_stav(IN p_id_konajuci INT UNSIGNED, IN p_id_hry INT UNSIGNED, IN p_stav TINYINT)
BEGIN
  IF p_id_konajuci IS NULL OR fn_ma_pravo(p_id_konajuci, 'stolove_hry.schvalit') = 0 THEN
    CALL sp_stolove_hry_zakaz(p_id_konajuci, 'stolove_hry.stav', p_id_hry);
  END IF;
  IF p_stav IS NULL OR p_stav NOT IN (1, 2) OR NOT EXISTS (SELECT 1 FROM stolove_hry WHERE id = p_id_hry) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  UPDATE stolove_hry SET stav = p_stav, verzia = verzia + 1 WHERE id = p_id_hry;
  CALL sp_stolove_hry_zaznam(p_id_konajuci, 'stolove_hry.stav', p_id_hry, CONCAT('stav ', p_stav));
END;

CREATE PROCEDURE sp_stolove_hry_zmaz(IN p_id_konajuci INT UNSIGNED, IN p_id_hry INT UNSIGNED, IN p_totp_krok BIGINT UNSIGNED)
BEGIN
  IF @@in_transaction = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  IF p_id_konajuci IS NULL OR fn_ma_pravo(p_id_konajuci, 'stolove_hry.zmazat') = 0 THEN
    CALL sp_stolove_hry_zakaz(p_id_konajuci, 'stolove_hry.zmaz', p_id_hry);
  END IF;
  IF NOT EXISTS (SELECT 1 FROM stolove_hry WHERE id = p_id_hry) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'HRA_NEEXISTUJE';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pouzivatelia WHERE id = p_id_konajuci AND dvojfaktor_zapnuty = 1) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'DVOJFAKTOR_POTREBNY';
  END IF;
  CALL sp_totp_krok_over(p_id_konajuci, p_totp_krok, 'stolove_hry.zmaz', 'stolove_hry', p_id_hry);
  DELETE FROM stolove_hry WHERE id = p_id_hry;
  CALL sp_audit_zapis(p_id_konajuci, 'stolove_hry.zmaz', 'stolove_hry', p_id_hry, NULL, 1);
END;

-- p_uroven 1 zaradí riadok pod nadradený p_id_nad (jedna úroveň)
CREATE PROCEDURE sp_stolove_hry_komponent_uloz(IN p_id_konajuci INT UNSIGNED, IN p_id_hry INT UNSIGNED, IN p_id INT UNSIGNED,
  IN p_id_nad INT UNSIGNED, IN p_druh VARCHAR(10), IN p_nazov VARCHAR(400), IN p_pocet INT, IN p_viac TINYINT)
BEGIN
  DECLARE v_nazov VARCHAR(400) DEFAULT TRIM(p_nazov);
  CALL sp_stolove_hry_over_upravu(p_id_konajuci, p_id_hry, 'stolove_hry.komponent_uloz');
  IF v_nazov IS NULL OR CHAR_LENGTH(v_nazov) NOT BETWEEN 1 AND 150 OR p_druh IS NULL OR p_druh NOT IN ('polozka', 'nadpis')
     OR (p_pocet IS NOT NULL AND p_pocet NOT BETWEEN 0 AND 100000) OR IFNULL(p_viac, 0) NOT IN (0, 1) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  IF p_id IS NULL THEN
    IF p_id_nad IS NOT NULL AND NOT EXISTS (SELECT 1 FROM stolove_hry_komponenty WHERE id = p_id_nad AND id_stolove_hry = p_id_hry AND id_stolove_hry_komponenty IS NULL) THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
    END IF;
    IF (SELECT COUNT(*) FROM stolove_hry_komponenty WHERE id_stolove_hry = p_id_hry) >= 500 THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRILIS_VELA';
    END IF;
    INSERT INTO stolove_hry_komponenty (id_stolove_hry, id_stolove_hry_komponenty, druh, nazov, pocet, viac_nez, poradie)
      SELECT p_id_hry, p_id_nad, p_druh, v_nazov, p_pocet, IFNULL(p_viac, 0), IFNULL(MAX(poradie), 0) + 10
        FROM stolove_hry_komponenty WHERE id_stolove_hry = p_id_hry;
  ELSE
    UPDATE stolove_hry_komponenty SET druh = p_druh, nazov = v_nazov, pocet = p_pocet, viac_nez = IFNULL(p_viac, 0)
     WHERE id = p_id AND id_stolove_hry = p_id_hry;
  END IF;
  CALL sp_stolove_hry_zaznam(p_id_konajuci, 'stolove_hry.komponent_uloz', p_id_hry, NULL);
END;

-- hromadné vloženie po potvrdení náhľadu: [{"nazov":..,"pocet":..,"druh":..,"viac":0|1,"uroven":0|1}]
CREATE PROCEDURE sp_stolove_hry_komponenty_vloz(IN p_id_konajuci INT UNSIGNED, IN p_id_hry INT UNSIGNED, IN p_riadky LONGTEXT)
BEGIN
  DECLARE v_i INT DEFAULT 0;
  DECLARE v_n INT;
  DECLARE v_nad INT UNSIGNED DEFAULT NULL;
  DECLARE v_poradie INT UNSIGNED;
  DECLARE v_nazov VARCHAR(400);
  DECLARE v_druh VARCHAR(10);
  DECLARE v_pocet INT;
  DECLARE v_viac INT;
  DECLARE v_uroven INT;
  DECLARE EXIT HANDLER FOR 4025, 1264, 1265, 1292, 1366, 1406
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  CALL sp_stolove_hry_over_upravu(p_id_konajuci, p_id_hry, 'stolove_hry.komponenty_vloz');
  IF p_riadky IS NULL OR NOT JSON_VALID(p_riadky) OR JSON_TYPE(p_riadky) <> 'ARRAY' OR JSON_LENGTH(p_riadky) NOT BETWEEN 1 AND 500 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  SET v_n = JSON_LENGTH(p_riadky);
  IF v_n + (SELECT COUNT(*) FROM stolove_hry_komponenty WHERE id_stolove_hry = p_id_hry) > 500 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRILIS_VELA';
  END IF;
  SELECT IFNULL(MAX(poradie), 0) INTO v_poradie FROM stolove_hry_komponenty WHERE id_stolove_hry = p_id_hry;
  WHILE v_i < v_n DO
    SET v_nazov = TRIM(JSON_VALUE(p_riadky, CONCAT('$[', v_i, '].nazov')));
    SET v_druh = IFNULL(JSON_VALUE(p_riadky, CONCAT('$[', v_i, '].druh')), 'polozka');
    SET v_pocet = JSON_VALUE(p_riadky, CONCAT('$[', v_i, '].pocet'));
    SET v_viac = IFNULL(JSON_VALUE(p_riadky, CONCAT('$[', v_i, '].viac')), 0);
    SET v_uroven = IFNULL(JSON_VALUE(p_riadky, CONCAT('$[', v_i, '].uroven')), 0);
    IF v_nazov IS NULL OR CHAR_LENGTH(v_nazov) NOT BETWEEN 1 AND 150 OR v_druh NOT IN ('polozka', 'nadpis')
       OR (v_pocet IS NOT NULL AND v_pocet NOT BETWEEN 0 AND 100000) OR v_viac NOT IN (0, 1) THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
    END IF;
    SET v_poradie = v_poradie + 10;
    INSERT INTO stolove_hry_komponenty (id_stolove_hry, id_stolove_hry_komponenty, druh, nazov, pocet, viac_nez, poradie)
      VALUES (p_id_hry, IF(v_uroven = 1, v_nad, NULL), v_druh, v_nazov, v_pocet, v_viac, v_poradie);
    IF v_uroven <> 1 THEN
      SET v_nad = LAST_INSERT_ID();
    END IF;
    SET v_i = v_i + 1;
  END WHILE;
  CALL sp_stolove_hry_zaznam(p_id_konajuci, 'stolove_hry.komponenty_vloz', p_id_hry, CONCAT('riadkov ', v_n));
END;

CREATE PROCEDURE sp_stolove_hry_sekcia_uloz(IN p_id_konajuci INT UNSIGNED, IN p_id_hry INT UNSIGNED, IN p_id INT UNSIGNED,
  IN p_nadpis VARCHAR(400), IN p_uvod TEXT, IN p_stlpce TINYINT)
BEGIN
  DECLARE EXIT HANDLER FOR 4025, 1264, 1366, 1406
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  CALL sp_stolove_hry_over_upravu(p_id_konajuci, p_id_hry, 'stolove_hry.sekcia_uloz');
  IF p_id IS NULL THEN
    IF (SELECT COUNT(*) FROM stolove_hry_sekcie WHERE id_stolove_hry = p_id_hry) >= 50 THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRILIS_VELA';
    END IF;
    INSERT INTO stolove_hry_sekcie (id_stolove_hry, nadpis, uvod, stlpce, poradie)
      SELECT p_id_hry, TRIM(p_nadpis), NULLIF(TRIM(p_uvod), ''), IFNULL(p_stlpce, 1), IFNULL(MAX(poradie), 0) + 10
        FROM stolove_hry_sekcie WHERE id_stolove_hry = p_id_hry;
  ELSE
    UPDATE stolove_hry_sekcie SET nadpis = TRIM(p_nadpis), uvod = NULLIF(TRIM(p_uvod), ''), stlpce = IFNULL(p_stlpce, 1)
     WHERE id = p_id AND id_stolove_hry = p_id_hry;
  END IF;
  CALL sp_stolove_hry_zaznam(p_id_konajuci, 'stolove_hry.sekcia_uloz', p_id_hry, NULL);
END;

CREATE PROCEDURE sp_stolove_hry_polozka_uloz(IN p_id_konajuci INT UNSIGNED, IN p_id_hry INT UNSIGNED, IN p_id INT UNSIGNED,
  IN p_id_sekcie INT UNSIGNED, IN p_nazov VARCHAR(400), IN p_text TEXT, IN p_id_prilohy INT UNSIGNED)
BEGIN
  DECLARE EXIT HANDLER FOR 4025, 1264, 1366, 1406
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  CALL sp_stolove_hry_over_upravu(p_id_konajuci, p_id_hry, 'stolove_hry.polozka_uloz');
  IF NOT EXISTS (SELECT 1 FROM stolove_hry_sekcie WHERE id = p_id_sekcie AND id_stolove_hry = p_id_hry)
     OR (p_id_prilohy IS NOT NULL AND NOT EXISTS (SELECT 1 FROM stolove_hry_prilohy WHERE id = p_id_prilohy AND id_stolove_hry = p_id_hry AND druh = 'obrazok')) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  IF p_id IS NULL THEN
    IF (SELECT COUNT(*) FROM stolove_hry_sekcie_polozky WHERE id_stolove_hry_sekcie = p_id_sekcie) >= 100 THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRILIS_VELA';
    END IF;
    INSERT INTO stolove_hry_sekcie_polozky (id_stolove_hry_sekcie, nazov, text, id_stolove_hry_prilohy, poradie)
      SELECT p_id_sekcie, NULLIF(TRIM(p_nazov), ''), NULLIF(TRIM(p_text), ''), p_id_prilohy, IFNULL(MAX(poradie), 0) + 10
        FROM stolove_hry_sekcie_polozky WHERE id_stolove_hry_sekcie = p_id_sekcie;
  ELSE
    UPDATE stolove_hry_sekcie_polozky SET nazov = NULLIF(TRIM(p_nazov), ''), text = NULLIF(TRIM(p_text), ''), id_stolove_hry_prilohy = p_id_prilohy
     WHERE id = p_id AND id_stolove_hry_sekcie = p_id_sekcie;
  END IF;
  CALL sp_stolove_hry_zaznam(p_id_konajuci, 'stolove_hry.polozka_uloz', p_id_hry, NULL);
END;

CREATE PROCEDURE sp_stolove_hry_priloha_uloz(IN p_id_konajuci INT UNSIGNED, IN p_id_hry INT UNSIGNED, IN p_id INT UNSIGNED,
  IN p_druh VARCHAR(12), IN p_nazov VARCHAR(400), IN p_cesta VARCHAR(600), IN p_jazyk VARCHAR(20), IN p_hlavny TINYINT)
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
    INSERT INTO stolove_hry_prilohy (id_stolove_hry, druh, nazov, cesta, jazyk, hlavny, id_pouzivatelia_vytvoril, poradie)
      SELECT p_id_hry, p_druh, TRIM(p_nazov), TRIM(p_cesta), NULLIF(TRIM(p_jazyk), ''), IFNULL(p_hlavny, 0), p_id_konajuci, IFNULL(MAX(poradie), 0) + 10
        FROM stolove_hry_prilohy WHERE id_stolove_hry = p_id_hry;
  ELSE
    UPDATE stolove_hry_prilohy SET druh = p_druh, nazov = TRIM(p_nazov), cesta = TRIM(p_cesta), jazyk = NULLIF(TRIM(p_jazyk), ''), hlavny = IFNULL(p_hlavny, 0)
     WHERE id = p_id AND id_stolove_hry = p_id_hry;
  END IF;
  CALL sp_stolove_hry_zaznam(p_id_konajuci, 'stolove_hry.priloha_uloz', p_id_hry, NULL);
END;

-- zmazanie riadku z obsahu hry; pri komponente s podriadenými p_aj_podriadene = 0 ich povýši
CREATE PROCEDURE sp_stolove_hry_cast_zmaz(IN p_id_konajuci INT UNSIGNED, IN p_id_hry INT UNSIGNED, IN p_cast VARCHAR(12), IN p_id INT UNSIGNED, IN p_aj_podriadene TINYINT)
BEGIN
  CALL sp_stolove_hry_over_upravu(p_id_konajuci, p_id_hry, 'stolove_hry.cast_zmaz');
  IF p_cast = 'komponenty' THEN
    IF IFNULL(p_aj_podriadene, 0) = 0 THEN
      UPDATE stolove_hry_komponenty SET id_stolove_hry_komponenty = NULL WHERE id_stolove_hry_komponenty = p_id AND id_stolove_hry = p_id_hry;
    END IF;
    DELETE FROM stolove_hry_komponenty WHERE id = p_id AND id_stolove_hry = p_id_hry;
  ELSEIF p_cast = 'sekcie' THEN
    DELETE FROM stolove_hry_sekcie WHERE id = p_id AND id_stolove_hry = p_id_hry;
  ELSEIF p_cast = 'polozky' THEN
    DELETE FROM stolove_hry_sekcie_polozky WHERE id = p_id AND id_stolove_hry_sekcie IN (SELECT id FROM stolove_hry_sekcie WHERE id_stolove_hry = p_id_hry);
  ELSEIF p_cast = 'prilohy' THEN
    DELETE FROM stolove_hry_prilohy WHERE id = p_id AND id_stolove_hry = p_id_hry;
  ELSEIF p_cast = 'vazby' THEN
    DELETE FROM stolove_hry_vazby WHERE id = p_id AND (id_stolove_hry = p_id_hry OR id_stolove_hry_rozsirenie = p_id_hry);
  ELSE
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  CALL sp_stolove_hry_zaznam(p_id_konajuci, 'stolove_hry.cast_zmaz', p_id_hry, p_cast);
END;

-- posun riadku o jedno miesto medzi súrodencami: poradie sa vymení so susedom
CREATE PROCEDURE sp_stolove_hry_posun(IN p_id_konajuci INT UNSIGNED, IN p_id_hry INT UNSIGNED, IN p_cast VARCHAR(12), IN p_id INT UNSIGNED, IN p_smer TINYINT)
BEGIN
  DECLARE v_por INT UNSIGNED DEFAULT NULL;
  DECLARE v_skupina INT UNSIGNED DEFAULT NULL;
  DECLARE v_sused INT UNSIGNED DEFAULT NULL;
  DECLARE v_sused_por INT UNSIGNED DEFAULT NULL;
  CALL sp_stolove_hry_over_upravu(p_id_konajuci, p_id_hry, 'stolove_hry.posun');
  IF p_smer IS NULL OR p_smer NOT IN (-1, 1) OR p_cast IS NULL OR p_cast NOT IN ('komponenty', 'sekcie', 'polozky', 'prilohy') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  -- spoločný pohľad na riadky jednej časti: id, skupina súrodencov, poradie
  DROP TEMPORARY TABLE IF EXISTS tmp_stolove_hry_posun;
  CREATE TEMPORARY TABLE tmp_stolove_hry_posun (id INT UNSIGNED PRIMARY KEY, skupina INT UNSIGNED NOT NULL, poradie INT UNSIGNED NOT NULL);
  IF p_cast = 'komponenty' THEN
    INSERT INTO tmp_stolove_hry_posun SELECT id, IFNULL(id_stolove_hry_komponenty, 0), poradie FROM stolove_hry_komponenty WHERE id_stolove_hry = p_id_hry;
  ELSEIF p_cast = 'sekcie' THEN
    INSERT INTO tmp_stolove_hry_posun SELECT id, 0, poradie FROM stolove_hry_sekcie WHERE id_stolove_hry = p_id_hry;
  ELSEIF p_cast = 'polozky' THEN
    INSERT INTO tmp_stolove_hry_posun SELECT i.id, i.id_stolove_hry_sekcie, i.poradie FROM stolove_hry_sekcie_polozky i
      JOIN stolove_hry_sekcie s ON s.id = i.id_stolove_hry_sekcie AND s.id_stolove_hry = p_id_hry;
  ELSE
    INSERT INTO tmp_stolove_hry_posun SELECT id, 0, poradie FROM stolove_hry_prilohy WHERE id_stolove_hry = p_id_hry;
  END IF;
  SELECT skupina, poradie INTO v_skupina, v_por FROM tmp_stolove_hry_posun WHERE id = p_id;
  IF v_por IS NOT NULL THEN
    IF p_smer = -1 THEN
      SET v_sused = (SELECT id FROM tmp_stolove_hry_posun WHERE skupina = v_skupina AND poradie < v_por ORDER BY poradie DESC LIMIT 1);
    ELSE
      SET v_sused = (SELECT id FROM tmp_stolove_hry_posun WHERE skupina = v_skupina AND poradie > v_por ORDER BY poradie LIMIT 1);
    END IF;
  END IF;
  IF v_sused IS NOT NULL THEN
    SET v_sused_por = (SELECT poradie FROM tmp_stolove_hry_posun WHERE id = v_sused);
    IF p_cast = 'komponenty' THEN
      UPDATE stolove_hry_komponenty SET poradie = IF(id = p_id, v_sused_por, v_por) WHERE id IN (p_id, v_sused);
    ELSEIF p_cast = 'sekcie' THEN
      UPDATE stolove_hry_sekcie SET poradie = IF(id = p_id, v_sused_por, v_por) WHERE id IN (p_id, v_sused);
    ELSEIF p_cast = 'polozky' THEN
      UPDATE stolove_hry_sekcie_polozky SET poradie = IF(id = p_id, v_sused_por, v_por) WHERE id IN (p_id, v_sused);
    ELSE
      UPDATE stolove_hry_prilohy SET poradie = IF(id = p_id, v_sused_por, v_por) WHERE id IN (p_id, v_sused);
    END IF;
    CALL sp_stolove_hry_zaznam(p_id_konajuci, 'stolove_hry.posun', p_id_hry, p_cast);
  END IF;
  DROP TEMPORARY TABLE tmp_stolove_hry_posun;
END;

-- rozšírenie sa pripája podľa presného názvu existujúcej hry (môže patriť k viacerým hrám)
CREATE PROCEDURE sp_stolove_hry_vazba_pridaj(IN p_id_konajuci INT UNSIGNED, IN p_id_hry INT UNSIGNED, IN p_nazov VARCHAR(400))
BEGIN
  DECLARE v_id INT UNSIGNED DEFAULT NULL;
  CALL sp_stolove_hry_over_upravu(p_id_konajuci, p_id_hry, 'stolove_hry.vazba_pridaj');
  SET v_id = (SELECT id FROM stolove_hry h WHERE h.nazov = TRIM(p_nazov) AND fn_stolove_hry_vidi(p_id_konajuci, h.stav, h.id_pouzivatelia_vytvoril) = 1);
  IF v_id IS NULL OR v_id = p_id_hry
     OR EXISTS (SELECT 1 FROM stolove_hry_vazby WHERE id_stolove_hry = v_id AND id_stolove_hry_rozsirenie = p_id_hry) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'HRA_NEEXISTUJE';
  END IF;
  INSERT IGNORE INTO stolove_hry_vazby (id_stolove_hry, id_stolove_hry_rozsirenie) VALUES (p_id_hry, v_id);
  CALL sp_stolove_hry_zaznam(p_id_konajuci, 'stolove_hry.vazba_pridaj', p_id_hry, NULL);
END;
