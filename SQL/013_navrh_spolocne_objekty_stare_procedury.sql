-- HRAME_STOLOVE_HRY – krok 013 (NÁVRH, NESPÚŠŤAŤ): staršie procedúry na spoločné objekty + príprava na AI konektor
-- Aktualizované: 22. 12. 2026 (AFCSEF-PC)
-- ZÁVISÍ OD: 012b (fn_je_hash, sp_audit_zapis). Najprv záloha procedúr a tabuliek, potom spustenie, potom všetky testy
-- (test_011, test_012, test_prihlasenie_db) – musia prejsť rovnako ako pred zmenou.
--
-- A) Štandard „žiadny opakovaný kód" (Martin, 22. 12. 2026). Správanie sa NEMENÍ, mení sa len spôsob zápisu:
--    * každý `INSERT INTO audit_zmien (...) VALUES (...)` je nahradený `CALL sp_audit_zapis(konajuci, akcia, objekt, id_objektu, zmeny, uspesne)`
--      (23 miest v 15 procedúrach; chýbajúce stĺpce sa dopĺňajú ako NULL),
--    * kontrola tvaru hashu `p IS NULL OR NOT (p REGEXP '^[0-9a-f]{64}$')` je nahradená `fn_je_hash(p) = 0` (11 miest).
--    Prepísaných je 17 procedúr: sp_instalacia_prvy_admin, sp_overovacie_tokeny_over/poziadaj, sp_pouzivatelia_anonymizuj/deaktivuj/
--    email_zmen_ziadost/export/heslo_reset/heslo_zmen/pridaj/prihlasenie_ok/prihlasenie_zlyhalo/totp_krok/zmen, sp_pozvanky_prijmi,
--    sp_prihlasovacie_pokusy_pocet_ip/vycisti. Generované z aktuálnej definície v databáze (nič sa nepíše ručne).
--
-- B) Príprava na AI konektor (nerealizuje sa, len miesto v návrhu): typ používateľa a práva komponentu `hry`.
--    Služobný účet sa neskôr nesmie vedieť prihlásiť; zákaz prihlásenia sa doplní spolu s modulom (zatiaľ žiadny služobný účet nie je).
--    Práva `hry.navrhnut` a `hry.schvalit` sa zatiaľ žiadnej role nepriraďujú.

ALTER TABLE pouzivatelia
  ADD COLUMN typ ENUM('clovek','sluzobny') NOT NULL DEFAULT 'clovek';

INSERT INTO komponenty (kod, nazov, popis) VALUES ('hry', 'Hry', 'Návrhy a správa hier (pripravené pre budúci AI konektor)');
INSERT INTO prava (id_komponenty, kod, nazov, popis)
SELECT k.id, v.kod, v.nazov, v.popis
  FROM komponenty k
  JOIN (SELECT 'hry.navrhnut' AS kod, 'Navrhnúť hru' AS nazov, 'Vytvoriť návrh hry v stave na schválenie' AS popis
        UNION ALL SELECT 'hry.schvalit', 'Schváliť hru', 'Schváliť alebo zamietnuť návrh hry') v
 WHERE k.kod = 'hry';

