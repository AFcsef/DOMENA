-- HRAME_STOLOVE_HRY – krok 026 (NÁVRH, NESPÚŠŤAŤ bez schválenia): dve slabé miesta v rolách
-- Aktualizované: 22. 12. 2026 (AFCSEF-PC)
--
-- A. Kto nie je správca (hoci má "Spravovať používateľov"):
--    nemení rolu Administrátor ani rolu s právom, ktoré sám nemá; do roly pridá len svoje práva;
--    neprideľuje ani neodoberá také roly; nemení, nedeaktivuje ani neanonymizuje účet správcu.
-- B. Deaktivácia roly zruší priradenia, ktoré na ňu čakali na 2FA; pôvodná rola ostane.
--
-- Tabuľky, dáta ani texty sa nemenia: 3 nové funkcie a 7 upravených procedúr.

CREATE OR REPLACE FUNCTION fn_je_spravca(p_id INT UNSIGNED) RETURNS TINYINT
    READS SQL DATA
BEGIN
  -- skutočný správca: rola admin a zapnuté 2FA (čakajúci správca sa neráta)
  RETURN fn_je_admin(p_id) = 1 AND EXISTS (SELECT 1 FROM pouzivatelia WHERE id = p_id AND dvojfaktor_zapnuty = 1);
END;

CREATE OR REPLACE FUNCTION fn_smie_spravovat_rolu(p_id_konajuci INT UNSIGNED, p_id_role INT UNSIGNED) RETURNS TINYINT
    READS SQL DATA
BEGIN
  -- správca smie všetko; ostatní len roly okrem admin, ktorých každé právo sami majú
  IF fn_je_spravca(p_id_konajuci) = 1 THEN
    RETURN 1;
  END IF;
  RETURN NOT EXISTS (SELECT 1 FROM role WHERE id = p_id_role AND kod = 'admin')
     AND NOT EXISTS (SELECT 1 FROM role_prava rp JOIN prava p ON p.id = rp.id_prava
                      WHERE rp.id_role = p_id_role AND fn_ma_pravo(p_id_konajuci, p.kod) = 0);
END;

CREATE OR REPLACE FUNCTION fn_chraneny_ucet(p_id_konajuci INT UNSIGNED, p_id INT UNSIGNED) RETURNS TINYINT
    READS SQL DATA
BEGIN
  -- účet s rolou admin smie meniť len správca
  RETURN fn_je_spravca(p_id_konajuci) = 0
     AND EXISTS (SELECT 1 FROM pouzivatelia_role ur JOIN role r ON r.id = ur.id_role AND r.kod = 'admin' WHERE ur.id_pouzivatelia = p_id);
END;

CREATE OR REPLACE PROCEDURE sp_role_over_upravu(
  IN p_id_konajuci INT UNSIGNED,
  IN p_vyzaduj     VARCHAR(10),
  IN p_akcia       VARCHAR(60),
  IN p_id_role     INT UNSIGNED,
  IN p_totp_krok   BIGINT UNSIGNED,
  IN p_overit_2fa  TINYINT
)
BEGIN
  IF p_id_konajuci IS NULL OR fn_ma_pravo(p_id_konajuci, CONCAT('pouzivatelia.', p_vyzaduj)) = 0 THEN
    CALL sp_audit_zapis(p_id_konajuci, p_akcia, 'role', p_id_role, NULL, 0);
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRISTUP_ZAMIETNUTY';
  END IF;
  IF p_vyzaduj = 'spravovat' AND p_id_role IS NOT NULL AND fn_smie_spravovat_rolu(p_id_konajuci, p_id_role) = 0 THEN
    CALL sp_audit_zapis(p_id_konajuci, p_akcia, 'role', p_id_role, NULL, 0);
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRISTUP_ZAMIETNUTY';
  END IF;
  IF p_overit_2fa = 1 THEN
    IF NOT EXISTS (SELECT 1 FROM pouzivatelia WHERE id = p_id_konajuci AND dvojfaktor_zapnuty = 1) THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'DVOJFAKTOR_POTREBNY';
    END IF;
    CALL sp_totp_krok_over(p_id_konajuci, p_totp_krok, p_akcia, 'role', p_id_role);
  END IF;
END;

