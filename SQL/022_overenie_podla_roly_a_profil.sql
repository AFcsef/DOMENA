-- HRAME_STOLOVE_HRY – krok 022 (NÁVRH, NESPÚŠŤAŤ bez schválenia): overenie podľa roly a môj profil
-- Aktualizované: 22. 12. 2026 (AFCSEF-PC)
--
-- A. OVERENIE PODĽA ROLY
-- 1. role.overenie: ziadne / email / aplikacia; rola admin má vždy aplikacia (stráži CHECK). Hodnota email je zatiaľ len pripravená.
-- 2. fn_vyzadovane_overenie: najprísnejší spôsob zo všetkých platných rolí používateľa
-- 3. fn_ma_pravo: rola, ktorá vyžaduje aplikáciu, nedáva žiadne práva, kým používateľ nemá zapnuté 2FA (obmedzený stav).
--    Vyhodnocuje sa pri každej kontrole práva, takže zvýšenie, zníženie aj zmena nastavenia roly platia hneď.
-- 4. sp_role_overenie_nastav: spôsob pri role mení správca s čerstvým kódom 2FA
--    Pri zmene roly na vyššiu (sp_pouzivatelia_role_vymen) ostáva pôvodná rola platná a nová čaká
--    (pouzivatelia_role.id_role_nahradza). Po zapnutí 2FA (sp_dvojfaktor_zapni) sa výmena sama dokončí
--    (sp_role_dokonci_vymeny). Čakajúcu zmenu zruší výmena naspäť na pôvodnú rolu.
-- 5. sp_role_zoznam, sp_pouzivatelia_role_zoznam, sp_pouzivatelia_vyber_podla_id: doplnené údaje pre stránky
--
-- B. MÔJ PROFIL
-- 6. sp_profil_zmen: vlastné zobrazené meno (prihlasovacie meno mení len správca)
-- 7. sp_dvojfaktor_vypni: kódom z aplikácie ALEBO záložným kódom; zamietne sa, kým to niektorá platná rola vyžaduje
-- 8. sp_pouzivatelia_email_zmen_ziadost: pri zapnutom 2FA vyžaduje aj čerstvý kód (nový parameter p_krok)
-- 9. sp_overovacie_tokeny_over: po zmene e-mailu prestanú platiť odkazy na obnovu hesla poslané na starú adresu
-- 10. 23 textov
--
-- Pri prihlásení web vyzve na zapnutie 2FA každého, komu ho rola vyžaduje a nemá ho. Bežný používateľ môže výzvu odložiť,
-- správca nie: kým 2FA nezapne, dostane sa len na jeho nastavenie a odhlásenie.

ALTER TABLE role
  ADD COLUMN overenie ENUM('ziadne','email','aplikacia') NOT NULL DEFAULT 'ziadne' AFTER aktivna;

UPDATE role SET overenie = 'aplikacia' WHERE kod = 'admin';

ALTER TABLE role
  ADD CONSTRAINT ck_role_admin_overenie CHECK (kod <> 'admin' OR overenie = 'aplikacia');

ALTER TABLE pouzivatelia_role
  ADD COLUMN id_role_nahradza INT UNSIGNED NULL DEFAULT NULL AFTER id_role,
  ADD CONSTRAINT fk_pouzivatelia_role_nahradza FOREIGN KEY (id_role_nahradza) REFERENCES role (id);