-- ===== Prepísané procedúry =====
DROP PROCEDURE IF EXISTS `sp_instalacia_prvy_admin`;
CREATE PROCEDURE `sp_instalacia_prvy_admin`(
  IN  p_prihlasovacie_meno VARCHAR(50),
  IN  p_email              VARCHAR(190),
  IN  p_heslo_hash         VARCHAR(255),
  OUT p_id                 INT UNSIGNED
)
BEGIN
  IF EXISTS (SELECT 1 FROM pouzivatelia) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRISTUP_ZAMIETNUTY';
  END IF;
  IF p_prihlasovacie_meno IS NULL OR NOT (TRIM(p_prihlasovacie_meno) REGEXP '^[A-Za-z0-9._-]{3,50}$') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNE_MENO';
  END IF;
  IF p_email IS NULL OR p_email NOT LIKE '_%@_%._%' OR CHAR_LENGTH(p_email) > 190 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNY_EMAIL';
  END IF;
  IF p_heslo_hash IS NULL OR NOT (p_heslo_hash REGEXP '^\\$(argon2id\\$|2y\\$)') OR CHAR_LENGTH(p_heslo_hash) < 50 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNY_HASH';
  END IF;
  INSERT INTO pouzivatelia (prihlasovacie_meno, email, email_overeny_o, heslo_hash)
  VALUES (TRIM(p_prihlasovacie_meno), LOWER(TRIM(p_email)), NOW(), p_heslo_hash);
  SET p_id = LAST_INSERT_ID();
  INSERT INTO pouzivatelia_role (id_pouzivatelia, id_role) SELECT p_id, id FROM role WHERE kod = 'admin';
  CALL sp_audit_zapis(p_id, 'instalacia.prvy_admin', 'pouzivatelia', p_id, 'novy zaznam', 1);
END;

DROP PROCEDURE IF EXISTS `sp_overovacie_tokeny_over`;
CREATE PROCEDURE `sp_overovacie_tokeny_over`(
  IN  p_token_hash CHAR(64),
  OUT p_ucel       VARCHAR(20),
  OUT p_id         INT UNSIGNED
)
BEGIN
  DECLARE v_token INT UNSIGNED DEFAULT NULL;
  DECLARE v_email VARCHAR(190) DEFAULT NULL;

  DECLARE EXIT HANDLER FOR 1062
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'POUZIVATEL_EXISTUJE';

  IF @@in_transaction = 0 OR fn_je_hash(p_token_hash) = 0 THEN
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
  CALL sp_audit_zapis(p_id, CONCAT('tokeny.over.', p_ucel), 'pouzivatelia', p_id, 'email', 1);
END;

DROP PROCEDURE IF EXISTS `sp_overovacie_tokeny_poziadaj`;
CREATE PROCEDURE `sp_overovacie_tokeny_poziadaj`(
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
     OR fn_je_hash(p_token_hash) = 0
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
      CALL sp_audit_zapis(NULL, CONCAT('tokeny.poziadaj.', p_ucel), 'overovacie_tokeny', v_id, NULL, 1);
      SET p_id = v_id;
    END IF;
  END IF;
END;

DROP PROCEDURE IF EXISTS `sp_pouzivatelia_anonymizuj`;
CREATE PROCEDURE `sp_pouzivatelia_anonymizuj`(
  IN p_id_konajuci INT UNSIGNED,
  IN p_id          INT UNSIGNED,
  IN p_potvrdenie  VARCHAR(20)
)
BEGIN
  DECLARE v_email VARCHAR(190);

  IF fn_ma_pravo(p_id_konajuci, 'pouzivatelia.gdpr') = 0 THEN
    CALL sp_audit_zapis(NULL, 'pouzivatelia.anonymizuj', 'pouzivatelia', p_id, NULL, 0);
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRISTUP_ZAMIETNUTY';
  END IF;
  IF p_potvrdenie IS NULL OR p_potvrdenie <> 'ANONYMIZUJ' OR p_id = p_id_konajuci THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  SELECT email INTO v_email FROM pouzivatelia WHERE id = p_id AND email NOT LIKE 'anonym\_%@anonym.invalid';
  IF v_email IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'POUZIVATEL_NEEXISTUJE';
  END IF;

  -- pozvánky pre tohto človeka (podľa jeho emailu aj účtu): osobné údaje preč, zrušiť
  UPDATE pozvanky
     SET email = CONCAT('anonym_', id, '@anonym.invalid'), meno_pozvaneho = NULL,
         token_hash = SHA2(CONCAT('anonym', id, UUID()), 256), stav = 'zrusena'
   WHERE email = v_email OR id_pouzivatelia_pozvany = p_id;
  UPDATE pozvanky_historia ph JOIN pozvanky pz ON pz.id = ph.id_pozvanky
     SET ph.poznamka = NULL
   WHERE pz.email LIKE 'anonym\_%@anonym.invalid';

  UPDATE pouzivatelia
     SET prihlasovacie_meno = CONCAT('anonym_', id),
         email = CONCAT('anonym_', id, '@anonym.invalid'),
         email_overeny_o = NULL,
         heslo_hash = CONCAT('!anonymizovane-', SHA2(UUID(), 256)),
         zobrazene_meno = NULL,
         aktivny = 0,
         dvojfaktor_zapnuty = 0,
         dvojfaktor_tajomstvo = NULL,
         neuspesne_prihlasenia = 0,
         zamknuty_do = NULL
   WHERE id = p_id;

  CALL sp_audit_zapis(p_id_konajuci, 'pouzivatelia.anonymizuj', 'pouzivatelia', p_id, 'osobne udaje nahradene', 1);
END;

DROP PROCEDURE IF EXISTS `sp_pouzivatelia_deaktivuj`;
CREATE PROCEDURE `sp_pouzivatelia_deaktivuj`(
  IN p_id_konajuci INT UNSIGNED,
  IN p_id          INT UNSIGNED
)
BEGIN
  IF fn_ma_pravo(p_id_konajuci, 'pouzivatelia.deaktivovat') = 0 THEN
    CALL sp_audit_zapis(NULL, 'pouzivatelia.deaktivuj', 'pouzivatelia', p_id, NULL, 0);
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRISTUP_ZAMIETNUTY';
  END IF;
  IF p_id = p_id_konajuci THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pouzivatelia WHERE id = p_id) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'POUZIVATEL_NEEXISTUJE';
  END IF;
  UPDATE pouzivatelia SET aktivny = 0 WHERE id = p_id;
  CALL sp_audit_zapis(p_id_konajuci, 'pouzivatelia.deaktivuj', 'pouzivatelia', p_id, 'aktivny', 1);