CREATE OR REPLACE PROCEDURE sp_pouzivatelia_role_vymen(
  IN p_id_konajuci INT UNSIGNED,
  IN p_id          INT UNSIGNED,
  IN p_id_stara    INT UNSIGNED,
  IN p_id_nova     INT UNSIGNED,
  IN p_totp_krok   BIGINT UNSIGNED
)
BEGIN
  DECLARE v_kod_stara VARCHAR(40);
  DECLARE v_kod_nova  VARCHAR(40);
  DECLARE v_aktivna_nova TINYINT;
  DECLARE v_inych_adminov INT DEFAULT 0;
  DECLARE v_zamok INT;
  DECLARE v_povodna INT UNSIGNED DEFAULT NULL;
  DECLARE v_caka TINYINT DEFAULT 0;

  CALL sp_role_over_upravu(p_id_konajuci, 'spravovat', 'pouzivatelia.role_vymen', p_id_nova, NULL, 0);
  IF p_id IS NULL OR p_id_stara IS NULL OR p_id_nova IS NULL OR p_id_stara = p_id_nova THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  IF p_id = p_id_konajuci THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'VLASTNA_ZMENA';
  END IF;
  -- pevné poradie zámkov: používateľ, potom roly podľa id (obe naraz, zoradené)
  SELECT id INTO v_zamok FROM pouzivatelia WHERE id = p_id FOR UPDATE;
  IF v_zamok IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'POUZIVATEL_NEEXISTUJE';
  END IF;
  SELECT COUNT(*) INTO v_zamok FROM (SELECT id FROM role WHERE id IN (p_id_stara, p_id_nova) ORDER BY id FOR UPDATE) z;
  SELECT kod INTO v_kod_stara FROM role WHERE id = p_id_stara;
  SELECT kod, aktivna INTO v_kod_nova, v_aktivna_nova FROM role WHERE id = p_id_nova;
  IF v_kod_stara IS NULL OR v_kod_nova IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'ROLA_NEEXISTUJE';
  END IF;
  -- ak menená rola ešte len čaká na 2FA, ide v skutočnosti o výmenu pôvodnej roly
  SELECT COALESCE(id_role_nahradza, id_role) INTO v_povodna
    FROM pouzivatelia_role WHERE id_pouzivatelia = p_id AND id_role = p_id_stara;
  IF v_povodna IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRIRADENIE_NEEXISTUJE';
  END IF;
  IF fn_smie_spravovat_rolu(p_id_konajuci, p_id_stara) = 0 OR fn_smie_spravovat_rolu(p_id_konajuci, v_povodna) = 0 THEN
    CALL sp_audit_zapis(p_id_konajuci, 'pouzivatelia.role_vymen', 'pouzivatelia', p_id, NULL, 0);
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRISTUP_ZAMIETNUTY';
  END IF;
  IF p_id_nova <> v_povodna AND EXISTS (SELECT 1 FROM pouzivatelia_role WHERE id_pouzivatelia = p_id AND id_role = p_id_nova) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'UZ_PRIRADENA';
  END IF;
  IF v_aktivna_nova = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'ROLA_NEAKTIVNA';
  END IF;
  IF p_id_nova <> v_povodna AND EXISTS (SELECT 1 FROM role WHERE id = v_povodna AND kod = 'admin') THEN
    SELECT COUNT(DISTINCT u.id) INTO v_inych_adminov
      FROM pouzivatelia u
      JOIN pouzivatelia_role ur ON ur.id_pouzivatelia = u.id
      JOIN role r ON r.id = ur.id_role AND r.kod = 'admin' AND r.aktivna = 1
     WHERE u.aktivny = 1 AND u.id <> p_id
       -- nerátajú sa čakajúci správcovia ani tí, ktorých rola sa má nahradiť
       AND ur.id_role_nahradza IS NULL
       AND NOT EXISTS (SELECT 1 FROM pouzivatelia_role n WHERE n.id_pouzivatelia = u.id AND n.id_role_nahradza = r.id)
       AND (ur.platne_od IS NULL OR ur.platne_od <= NOW())
       AND (ur.platne_do IS NULL OR ur.platne_do >  NOW());
    IF v_inych_adminov = 0 THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'POSLEDNY_SPRAVCA';
    END IF;
  END IF;
  -- čerstvý kód 2FA sa spotrebuje až po všetkých kontrolách
  CALL sp_role_over_upravu(p_id_konajuci, 'spravovat', 'pouzivatelia.role_vymen', p_id_nova, p_totp_krok, 1);
  DELETE FROM pouzivatelia_role WHERE id_pouzivatelia = p_id AND id_role_nahradza = v_povodna;
  IF p_id_nova <> v_povodna THEN
    SELECT r.overenie = 'aplikacia' AND u.dvojfaktor_zapnuty = 0 INTO v_caka
      FROM role r JOIN pouzivatelia u ON u.id = p_id WHERE r.id = p_id_nova;
    IF v_caka = 0 THEN
      DELETE FROM pouzivatelia_role WHERE id_pouzivatelia = p_id AND id_role = v_povodna;
    END IF;
    INSERT INTO pouzivatelia_role (id_pouzivatelia, id_role, id_role_nahradza)
    VALUES (p_id, p_id_nova, IF(v_caka = 1, v_povodna, NULL));
  END IF;
  CALL sp_audit_zapis(p_id_konajuci, 'pouzivatelia.role_vymen', 'pouzivatelia', p_id, CONCAT(v_kod_stara, ' -> ', v_kod_nova, IF(v_caka = 1, ' (caka na 2FA)', '')), 1);