DROP PROCEDURE IF EXISTS sp_role_dokonci_vymeny;
CREATE PROCEDURE sp_role_dokonci_vymeny(
  IN p_id_pouzivatelia INT UNSIGNED,
  IN p_id_role         INT UNSIGNED
)
BEGIN
  -- interná: volajúci už overil, že podmienka 2FA je splnená; stačí jeden z parametrov
  DECLARE v_pocet INT DEFAULT 0;
  IF @@in_transaction = 0 OR (p_id_pouzivatelia IS NULL AND p_id_role IS NULL) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  DELETE povodna
    FROM pouzivatelia_role povodna
    JOIN pouzivatelia_role nova ON nova.id_pouzivatelia = povodna.id_pouzivatelia AND nova.id_role_nahradza = povodna.id_role
   WHERE (p_id_pouzivatelia IS NULL OR nova.id_pouzivatelia = p_id_pouzivatelia)
     AND (p_id_role IS NULL OR nova.id_role = p_id_role);
  UPDATE pouzivatelia_role SET id_role_nahradza = NULL
   WHERE id_role_nahradza IS NOT NULL
     AND (p_id_pouzivatelia IS NULL OR id_pouzivatelia = p_id_pouzivatelia)
     AND (p_id_role IS NULL OR id_role = p_id_role);
  SET v_pocet = ROW_COUNT();
  IF v_pocet > 0 THEN
    CALL sp_audit_zapis(p_id_pouzivatelia, 'pouzivatelia.role_dokonci', IF(p_id_pouzivatelia IS NULL, 'role', 'pouzivatelia'),
                        COALESCE(p_id_pouzivatelia, p_id_role), CONCAT('dokoncenych: ', v_pocet), 1);
  END IF;
END;

DROP FUNCTION IF EXISTS fn_vyzadovane_overenie;
CREATE FUNCTION fn_vyzadovane_overenie(p_id INT UNSIGNED) RETURNS VARCHAR(10) CHARSET utf8mb4
    READS SQL DATA
BEGIN
  -- poradie hodnôt v ENUM je od najmiernejšej po najprísnejšiu
  RETURN (
    SELECT ELT(COALESCE(MAX(r.overenie + 0), 1), 'ziadne', 'email', 'aplikacia')
      FROM pouzivatelia_role ur
      JOIN role r ON r.id = ur.id_role AND r.aktivna = 1
     WHERE ur.id_pouzivatelia = p_id
       AND (ur.platne_od IS NULL OR ur.platne_od <= NOW())
       AND (ur.platne_do IS NULL OR ur.platne_do >  NOW())
  );
END;
DROP FUNCTION IF EXISTS fn_ma_pravo;
CREATE FUNCTION fn_ma_pravo(p_id INT UNSIGNED, p_kod VARCHAR(80)) RETURNS tinyint(4)
    READS SQL DATA
BEGIN
  RETURN EXISTS (
    SELECT 1
      FROM prava p
      JOIN komponenty k ON k.id = p.id_komponenty AND k.aktivny = 1
     WHERE p.kod = p_kod AND p.aktivne = 1
       AND EXISTS (SELECT 1 FROM pouzivatelia u WHERE u.id = p_id AND u.aktivny = 1)
       AND (
         (fn_je_admin(p_id) = 1 AND EXISTS (SELECT 1 FROM pouzivatelia u WHERE u.id = p_id AND u.dvojfaktor_zapnuty = 1))
         OR (
           (
             p.id IN (
               SELECT rp.id_prava
                 FROM pouzivatelia_role ur
                 JOIN pouzivatelia u ON u.id = ur.id_pouzivatelia
                 JOIN role r        ON r.id = ur.id_role AND r.aktivna = 1
                                   AND (r.overenie <> 'aplikacia' OR u.dvojfaktor_zapnuty = 1)
                 JOIN role_prava rp ON rp.id_role = r.id
                WHERE ur.id_pouzivatelia = p_id
                  AND (ur.platne_od IS NULL OR ur.platne_od <= NOW())
                  AND (ur.platne_do IS NULL OR ur.platne_do >  NOW())
             )
             OR p.id IN (
               SELECT up.id_prava FROM pouzivatelia_prava up
                WHERE up.id_pouzivatelia = p_id AND up.povolene = 1
                  AND (up.platne_od IS NULL OR up.platne_od <= NOW())
                  AND (up.platne_do IS NULL OR up.platne_do >  NOW())
             )
           )
           AND p.id NOT IN (
             SELECT up.id_prava FROM pouzivatelia_prava up
              WHERE up.id_pouzivatelia = p_id AND up.povolene = 0
                AND (up.platne_od IS NULL OR up.platne_od <= NOW())
                AND (up.platne_do IS NULL OR up.platne_do >  NOW())
           )
         )
       )
  );