END;

DROP PROCEDURE IF EXISTS `sp_pouzivatelia_email_zmen_ziadost`;
CREATE PROCEDURE `sp_pouzivatelia_email_zmen_ziadost`(
  IN  p_id_konajuci INT UNSIGNED,
  IN  p_novy_email  VARCHAR(190),
  IN  p_token_hash  CHAR(64),
  OUT p_vytvorene   TINYINT
)
BEGIN
  DECLARE v_pocet INT DEFAULT 0;

  SET p_vytvorene = 0;
  IF p_novy_email IS NULL OR p_novy_email NOT LIKE '_%@_%._%' OR CHAR_LENGTH(p_novy_email) > 190
     OR fn_je_hash(p_token_hash) = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pouzivatelia WHERE id = p_id_konajuci AND aktivny = 1 AND email_overeny_o IS NOT NULL) THEN
    CALL sp_audit_zapis(NULL, 'pouzivatelia.email_zmen_ziadost', 'pouzivatelia', NULL, NULL, 0);
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRISTUP_ZAMIETNUTY';
  END IF;

  SELECT COUNT(*) INTO v_pocet FROM overovacie_tokeny
   WHERE id_pouzivatelia = p_id_konajuci AND ucel = 'zmena_emailu' AND vytvorene > NOW() - INTERVAL 1 HOUR;
  IF v_pocet < 3 AND NOT EXISTS (SELECT 1 FROM pouzivatelia WHERE email = LOWER(TRIM(p_novy_email))) THEN
    UPDATE overovacie_tokeny SET platne_do = NOW()
     WHERE id_pouzivatelia = p_id_konajuci AND ucel = 'zmena_emailu' AND pouzity_o IS NULL AND platne_do > NOW();
    INSERT INTO overovacie_tokeny (id_pouzivatelia, ucel, email, token_hash, platne_do)
    VALUES (p_id_konajuci, 'zmena_emailu', LOWER(TRIM(p_novy_email)), p_token_hash, NOW() + INTERVAL 24 HOUR);
    CALL sp_audit_zapis(p_id_konajuci, 'pouzivatelia.email_zmen_ziadost', 'pouzivatelia', p_id_konajuci, 'email', 1);
    SET p_vytvorene = 1;
  END IF;
