-- HRAME_STOLOVE_HRY – krok 011: overovacie tokeny, ochrana TOTP, zmena a reset hesla
-- Aktualizované: 22. 12. 2026 (AFCSEF-PC)
-- STAV: Martin schválil štruktúry (A tabuľka, B stĺpec) a zoznam procedúr (C). Plné telá nižšie sú NA SCHVÁLENIE.
--       NESPÚŠŤAŤ bez Martinovho výslovného „spusti" v tomto vlákne a bez zálohy.
-- Poznámka k nástroju: db.php rozdeľuje súbor na riadkoch začínajúcich CREATE/INSERT; pred spustením sa doplní aj ALTER.
-- Chybové kódy: NEPLATNA_HODNOTA, PRISTUP_ZAMIETNUTY, POUZIVATEL_EXISTUJE, POZVANKA_NEPLATNA, NEPLATNE_MENO, NEPLATNY_HASH (existujúce)
--               + nový TOKEN_NEPLATNY (v PHP sa pridá do mapovania DbChyba).

-- 1) Tabuľka overovacie_tokeny
CREATE TABLE overovacie_tokeny (
  id              INT UNSIGNED NOT NULL AUTO_INCREMENT,
  id_pouzivatelia INT UNSIGNED NOT NULL,
  ucel            VARCHAR(20)  NOT NULL,
  email           VARCHAR(190) NULL DEFAULT NULL,
  token_hash      CHAR(64)     NOT NULL,
  platne_do       DATETIME     NOT NULL,
  pouzity_o       DATETIME     NULL DEFAULT NULL,
  vytvorene       DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_overovacie_tokeny_token_hash (token_hash),
  KEY ix_overovacie_tokeny_pouzivatel (id_pouzivatelia, ucel, vytvorene),
  CONSTRAINT fk_overovacie_tokeny_pouzivatel FOREIGN KEY (id_pouzivatelia) REFERENCES pouzivatelia (id) ON DELETE CASCADE,
  CONSTRAINT ck_overovacie_tokeny_ucel CHECK (ucel IN ('registracia','zmena_emailu','reset_hesla'))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 2) Stĺpec proti opakovanému použitiu TOTP kódu
ALTER TABLE pouzivatelia
  ADD COLUMN dvojfaktor_posledny_krok BIGINT UNSIGNED NULL DEFAULT NULL AFTER dvojfaktor_tajomstvo,
  ADD COLUMN heslo_zmenene_o DATETIME NULL DEFAULT NULL AFTER heslo_hash;
-- heslo_zmenene_o: čas poslednej zmeny/resetu hesla; relácie vzniknuté pred ním sú neplatné

-- 3) Registrácia z pozvánky: účet vznikne s neoverený e-mailom a hneď sa vloží token 'registracia' (24 h)
CREATE OR REPLACE PROCEDURE sp_pozvanky_prijmi (
  IN  p_token_hash         CHAR(64),
  IN  p_prihlasovacie_meno VARCHAR(50),
  IN  p_heslo_hash         VARCHAR(255),
  IN  p_overovaci_hash     CHAR(64),
  OUT p_id                 INT UNSIGNED
)
BEGIN
  DECLARE v_pozvanka INT UNSIGNED;
  DECLARE v_email    VARCHAR(190);
  DECLARE v_meno     VARCHAR(80);

  DECLARE EXIT HANDLER FOR 1062
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'POUZIVATEL_EXISTUJE';

  IF @@in_transaction = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  IF p_token_hash IS NULL OR NOT (p_token_hash REGEXP '^[0-9a-f]{64}$')
     OR p_overovaci_hash IS NULL OR NOT (p_overovaci_hash REGEXP '^[0-9a-f]{64}$') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'POZVANKA_NEPLATNA';
  END IF;
  IF p_prihlasovacie_meno IS NULL OR NOT (TRIM(p_prihlasovacie_meno) REGEXP '^[A-Za-z0-9._-]{3,50}$') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNE_MENO';
  END IF;
  IF p_heslo_hash IS NULL OR NOT (p_heslo_hash REGEXP '^\\$(argon2id\\$|2y\\$)') OR CHAR_LENGTH(p_heslo_hash) < 50 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNY_HASH';
  END IF;

  SELECT id, email, meno_pozvaneho INTO v_pozvanka, v_email, v_meno
    FROM pozvanky
   WHERE token_hash = p_token_hash AND stav = 'odoslana' AND platne_do > NOW()
   LIMIT 1 FOR UPDATE;
  IF v_pozvanka IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'POZVANKA_NEPLATNA';
  END IF;

  -- e-mail sa berie z pozvánky; email_overeny_o ostáva NULL do potvrdenia odkazom
  INSERT INTO pouzivatelia (prihlasovacie_meno, email, heslo_hash, zobrazene_meno)
  VALUES (TRIM(p_prihlasovacie_meno), LOWER(TRIM(v_email)), p_heslo_hash, NULLIF(TRIM(v_meno), ''));
  SET p_id = LAST_INSERT_ID();

  INSERT INTO pouzivatelia_role (id_pouzivatelia, id_role) SELECT p_id, id FROM role WHERE kod = 'pouzivatel';
  UPDATE pozvanky SET stav = 'prijata', id_pouzivatelia_pozvany = p_id WHERE id = v_pozvanka;

  INSERT INTO overovacie_tokeny (id_pouzivatelia, ucel, token_hash, platne_do)
  VALUES (p_id, 'registracia', p_overovaci_hash, NOW() + INTERVAL 24 HOUR);

  INSERT INTO audit_zmien (id_pouzivatelia_konajuci, akcia, objekt, id_objektu, zmeny, uspesne)
  VALUES (p_id, 'pozvanky.prijmi', 'pozvanky', v_pozvanka, 'registracia z pozvanky, email caka na overenie', 1);