END;

DROP PROCEDURE IF EXISTS sp_role_overenie_nastav;
CREATE PROCEDURE sp_role_overenie_nastav(
  IN p_id_konajuci INT UNSIGNED,
  IN p_id_role     INT UNSIGNED,
  IN p_overenie    VARCHAR(10),
  IN p_verzia      INT UNSIGNED,
  IN p_totp_krok   BIGINT UNSIGNED
)
BEGIN
  DECLARE v_kod VARCHAR(40);
  DECLARE v_system TINYINT;
  CALL sp_role_over_upravu(p_id_konajuci, 'spravovat', 'role.overenie', p_id_role, NULL, 0);
  -- kód e-mailom sa povolí až s jeho dokončením
  IF p_overenie IS NULL OR p_overenie NOT IN ('ziadne', 'aplikacia') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  CALL sp_role_nacitaj_zamkni(p_id_role, p_verzia, v_kod, v_system);
  IF v_kod = 'admin' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'ROLA_CHRANENA';
  END IF;
  CALL sp_role_over_upravu(p_id_konajuci, 'spravovat', 'role.overenie', p_id_role, p_totp_krok, 1);
  UPDATE role SET overenie = p_overenie, verzia = verzia + 1 WHERE id = p_id_role;
  IF p_overenie <> 'aplikacia' THEN
    CALL sp_role_dokonci_vymeny(NULL, p_id_role);
  END IF;
  CALL sp_audit_zapis(p_id_konajuci, 'role.overenie', 'role', p_id_role, CONCAT(v_kod, ': ', p_overenie), 1);