END;

DROP PROCEDURE IF EXISTS `sp_pouzivatelia_export`;
CREATE PROCEDURE `sp_pouzivatelia_export`(
  IN p_id_konajuci INT UNSIGNED,
  IN p_id          INT UNSIGNED
)
BEGIN
  IF fn_ma_pravo(p_id_konajuci, 'pouzivatelia.gdpr') = 0 THEN
    CALL sp_audit_zapis(NULL, 'pouzivatelia.export', 'pouzivatelia', p_id, NULL, 0);
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRISTUP_ZAMIETNUTY';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pouzivatelia WHERE id = p_id) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'POUZIVATEL_NEEXISTUJE';
  END IF;

  -- 1. účet
  SELECT id, prihlasovacie_meno, email, email_overeny_o, zobrazene_meno, aktivny, dvojfaktor_zapnuty,
         posledne_prihlasenie, vytvorene, upravene
    FROM pouzivatelia WHERE id = p_id;
  -- 2. roly
  SELECT r.kod AS rola, ur.platne_od, ur.platne_do
    FROM pouzivatelia_role ur JOIN role r ON r.id = ur.id_role WHERE ur.id_pouzivatelia = p_id;
  -- 3. individuálne výnimky práv
  SELECT p.kod AS pravo, up.povolene, up.platne_od, up.platne_do
    FROM pouzivatelia_prava up JOIN prava p ON p.id = up.id_prava WHERE up.id_pouzivatelia = p_id;
  -- 4. pozvánky (poslané týmto používateľom a určené preňho)
  SELECT id, email, meno_pozvaneho, stav, platne_do, vytvorene,
         IF(id_pouzivatelia_pozval = p_id, 'pozval', 'bol pozvany') AS vztah
    FROM pozvanky WHERE id_pouzivatelia_pozval = p_id OR id_pouzivatelia_pozvany = p_id
   ORDER BY id LIMIT 1000;
  -- 5. záznamy auditu o tomto používateľovi a jeho činnosti (bez hodnôt)
  SELECT akcia, objekt, id_objektu, zmeny, uspesne, cas
    FROM audit_zmien WHERE (objekt = 'pouzivatelia' AND id_objektu = p_id) OR id_pouzivatelia_konajuci = p_id
   ORDER BY id DESC LIMIT 1000;

  CALL sp_audit_zapis(p_id_konajuci, 'pouzivatelia.export', 'pouzivatelia', p_id, 'export udajov', 1);
END;

DROP PROCEDURE IF EXISTS `sp_pouzivatelia_heslo_reset`;
CREATE PROCEDURE `sp_pouzivatelia_heslo_reset`(
  IN p_token_hash CHAR(64),
  IN p_heslo_hash VARCHAR(255)
)
BEGIN
  DECLARE v_token INT UNSIGNED DEFAULT NULL;
  DECLARE v_id    INT UNSIGNED DEFAULT NULL;

  IF @@in_transaction = 0 OR fn_je_hash(p_token_hash) = 0 THEN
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
  CALL sp_audit_zapis(v_id, 'pouzivatelia.heslo_reset', 'pouzivatelia', v_id, 'heslo_hash', 1);
END;