END;

-- 4) Žiadosť o nový odkaz (registrácia) alebo reset hesla. Neznámy e-mail = p_id NULL bez chyby (PHP odpovie vždy rovnako).
CREATE PROCEDURE sp_overovacie_tokeny_poziadaj (
  IN  p_email      VARCHAR(190),
  IN  p_ucel       VARCHAR(20),
  IN  p_token_hash CHAR(64),
  OUT p_id         INT UNSIGNED
)
BEGIN
  DECLARE v_id INT UNSIGNED DEFAULT NULL;
  DECLARE v_pocet INT DEFAULT 0;

  SET p_id = NULL;
  IF p_ucel IS NULL OR p_ucel NOT IN ('registracia','reset_hesla')
     OR p_token_hash IS NULL OR NOT (p_token_hash REGEXP '^[0-9a-f]{64}$')
     OR p_email IS NULL OR p_email NOT LIKE '_%@_%._%' OR CHAR_LENGTH(p_email) > 190 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;

  -- registrácia: len neoverený aktívny účet; reset: len overený aktívny účet
  SELECT id INTO v_id FROM pouzivatelia
   WHERE email = LOWER(TRIM(p_email)) AND aktivny = 1
     AND ((p_ucel = 'registracia' AND email_overeny_o IS NULL)
       OR (p_ucel = 'reset_hesla'  AND email_overeny_o IS NOT NULL))
   LIMIT 1;
  IF v_id IS NOT NULL THEN
    SELECT COUNT(*) INTO v_pocet FROM overovacie_tokeny
     WHERE id_pouzivatelia = v_id AND ucel = p_ucel AND vytvorene > NOW() - INTERVAL 1 HOUR;
    IF v_pocet < 3 THEN
      UPDATE overovacie_tokeny SET platne_do = NOW()
       WHERE id_pouzivatelia = v_id AND ucel = p_ucel AND pouzity_o IS NULL AND platne_do > NOW();
      INSERT INTO overovacie_tokeny (id_pouzivatelia, ucel, token_hash, platne_do)
      VALUES (v_id, p_ucel, p_token_hash, NOW() + INTERVAL IF(p_ucel = 'registracia', 1440, 30) MINUTE);
      INSERT INTO audit_zmien (id_pouzivatelia_konajuci, akcia, objekt, id_objektu, zmeny, uspesne)
      VALUES (NULL, CONCAT('tokeny.poziadaj.', p_ucel), 'overovacie_tokeny', v_id, NULL, 1);
      SET p_id = v_id;
    END IF;
  END IF;
END;

-- 5) Overenie tokenu (registrácia, zmena e-mailu). Musí bežať v transakcii, token sa zamkne a použije jedenkrát.
CREATE PROCEDURE sp_overovacie_tokeny_over (
  IN  p_token_hash CHAR(64),
  OUT p_ucel       VARCHAR(20),
  OUT p_id         INT UNSIGNED
)
BEGIN
  DECLARE v_token INT UNSIGNED DEFAULT NULL;
  DECLARE v_email VARCHAR(190) DEFAULT NULL;

  DECLARE EXIT HANDLER FOR 1062
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'POUZIVATEL_EXISTUJE';

  IF @@in_transaction = 0 OR p_token_hash IS NULL OR NOT (p_token_hash REGEXP '^[0-9a-f]{64}$') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;

  SELECT id, id_pouzivatelia, ucel, email INTO v_token, p_id, p_ucel, v_email
    FROM overovacie_tokeny
   WHERE token_hash = p_token_hash AND pouzity_o IS NULL AND platne_do > NOW()
     AND ucel IN ('registracia','zmena_emailu')
   LIMIT 1 FOR UPDATE;
  IF v_token IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'TOKEN_NEPLATNY';
  END IF;

  UPDATE overovacie_tokeny SET pouzity_o = NOW() WHERE id = v_token;
  IF p_ucel = 'registracia' THEN
    UPDATE pouzivatelia SET email_overeny_o = NOW() WHERE id = p_id AND aktivny = 1 AND email_overeny_o IS NULL;
  ELSE
    UPDATE pouzivatelia SET email = v_email, email_overeny_o = NOW() WHERE id = p_id AND aktivny = 1;
  END IF;
  INSERT INTO audit_zmien (id_pouzivatelia_konajuci, akcia, objekt, id_objektu, zmeny, uspesne)
  VALUES (p_id, CONCAT('tokeny.over.', p_ucel), 'pouzivatelia', p_id, 'email', 1);