END;
DROP PROCEDURE IF EXISTS sp_pouzivatelia_role_vymen;
CREATE PROCEDURE sp_pouzivatelia_role_vymen(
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

DROP PROCEDURE IF EXISTS sp_dvojfaktor_zapni;
CREATE PROCEDURE sp_dvojfaktor_zapni(
  IN p_id         INT UNSIGNED,
  IN p_tajomstvo  VARCHAR(255),
  IN p_krok       BIGINT UNSIGNED,
  IN p_kody_hash  LONGTEXT
)
BEGIN
  DECLARE v_spravnych INT DEFAULT 0;

  IF @@in_transaction = 0 OR p_id IS NULL OR p_tajomstvo IS NULL OR p_krok IS NULL OR p_kody_hash IS NULL
     OR NOT (p_tajomstvo REGEXP '^[A-Za-z0-9+/=]{40,255}$') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  IF NOT JSON_VALID(p_kody_hash) OR JSON_TYPE(p_kody_hash) <> 'ARRAY' OR JSON_LENGTH(p_kody_hash) <> 10 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  SELECT COUNT(*) INTO v_spravnych
    FROM JSON_TABLE(p_kody_hash, '$[*]' COLUMNS (h VARCHAR(100) PATH '$')) AS t
   WHERE fn_je_hash(t.h) = 1;
  IF v_spravnych <> 10 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;

  IF NOT EXISTS (SELECT 1 FROM pouzivatelia WHERE id = p_id AND aktivny = 1 AND email_overeny_o IS NOT NULL) THEN
    CALL sp_audit_zapis(NULL, 'dvojfaktor.zapni', 'pouzivatelia', p_id, NULL, 0);
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRISTUP_ZAMIETNUTY';
  END IF;
  IF EXISTS (SELECT 1 FROM pouzivatelia WHERE id = p_id AND dvojfaktor_zapnuty = 1) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'DVOJFAKTOR_UZ_ZAPNUTY';
  END IF;
  CALL sp_totp_krok_over(p_id, p_krok, 'dvojfaktor.zapni', 'pouzivatelia', p_id);

  DELETE FROM dovercive_zariadenia WHERE id_pouzivatelia = p_id;
  DELETE FROM zalozne_kody WHERE id_pouzivatelia = p_id;
  INSERT INTO zalozne_kody (id_pouzivatelia, kod_hash)
  SELECT p_id, t.h FROM JSON_TABLE(p_kody_hash, '$[*]' COLUMNS (h CHAR(64) PATH '$')) AS t;
  UPDATE pouzivatelia SET dvojfaktor_tajomstvo = p_tajomstvo, dvojfaktor_zapnuty = 1 WHERE id = p_id;
  -- roly, ktoré čakali na 2FA, odteraz nahradia pôvodné
  CALL sp_role_dokonci_vymeny(p_id, NULL);
  CALL sp_audit_zapis(p_id, 'dvojfaktor.zapni', 'pouzivatelia', p_id, 'dvojfaktor_tajomstvo, zalozne_kody', 1);
END;

DROP PROCEDURE IF EXISTS sp_role_zoznam;
CREATE PROCEDURE sp_role_zoznam(IN p_id_konajuci INT UNSIGNED)
BEGIN
  CALL sp_role_over_upravu(p_id_konajuci, 'zobrazit', 'role.zoznam', NULL, NULL, 0);
  SELECT r.id, r.kod, r.nazov, r.popis, r.systemova, r.aktivna, r.verzia, r.overenie,
         (SELECT COUNT(*) FROM pouzivatelia_role ur WHERE ur.id_role = r.id) AS pocet_pouzivatelov,
         (SELECT COUNT(*) FROM role_prava rp WHERE rp.id_role = r.id) AS pocet_prav
    FROM role r
   ORDER BY r.systemova DESC, r.nazov
   LIMIT 100;
END;

DROP PROCEDURE IF EXISTS sp_pouzivatelia_role_zoznam;
CREATE PROCEDURE sp_pouzivatelia_role_zoznam(
  IN p_id_konajuci INT UNSIGNED,
  IN p_id          INT UNSIGNED
)
BEGIN
  IF p_id_konajuci IS NULL OR p_id IS NULL
     OR (p_id_konajuci <> p_id AND fn_ma_pravo(p_id_konajuci, 'pouzivatelia.zobrazit') = 0)
     OR NOT EXISTS (SELECT 1 FROM pouzivatelia WHERE id = p_id_konajuci AND aktivny = 1) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRISTUP_ZAMIETNUTY';
  END IF;
  SELECT r.id, r.kod, r.nazov, r.aktivna, ur.platne_od, ur.platne_do, r.overenie,
         (r.overenie = 'aplikacia' AND u.dvojfaktor_zapnuty = 0) AS obmedzena, ur.id_role_nahradza
    FROM pouzivatelia_role ur
    JOIN pouzivatelia u ON u.id = ur.id_pouzivatelia
    JOIN role r ON r.id = ur.id_role
   WHERE ur.id_pouzivatelia = p_id
   ORDER BY r.nazov
   LIMIT 100;
END;

DROP PROCEDURE IF EXISTS sp_pouzivatelia_vyber_podla_id;
CREATE PROCEDURE sp_pouzivatelia_vyber_podla_id(
  IN p_id_konajuci INT UNSIGNED,
  IN p_id          INT UNSIGNED
)
BEGIN
  IF p_id_konajuci IS NULL OR p_id IS NULL
     OR (p_id_konajuci <> p_id AND fn_ma_pravo(p_id_konajuci, 'pouzivatelia.zobrazit') = 0)
     OR NOT EXISTS (SELECT 1 FROM pouzivatelia WHERE id = p_id_konajuci AND aktivny = 1) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRISTUP_ZAMIETNUTY';
  END IF;
  SELECT id, prihlasovacie_meno, email, email_overeny_o, zobrazene_meno, aktivny,
         dvojfaktor_zapnuty, zamknuty_do, posledne_prihlasenie, vytvorene, upravene, dvojfaktor_ziadany,
         fn_vyzadovane_overenie(id) AS vyzadovane_overenie, fn_je_admin(id) AS je_admin
    FROM pouzivatelia WHERE id = p_id;
END;

DROP PROCEDURE IF EXISTS sp_profil_zmen;
CREATE PROCEDURE sp_profil_zmen(
  IN p_id_konajuci    INT UNSIGNED,
  IN p_zobrazene_meno VARCHAR(255)
)
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pouzivatelia WHERE id = p_id_konajuci AND aktivny = 1 AND email_overeny_o IS NOT NULL) THEN
    CALL sp_audit_zapis(NULL, 'profil.zmen', 'pouzivatelia', NULL, NULL, 0);
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRISTUP_ZAMIETNUTY';
  END IF;
  IF CHAR_LENGTH(TRIM(p_zobrazene_meno)) > 80 OR p_zobrazene_meno REGEXP '[[:cntrl:]]' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  UPDATE pouzivatelia SET zobrazene_meno = NULLIF(TRIM(p_zobrazene_meno), '') WHERE id = p_id_konajuci;
  CALL sp_audit_zapis(p_id_konajuci, 'profil.zmen', 'pouzivatelia', p_id_konajuci, 'zobrazene_meno', 1);