DROP PROCEDURE IF EXISTS `sp_pouzivatelia_heslo_zmen`;
CREATE PROCEDURE `sp_pouzivatelia_heslo_zmen`(
  IN p_id_konajuci INT UNSIGNED,
  IN p_heslo_hash  VARCHAR(255)
)
BEGIN
  IF p_heslo_hash IS NULL OR NOT (p_heslo_hash REGEXP '^\\$(argon2id\\$|2y\\$)') OR CHAR_LENGTH(p_heslo_hash) < 50 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNY_HASH';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pouzivatelia WHERE id = p_id_konajuci AND aktivny = 1 AND email_overeny_o IS NOT NULL) THEN
    CALL sp_audit_zapis(NULL, 'pouzivatelia.heslo_zmen', 'pouzivatelia', NULL, NULL, 0);
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRISTUP_ZAMIETNUTY';
  END IF;
  UPDATE pouzivatelia SET heslo_hash = p_heslo_hash, heslo_zmenene_o = NOW() WHERE id = p_id_konajuci;
  UPDATE overovacie_tokeny SET platne_do = NOW()
   WHERE id_pouzivatelia = p_id_konajuci AND ucel = 'reset_hesla' AND pouzity_o IS NULL AND platne_do > NOW();
  CALL sp_audit_zapis(p_id_konajuci, 'pouzivatelia.heslo_zmen', 'pouzivatelia', p_id_konajuci, 'heslo_hash', 1);
END;

DROP PROCEDURE IF EXISTS `sp_pouzivatelia_pridaj`;
CREATE PROCEDURE `sp_pouzivatelia_pridaj`(
  IN  p_id_konajuci        INT UNSIGNED,
  IN  p_prihlasovacie_meno VARCHAR(50),
  IN  p_email              VARCHAR(190),
  IN  p_heslo_hash         VARCHAR(255),
  IN  p_zobrazene_meno     VARCHAR(80),
  OUT p_id                 INT UNSIGNED
)
BEGIN
  DECLARE EXIT HANDLER FOR 1062
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'POUZIVATEL_EXISTUJE';

  IF fn_ma_pravo(p_id_konajuci, 'pouzivatelia.spravovat') = 0 THEN
    CALL sp_audit_zapis(NULL, 'pouzivatelia.pridaj', 'pouzivatelia', NULL, NULL, 0);
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRISTUP_ZAMIETNUTY';
  END IF;
  IF p_prihlasovacie_meno IS NULL OR NOT (TRIM(p_prihlasovacie_meno) REGEXP '^[A-Za-z0-9._-]{3,50}$') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNE_MENO';
  END IF;
  IF p_email IS NULL OR p_email NOT LIKE '_%@_%._%' OR CHAR_LENGTH(p_email) > 190 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNY_EMAIL';
  END IF;
  -- len hash vo formáte Argon2id alebo bcrypt, nikdy čistý text
  IF p_heslo_hash IS NULL OR NOT (p_heslo_hash REGEXP '^\\$(argon2id\\$|2y\\$)') OR CHAR_LENGTH(p_heslo_hash) < 50 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNY_HASH';
  END IF;

  INSERT INTO pouzivatelia (prihlasovacie_meno, email, heslo_hash, zobrazene_meno)
  VALUES (TRIM(p_prihlasovacie_meno), LOWER(TRIM(p_email)), p_heslo_hash, NULLIF(TRIM(p_zobrazene_meno), ''));
  SET p_id = LAST_INSERT_ID();

  CALL sp_audit_zapis(p_id_konajuci, 'pouzivatelia.pridaj', 'pouzivatelia', p_id, 'novy zaznam', 1);
END;

DROP PROCEDURE IF EXISTS `sp_pouzivatelia_prihlasenie_ok`;
CREATE PROCEDURE `sp_pouzivatelia_prihlasenie_ok`(
  IN p_id        INT UNSIGNED,
  IN p_ip_hash   CHAR(64),
  IN p_meno_hash CHAR(64)
)
BEGIN
  IF fn_je_hash(p_ip_hash) = 0
     OR (p_meno_hash IS NOT NULL AND fn_je_hash(p_meno_hash) = 0) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pouzivatelia
                  WHERE id = p_id AND aktivny = 1 AND (zamknuty_do IS NULL OR zamknuty_do <= NOW())) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRISTUP_ZAMIETNUTY';
  END IF;
  UPDATE pouzivatelia
     SET neuspesne_prihlasenia = 0, zamknuty_do = NULL, posledne_prihlasenie = NOW()
   WHERE id = p_id;
  INSERT INTO prihlasovacie_pokusy (ip_hash, meno_hash, uspesny) VALUES (p_ip_hash, p_meno_hash, 1);