END;

-- 6) Žiadosť o zmenu e-mailu (len sám za seba). Starý e-mail platí do potvrdenia.
--    p_vytvorene = 0 keď e-mail už existuje alebo je prekročený limit (PHP odpovie rovnako, nezistí sa existencia e-mailu).
CREATE PROCEDURE sp_pouzivatelia_email_zmen_ziadost (
  IN  p_id_konajuci INT UNSIGNED,
  IN  p_novy_email  VARCHAR(190),
  IN  p_token_hash  CHAR(64),
  OUT p_vytvorene   TINYINT
)
BEGIN
  DECLARE v_pocet INT DEFAULT 0;

  SET p_vytvorene = 0;
  IF p_novy_email IS NULL OR p_novy_email NOT LIKE '_%@_%._%' OR CHAR_LENGTH(p_novy_email) > 190
     OR p_token_hash IS NULL OR NOT (p_token_hash REGEXP '^[0-9a-f]{64}$') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pouzivatelia WHERE id = p_id_konajuci AND aktivny = 1 AND email_overeny_o IS NOT NULL) THEN
    INSERT INTO audit_zmien (id_pouzivatelia_konajuci, akcia, objekt, uspesne)
    VALUES (NULL, 'pouzivatelia.email_zmen_ziadost', 'pouzivatelia', 0);
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRISTUP_ZAMIETNUTY';
  END IF;

  SELECT COUNT(*) INTO v_pocet FROM overovacie_tokeny
   WHERE id_pouzivatelia = p_id_konajuci AND ucel = 'zmena_emailu' AND vytvorene > NOW() - INTERVAL 1 HOUR;
  IF v_pocet < 3 AND NOT EXISTS (SELECT 1 FROM pouzivatelia WHERE email = LOWER(TRIM(p_novy_email))) THEN
    UPDATE overovacie_tokeny SET platne_do = NOW()
     WHERE id_pouzivatelia = p_id_konajuci AND ucel = 'zmena_emailu' AND pouzity_o IS NULL AND platne_do > NOW();
    INSERT INTO overovacie_tokeny (id_pouzivatelia, ucel, email, token_hash, platne_do)
    VALUES (p_id_konajuci, 'zmena_emailu', LOWER(TRIM(p_novy_email)), p_token_hash, NOW() + INTERVAL 24 HOUR);
    INSERT INTO audit_zmien (id_pouzivatelia_konajuci, akcia, objekt, id_objektu, zmeny, uspesne)
    VALUES (p_id_konajuci, 'pouzivatelia.email_zmen_ziadost', 'pouzivatelia', p_id_konajuci, 'email', 1);
    SET p_vytvorene = 1;
  END IF;
END;

-- 7) Zmena hesla (len sám za seba; staré heslo overuje PHP pred volaním). Zneplatní otvorené reset tokeny.
CREATE PROCEDURE sp_pouzivatelia_heslo_zmen (
  IN p_id_konajuci INT UNSIGNED,
  IN p_heslo_hash  VARCHAR(255)
)
BEGIN
  IF p_heslo_hash IS NULL OR NOT (p_heslo_hash REGEXP '^\\$(argon2id\\$|2y\\$)') OR CHAR_LENGTH(p_heslo_hash) < 50 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNY_HASH';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pouzivatelia WHERE id = p_id_konajuci AND aktivny = 1 AND email_overeny_o IS NOT NULL) THEN
    INSERT INTO audit_zmien (id_pouzivatelia_konajuci, akcia, objekt, uspesne)
    VALUES (NULL, 'pouzivatelia.heslo_zmen', 'pouzivatelia', 0);
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRISTUP_ZAMIETNUTY';
  END IF;
  UPDATE pouzivatelia SET heslo_hash = p_heslo_hash, heslo_zmenene_o = NOW() WHERE id = p_id_konajuci;
  UPDATE overovacie_tokeny SET platne_do = NOW()
   WHERE id_pouzivatelia = p_id_konajuci AND ucel = 'reset_hesla' AND pouzity_o IS NULL AND platne_do > NOW();
  INSERT INTO audit_zmien (id_pouzivatelia_konajuci, akcia, objekt, id_objektu, zmeny, uspesne)
  VALUES (p_id_konajuci, 'pouzivatelia.heslo_zmen', 'pouzivatelia', p_id_konajuci, 'heslo_hash', 1);