END;

DROP PROCEDURE IF EXISTS sp_dvojfaktor_vypni;
CREATE PROCEDURE sp_dvojfaktor_vypni(
  IN p_id       INT UNSIGNED,
  IN p_krok     BIGINT UNSIGNED,
  IN p_kod_hash CHAR(64)
)
BEGIN
  DECLARE v_ok TINYINT DEFAULT 0;

  -- práve jeden z dvoch kódov
  IF @@in_transaction = 0 OR (p_krok IS NULL) = (p_kod_hash IS NULL) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pouzivatelia WHERE id = p_id AND aktivny = 1 AND dvojfaktor_zapnuty = 1) THEN
    CALL sp_audit_zapis(NULL, 'dvojfaktor.vypni', 'pouzivatelia', p_id, NULL, 0);
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRISTUP_ZAMIETNUTY';
  END IF;

  IF fn_vyzadovane_overenie(p_id) = 'aplikacia' THEN
    CALL sp_audit_zapis(p_id, 'dvojfaktor.vypni', 'pouzivatelia', p_id, NULL, 0);
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'DVOJFAKTOR_POVINNY';
  END IF;

  IF p_krok IS NOT NULL THEN
    CALL sp_totp_krok_over(p_id, p_krok, 'dvojfaktor.vypni', 'pouzivatelia', p_id);
  ELSE
    CALL sp_dvojfaktor_zalozny_kod_pouzi(p_id, p_kod_hash, v_ok);
    IF v_ok <> 1 THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'OVERENIE_2FA';
    END IF;
  END IF;

  -- posledný použitý krok ostáva, aby sa kód nedal použiť znova
  UPDATE pouzivatelia SET dvojfaktor_zapnuty = 0, dvojfaktor_ziadany = 0, dvojfaktor_tajomstvo = NULL WHERE id = p_id;
  DELETE FROM zalozne_kody WHERE id_pouzivatelia = p_id;
  DELETE FROM dovercive_zariadenia WHERE id_pouzivatelia = p_id;
  CALL sp_audit_zapis(p_id, 'dvojfaktor.vypni', 'pouzivatelia', p_id, 'dvojfaktor_tajomstvo, zalozne_kody', 1);
END;