END;

DROP PROCEDURE IF EXISTS `sp_pouzivatelia_prihlasenie_zlyhalo`;
CREATE PROCEDURE `sp_pouzivatelia_prihlasenie_zlyhalo`(
  IN p_id        INT UNSIGNED,
  IN p_ip_hash   CHAR(64),
  IN p_meno_hash CHAR(64)
)
BEGIN
  DECLARE v_pred SMALLINT UNSIGNED DEFAULT 0;
  DECLARE v_po   SMALLINT UNSIGNED DEFAULT 0;

  IF fn_je_hash(p_ip_hash) = 0
     OR (p_meno_hash IS NOT NULL AND fn_je_hash(p_meno_hash) = 0) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;

  INSERT INTO prihlasovacie_pokusy (ip_hash, meno_hash, uspesny) VALUES (p_ip_hash, p_meno_hash, 0);

  IF p_id IS NOT NULL THEN
    UPDATE pouzivatelia
       SET neuspesne_prihlasenia = neuspesne_prihlasenia + 1,
           zamknuty_do = IF(neuspesne_prihlasenia % 5 = 0,
                            NOW() + INTERVAL LEAST(1440, 15 * POW(2, neuspesne_prihlasenia DIV 5 - 1)) MINUTE,
                            zamknuty_do)
     WHERE id = p_id;
    SELECT neuspesne_prihlasenia INTO v_po FROM pouzivatelia WHERE id = p_id;
    IF v_po > 0 AND v_po % 5 = 0 THEN
      CALL sp_audit_zapis(NULL, 'pouzivatelia.zamknutie', 'pouzivatelia', p_id, CONCAT('pokusov: ', v_po), 1);
    END IF;
    SELECT neuspesne_prihlasenia, zamknuty_do FROM pouzivatelia WHERE id = p_id;
  END IF;
END;