END;

CREATE OR REPLACE PROCEDURE sp_role_prava_uloz(
  IN p_id_konajuci INT UNSIGNED,
  IN p_id_role INT UNSIGNED,
  IN p_prava   VARCHAR(1000),
  IN p_verzia  INT UNSIGNED,
  IN p_totp_krok BIGINT UNSIGNED
)
BEGIN
  DECLARE v_kod VARCHAR(40);
  DECLARE v_system TINYINT;
  DECLARE v_i INT DEFAULT 1;
  DECLARE v_n INT;
  DECLARE v_id_prava INT UNSIGNED;
  DECLARE v_spravovat INT UNSIGNED;
  DECLARE v_pridane INT DEFAULT 0;
  DECLARE v_odobrane INT DEFAULT 0;
  CALL sp_role_over_upravu(p_id_konajuci, 'spravovat', 'role.prava_uloz', p_id_role, NULL, 0);
  CALL sp_role_nacitaj_zamkni(p_id_role, p_verzia, v_kod, v_system);
  IF v_kod = 'admin' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'ROLA_CHRANENA';
  END IF;
  IF p_prava IS NULL OR (p_prava <> '' AND p_prava NOT REGEXP '^[0-9]+(,[0-9]+)*$') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  -- každé uvedené právo musí existovať a byť aktívne (po zložkách, bez dynamického SQL)
  IF p_prava <> '' THEN
    SET v_n = 1 + CHAR_LENGTH(p_prava) - CHAR_LENGTH(REPLACE(p_prava, ',', ''));
    IF v_n > 200 THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
    END IF;
    WHILE v_i <= v_n DO
      SET v_id_prava = CAST(SUBSTRING_INDEX(SUBSTRING_INDEX(p_prava, ',', v_i), ',', -1) AS UNSIGNED);
      IF NOT EXISTS (SELECT 1 FROM prava WHERE id = v_id_prava AND aktivne = 1) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
      END IF;
      SET v_i = v_i + 1;
    END WHILE;
  END IF;
  IF fn_je_spravca(p_id_konajuci) = 0
     AND EXISTS (SELECT 1 FROM prava p WHERE FIND_IN_SET(p.id, p_prava) > 0 AND fn_ma_pravo(p_id_konajuci, p.kod) = 0) THEN
    CALL sp_audit_zapis(p_id_konajuci, 'role.prava_uloz', 'role', p_id_role, NULL, 0);
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRISTUP_ZAMIETNUTY';
  END IF;
  -- žiadne sebazamknutie: nie-admin, ktorý má túto rolu, ju nesmie zbaviť práva na správu rolí
  SELECT id INTO v_spravovat FROM prava WHERE kod = 'pouzivatelia.spravovat';
  IF fn_je_admin(p_id_konajuci) = 0
     AND EXISTS (SELECT 1 FROM pouzivatelia_role WHERE id_pouzivatelia = p_id_konajuci AND id_role = p_id_role)
     AND FIND_IN_SET(v_spravovat, p_prava) = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'SEBA_ZAMKNUTIE';
  END IF;
  SELECT COUNT(*) INTO v_odobrane FROM role_prava WHERE id_role = p_id_role AND FIND_IN_SET(id_prava, p_prava) = 0;
  SELECT COUNT(*) INTO v_pridane FROM prava p
   WHERE p.aktivne = 1 AND FIND_IN_SET(p.id, p_prava) > 0
     AND NOT EXISTS (SELECT 1 FROM role_prava rp WHERE rp.id_role = p_id_role AND rp.id_prava = p.id);
  IF v_odobrane + v_pridane > 0 THEN
    CALL sp_role_over_upravu(p_id_konajuci, 'spravovat', 'role.prava_uloz', p_id_role, p_totp_krok, 1);
    DELETE FROM role_prava WHERE id_role = p_id_role AND FIND_IN_SET(id_prava, p_prava) = 0;
    INSERT INTO role_prava (id_role, id_prava)
    SELECT p_id_role, p.id FROM prava p
     WHERE p.aktivne = 1 AND FIND_IN_SET(p.id, p_prava) > 0
       AND NOT EXISTS (SELECT 1 FROM role_prava rp WHERE rp.id_role = p_id_role AND rp.id_prava = p.id);
    UPDATE role SET verzia = verzia + 1 WHERE id = p_id_role;
    CALL sp_audit_zapis(p_id_konajuci, 'role.prava_uloz', 'role', p_id_role, CONCAT(v_kod, ': pridane ', v_pridane, ', odobrane ', v_odobrane), 1);
  END IF;