DROP PROCEDURE IF EXISTS sp_pouzivatelia_email_zmen_ziadost;
CREATE PROCEDURE sp_pouzivatelia_email_zmen_ziadost(
  IN  p_id_konajuci INT UNSIGNED,
  IN  p_novy_email  VARCHAR(190),
  IN  p_token_hash  CHAR(64),
  IN  p_krok        BIGINT UNSIGNED,
  OUT p_vytvorene   TINYINT
)
BEGIN
  DECLARE v_pocet INT DEFAULT 0;
  DECLARE v_2fa TINYINT DEFAULT NULL;

  SET p_vytvorene = 0;
  IF @@in_transaction = 0 OR p_novy_email IS NULL OR p_novy_email NOT LIKE '_%@_%._%' OR CHAR_LENGTH(p_novy_email) > 190
     OR fn_je_hash(p_token_hash) = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  SELECT dvojfaktor_zapnuty INTO v_2fa FROM pouzivatelia
   WHERE id = p_id_konajuci AND aktivny = 1 AND email_overeny_o IS NOT NULL;
  IF v_2fa IS NULL THEN
    CALL sp_audit_zapis(NULL, 'pouzivatelia.email_zmen_ziadost', 'pouzivatelia', NULL, NULL, 0);
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRISTUP_ZAMIETNUTY';
  END IF;
  IF v_2fa = 1 THEN
    CALL sp_totp_krok_over(p_id_konajuci, p_krok, 'pouzivatelia.email_zmen_ziadost', 'pouzivatelia', p_id_konajuci);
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