END;

-- 8) Reset hesla tokenom. V transakcii. 2FA ostáva zapnuté (reset ho neruší).
CREATE PROCEDURE sp_pouzivatelia_heslo_reset (
  IN p_token_hash CHAR(64),
  IN p_heslo_hash VARCHAR(255)
)
BEGIN
  DECLARE v_token INT UNSIGNED DEFAULT NULL;
  DECLARE v_id    INT UNSIGNED DEFAULT NULL;

  IF @@in_transaction = 0 OR p_token_hash IS NULL OR NOT (p_token_hash REGEXP '^[0-9a-f]{64}$') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  IF p_heslo_hash IS NULL OR NOT (p_heslo_hash REGEXP '^\\$(argon2id\\$|2y\\$)') OR CHAR_LENGTH(p_heslo_hash) < 50 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNY_HASH';
  END IF;

  SELECT t.id, t.id_pouzivatelia INTO v_token, v_id
    FROM overovacie_tokeny t
    JOIN pouzivatelia p ON p.id = t.id_pouzivatelia AND p.aktivny = 1 AND p.email_overeny_o IS NOT NULL
   WHERE t.token_hash = p_token_hash AND t.ucel = 'reset_hesla' AND t.pouzity_o IS NULL AND t.platne_do > NOW()
   LIMIT 1 FOR UPDATE;
  IF v_token IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'TOKEN_NEPLATNY';
  END IF;

  UPDATE overovacie_tokeny SET pouzity_o = NOW() WHERE id = v_token;
  UPDATE overovacie_tokeny SET platne_do = NOW()
   WHERE id_pouzivatelia = v_id AND ucel = 'reset_hesla' AND pouzity_o IS NULL AND platne_do > NOW();
  UPDATE pouzivatelia SET heslo_hash = p_heslo_hash, heslo_zmenene_o = NOW(), neuspesne_prihlasenia = 0, zamknuty_do = NULL WHERE id = v_id;
  INSERT INTO audit_zmien (id_pouzivatelia_konajuci, akcia, objekt, id_objektu, zmeny, uspesne)
  VALUES (v_id, 'pouzivatelia.heslo_reset', 'pouzivatelia', v_id, 'heslo_hash', 1);
END;

-- 9) Atomické uloženie kroku TOTP: kód s rovnakým alebo starším krokom sa odmietne (p_ok = 0)
CREATE PROCEDURE sp_pouzivatelia_totp_krok (
  IN  p_id   INT UNSIGNED,
  IN  p_krok BIGINT UNSIGNED,
  OUT p_ok   TINYINT
)
BEGIN
  SET p_ok = 0;
  IF p_krok IS NULL OR p_krok < 1 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  UPDATE pouzivatelia SET dvojfaktor_posledny_krok = p_krok
   WHERE id = p_id AND aktivny = 1 AND dvojfaktor_zapnuty = 1
     AND (dvojfaktor_posledny_krok IS NULL OR dvojfaktor_posledny_krok < p_krok);
  IF ROW_COUNT() = 1 THEN
    SET p_ok = 1;
  ELSE
    INSERT INTO audit_zmien (id_pouzivatelia_konajuci, akcia, objekt, id_objektu, zmeny, uspesne)
    VALUES (NULL, 'dvojfaktor.opakovany_kod', 'pouzivatelia', p_id, NULL, 0);
  END IF;
END;

-- 10) Platnosť relácie: 1 = platná, 0 = zrušiť. Účet musí byť aktívny a relácia nesmie byť staršia ako posledná zmena hesla.
--     Volá sa pri každej požiadavke prihláseného používateľa (deaktivácia a zmena hesla platia hneď).
CREATE PROCEDURE sp_pouzivatelia_relacia_platna (
  IN p_id         INT UNSIGNED,
  IN p_zaciatok   INT UNSIGNED
)
BEGIN
  IF p_id IS NULL OR p_zaciatok IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  SELECT EXISTS (SELECT 1 FROM pouzivatelia
                  WHERE id = p_id AND aktivny = 1
                    AND (heslo_zmenene_o IS NULL OR UNIX_TIMESTAMP(heslo_zmenene_o) <= p_zaciatok)) AS platna;
END;