END;

CREATE OR REPLACE PROCEDURE sp_role_nastav_aktivna(
  IN p_id_konajuci INT UNSIGNED,
  IN p_id_role INT UNSIGNED,
  IN p_aktivna TINYINT,
  IN p_verzia  INT UNSIGNED,
  IN p_totp_krok BIGINT UNSIGNED
)
BEGIN
  DECLARE v_kod VARCHAR(40);
  DECLARE v_system TINYINT;
  IF p_aktivna IS NULL OR p_aktivna NOT IN (0, 1) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  CALL sp_role_over_upravu(p_id_konajuci, 'spravovat', 'role.aktivna', p_id_role, NULL, 0);
  CALL sp_role_nacitaj_zamkni(p_id_role, p_verzia, v_kod, v_system);
  IF p_aktivna = 0 THEN
    IF v_kod = 'admin' THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'ROLA_CHRANENA';
    END IF;
    CALL sp_role_over_upravu(p_id_konajuci, 'spravovat', 'role.deaktivuj', p_id_role, p_totp_krok, 1);
  END IF;
  UPDATE role SET aktivna = p_aktivna, verzia = verzia + 1 WHERE id = p_id_role;
  IF p_aktivna = 0 THEN
    -- čakajúce priradenie sa zruší, používateľovi ostane pôvodná rola
    DELETE FROM pouzivatelia_role WHERE id_role = p_id_role AND id_role_nahradza IS NOT NULL;
    IF ROW_COUNT() > 0 THEN
      CALL sp_audit_zapis(p_id_konajuci, 'role.cakajuce_zrusene', 'role', p_id_role, v_kod, 1);
    END IF;
  END IF;
  CALL sp_audit_zapis(p_id_konajuci, IF(p_aktivna = 1, 'role.aktivuj', 'role.deaktivuj'), 'role', p_id_role, v_kod, 1);
END;

CREATE OR REPLACE PROCEDURE sp_pouzivatelia_zmen(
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
  IF fn_chraneny_ucet(p_id_konajuci, p_id) = 1 THEN
    CALL sp_audit_zapis(p_id_konajuci, 'pouzivatelia.zmen', 'pouzivatelia', p_id, NULL, 0);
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

CREATE OR REPLACE PROCEDURE sp_pouzivatelia_deaktivuj(
  IN p_id_konajuci INT UNSIGNED,
  IN p_id          INT UNSIGNED
)
BEGIN
  IF fn_ma_pravo(p_id_konajuci, 'pouzivatelia.deaktivovat') = 0 THEN
    CALL sp_audit_zapis(NULL, 'pouzivatelia.deaktivuj', 'pouzivatelia', p_id, NULL, 0);
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRISTUP_ZAMIETNUTY';
  END IF;
  IF fn_chraneny_ucet(p_id_konajuci, p_id) = 1 THEN
    CALL sp_audit_zapis(p_id_konajuci, 'pouzivatelia.deaktivuj', 'pouzivatelia', p_id, NULL, 0);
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

CREATE OR REPLACE PROCEDURE sp_pouzivatelia_anonymizuj(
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
  IF fn_chraneny_ucet(p_id_konajuci, p_id) = 1 THEN
    CALL sp_audit_zapis(p_id_konajuci, 'pouzivatelia.anonymizuj', 'pouzivatelia', p_id, NULL, 0);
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