DROP PROCEDURE IF EXISTS sp_overovacie_tokeny_over;
CREATE PROCEDURE sp_overovacie_tokeny_over(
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
    -- nové: odkazy na obnovu hesla poslané na starú adresu už neplatia
    UPDATE overovacie_tokeny SET platne_do = NOW()
     WHERE id_pouzivatelia = p_id AND ucel = 'reset_hesla' AND pouzity_o IS NULL AND platne_do > NOW();
  END IF;
  CALL sp_audit_zapis(p_id, CONCAT('tokeny.over.', p_ucel), 'pouzivatelia', p_id, 'email', 1);
END;

INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, parametre, povinne_parametre, max_dlzka, popis)
  SELECT k.id, v.kluc, v.typ, v.text, v.text, v.parametre, v.parametre, v.max_dlzka, v.popis
    FROM komponenty k
    JOIN (
      SELECT 'profil.nadpis' AS kluc, 'text' AS typ, 'Môj profil' AS text, NULL AS parametre, 100 AS max_dlzka, 'Položka menu a nadpis' AS popis
      UNION ALL SELECT 'profil.meno_napoveda', 'text', 'Zobrazené meno uvidia ostatní. Prihlasovacie meno môže zmeniť len správca.', NULL, 300, 'Pod poľom zobrazeného mena'
      UNION ALL SELECT 'profil.chyba_meno', 'chyba', 'Zobrazené meno môže mať najviac 80 znakov.', NULL, 300, 'Neplatné zobrazené meno'
      UNION ALL SELECT 'profil.email_zmenit', 'text', 'Zmeniť e-mail', NULL, 100, 'Nadpis a tlačidlo'
      UNION ALL SELECT 'profil.email_novy', 'text', 'Nový e-mail', NULL, 100, 'Pole formulára'
      UNION ALL SELECT 'profil.email_hotovo', 'hlaska', 'Ak sa nová adresa dá použiť, poslali sme na ňu overovací odkaz. Dovtedy platí pôvodný e-mail.', NULL, 300, 'Odpoveď je rovnaká, aj keď adresu už má iný účet'
      UNION ALL SELECT 'nastavenie_2fa.vypnut', 'text', 'Vypnúť dvojfaktorové overenie', NULL, 100, 'Nadpis a tlačidlo'
      UNION ALL SELECT 'nastavenie_2fa.vypnut_upozornenie', 'text', 'Účet bude chránený len heslom. Záložné kódy a zapamätané zariadenia sa zrušia.', NULL, 300, 'Pred vypnutím'
      UNION ALL SELECT 'nastavenie_2fa.vypnute', 'hlaska', 'Dvojfaktorové overenie je vypnuté.', NULL, 300, 'Po vypnutí'
      UNION ALL SELECT 'nastavenie_2fa.chyba_povinne', 'chyba', 'Pre vašu rolu je dvojfaktorové overenie povinné, preto sa nedá vypnúť.', NULL, 300, 'Vypnutie, kým to vyžaduje niektorá platná rola'
      UNION ALL SELECT 'role.overenie', 'text', 'Druhé overenie', NULL, 100, 'Stĺpec a pole pri role'
      UNION ALL SELECT 'role.overenie_ziadne', 'text', 'Nevyžaduje sa', NULL, 100, 'Voľba pri role'
      UNION ALL SELECT 'role.overenie_aplikacia', 'text', 'Kód z overovacej aplikácie', NULL, 100, 'Voľba pri role'
      UNION ALL SELECT 'profil.rola_obmedzena', 'text', 'Oprávnenia roly {rola} začnú platiť, keď si zapnete dvojfaktorové overenie.', 'rola', 300, 'Na úvode, v profile a v oznámení o zmene roly'
      UNION ALL SELECT 'nastavenie_2fa.neskor', 'text', 'Teraz nie', NULL, 100, 'Odloženie výzvy po prihlásení; správca ho nemá'
      UNION ALL SELECT 'nastavenie_2fa.povinne_spravca', 'text', 'Správca musí mať zapnuté dvojfaktorové overenie. Pokračovať môžete až po jeho zapnutí.', NULL, 300, 'Výzva správcovi, nedá sa odložiť'
      UNION ALL SELECT 'detail.rola_obmedzena', 'text', 'Čaká na zapnutie dvojfaktorového overenia', NULL, 100, 'Správca pri role používateľa'
      UNION ALL SELECT 'detail.rola_caka', 'hlaska', 'Nová rola začne platiť, keď si používateľ zapne dvojfaktorové overenie. Dovtedy mu ostáva pôvodná.', NULL, 300, 'Po zmene na rolu, ktorá vyžaduje 2FA'
      UNION ALL SELECT 'email.zmena_emailu.telo', 'email_telo', 'Dobrý deň,\n\nnovú adresu k svojmu účtu potvrdíte na tomto odkaze (platí 24 hodín):\n{odkaz}\n\nAk ste o zmenu nežiadali, tento e-mail ignorujte.', 'odkaz', 2000, 'Ide na NOVÚ adresu; predmet je email.overenie_emailu.predmet'
      UNION ALL SELECT 'email.zmena_emailu_oznam.predmet', 'email_predmet', 'Žiadosť o zmenu e-mailu', NULL, 150, 'Ide na STARÚ adresu'
      UNION ALL SELECT 'email.zmena_emailu_oznam.telo', 'email_telo', 'Dobrý deň,\n\nk vášmu účtu bola zadaná žiadosť o zmenu e-mailu. Zmena platí až po potvrdení novej adresy.\n\nAk ste to neboli vy, hneď si zmeňte heslo a dajte vedieť správcovi.', NULL, 2000, 'Ide na STARÚ adresu; zámerne bez novej adresy a bez odkazu'
      UNION ALL SELECT 'email.dvojfaktor_vypnuty.predmet', 'email_predmet', 'Dvojfaktorové overenie bolo vypnuté', NULL, 150, 'Upozornenie po vypnutí'
      UNION ALL SELECT 'email.dvojfaktor_vypnuty.telo', 'email_telo', 'Dobrý deň,\n\nna vašom účte bolo práve vypnuté dvojfaktorové overenie.\n\nAk ste to neboli vy, hneď si zmeňte heslo, overenie znova zapnite a dajte vedieť správcovi.', NULL, 2000, 'Telo upozornenia; zámerne bez odkazu'
    ) v
   WHERE k.kod = 'pouzivatelia';