DROP PROCEDURE IF EXISTS `sp_pouzivatelia_totp_krok`;
CREATE PROCEDURE `sp_pouzivatelia_totp_krok`(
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
    CALL sp_audit_zapis(NULL, 'dvojfaktor.opakovany_kod', 'pouzivatelia', p_id, NULL, 0);
  END IF;
END;

DROP PROCEDURE IF EXISTS `sp_pouzivatelia_zmen`;
CREATE PROCEDURE `sp_pouzivatelia_zmen`(
  IN p_id_konajuci        INT UNSIGNED,
  IN p_id                 INT UNSIGNED,
  IN p_prihlasovacie_meno VARCHAR(50),
  IN p_email              VARCHAR(190),
  IN p_zobrazene_meno     VARCHAR(80),
  IN p_aktivny            TINYINT
)
BEGIN
  DECLARE v_zmeny VARCHAR(500) DEFAULT '';

  DECLARE EXIT HANDLER FOR 1062
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'POUZIVATEL_EXISTUJE';

  IF fn_ma_pravo(p_id_konajuci, 'pouzivatelia.spravovat') = 0 THEN
    CALL sp_audit_zapis(NULL, 'pouzivatelia.zmen', 'pouzivatelia', p_id, NULL, 0);
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRISTUP_ZAMIETNUTY';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pouzivatelia WHERE id = p_id) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'POUZIVATEL_NEEXISTUJE';
  END IF;
  IF p_prihlasovacie_meno IS NOT NULL
     AND NOT (TRIM(p_prihlasovacie_meno) REGEXP '^[A-Za-z0-9._-]{3,50}$') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNE_MENO';
  END IF;
  IF p_email IS NOT NULL AND (p_email NOT LIKE '_%@_%._%' OR CHAR_LENGTH(p_email) > 190) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNY_EMAIL';
  END IF;
  IF p_aktivny IS NOT NULL AND p_aktivny NOT IN (0, 1) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  -- zákaz zablokovať sám seba
  IF p_aktivny = 0 AND p_id = p_id_konajuci THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;

  IF p_prihlasovacie_meno IS NOT NULL THEN SET v_zmeny = CONCAT(v_zmeny, 'prihlasovacie_meno,'); END IF;
  IF p_email              IS NOT NULL THEN SET v_zmeny = CONCAT(v_zmeny, 'email,'); END IF;
  IF p_zobrazene_meno     IS NOT NULL THEN SET v_zmeny = CONCAT(v_zmeny, 'zobrazene_meno,'); END IF;
  IF p_aktivny            IS NOT NULL THEN SET v_zmeny = CONCAT(v_zmeny, 'aktivny,'); END IF;

  UPDATE pouzivatelia
     SET prihlasovacie_meno = COALESCE(TRIM(p_prihlasovacie_meno), prihlasovacie_meno),
         email_overeny_o    = IF(p_email IS NOT NULL AND LOWER(TRIM(p_email)) <> email, NULL, email_overeny_o),
         email              = COALESCE(LOWER(TRIM(p_email)), email),
         zobrazene_meno     = IF(p_zobrazene_meno IS NULL, zobrazene_meno, NULLIF(TRIM(p_zobrazene_meno), '')),
         aktivny            = COALESCE(p_aktivny, aktivny)
   WHERE id = p_id;

  CALL sp_audit_zapis(p_id_konajuci, 'pouzivatelia.zmen', 'pouzivatelia', p_id, TRIM(TRAILING ',' FROM v_zmeny), 1);
END;

DROP PROCEDURE IF EXISTS `sp_pozvanky_prijmi`;
CREATE PROCEDURE `sp_pozvanky_prijmi`(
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
  IF fn_je_hash(p_token_hash) = 0
     OR fn_je_hash(p_overovaci_hash) = 0 THEN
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

  CALL sp_audit_zapis(p_id, 'pozvanky.prijmi', 'pozvanky', v_pozvanka, 'registracia z pozvanky, email caka na overenie', 1);
END;

DROP PROCEDURE IF EXISTS `sp_prihlasovacie_pokusy_pocet_ip`;
CREATE PROCEDURE `sp_prihlasovacie_pokusy_pocet_ip`(
  IN p_ip_hash CHAR(64),
  IN p_minut   SMALLINT UNSIGNED
)
BEGIN
  IF fn_je_hash(p_ip_hash) = 0
     OR p_minut IS NULL OR p_minut < 1 OR p_minut > 1440 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  SELECT COUNT(*) AS pokusov FROM prihlasovacie_pokusy
   WHERE ip_hash = p_ip_hash AND uspesny = 0
     AND cas >= NOW() - INTERVAL p_minut MINUTE;
END;

DROP PROCEDURE IF EXISTS `sp_prihlasovacie_pokusy_vycisti`;
CREATE PROCEDURE `sp_prihlasovacie_pokusy_vycisti`(
  IN p_id_konajuci INT UNSIGNED
)
BEGIN
  DECLARE v_pocet INT UNSIGNED DEFAULT 0;
  IF fn_ma_pravo(p_id_konajuci, 'pouzivatelia.spravovat') = 0 THEN
    CALL sp_audit_zapis(NULL, 'prihlasovacie_pokusy.vycisti', 'prihlasovacie_pokusy', NULL, NULL, 0);
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRISTUP_ZAMIETNUTY';
  END IF;
  DELETE FROM prihlasovacie_pokusy WHERE cas < NOW() - INTERVAL 30 DAY;
  SET v_pocet = ROW_COUNT();
  CALL sp_audit_zapis(p_id_konajuci, 'prihlasovacie_pokusy.vycisti', 'prihlasovacie_pokusy', NULL, CONCAT('zmazanych: ', v_pocet), 1);
  SELECT v_pocet AS zmazanych;
END;
