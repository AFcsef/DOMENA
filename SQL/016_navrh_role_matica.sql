-- HRAME_STOLOVE_HRY – krok 016 (NÁVRH, NESPÚŠŤAŤ): roly a matica práv – tabuľky, administrátor má všetko, procedúry pre číselník rolí
-- Aktualizované: 22. 12. 2026 (AFCSEF-PC)
-- STAV: len návrh na schválenie Martinom. Pred spustením: záloha DB, test (SQL\testy\test_016_roly.php, ešte nenapísaný), zápis do MD\HRAME_STOLOVE_HRY_testy.md.
-- ZÁVISÍ OD: 006, 013, 014/015a. NEOBSAHUJE zmenu roly používateľa a e-mail o zmene (to je krok 017).
--
-- A) Tabuľky: prava + akcia (vidi/prida/upravi/zmaze/osobitne), poradie, vyzaduje_2fa, aktivne; komponenty + poradie, systemovy; role + verzia.
--    Existujúcich 12 práv sa zaradí do stĺpcov matice. Mená práv sa NEMENIA (premenovanie `spravovat` -> `upravit` je otvorená otázka, nerobí sa tu).
-- B) Administrátor má všetko: nová fn_je_admin; fn_ma_pravo vráti 1 pre každé aktívne právo aktívneho modulu, ak má používateľ aktívnu rolu `admin`
--    (zákaz na úrovni používateľa sa na administrátora nevzťahuje). Poistky ostávajú: čerstvé 2FA, audit, posledný správca, žiadne sebazamknutie.
--    sp_admin_dopln_prava doplní role `admin` všetky práva do role_prava (aby ich videli aj zoznamy/efektívne práva); volá sa aj pri pridaní nového práva.
-- C) Procedúry (default-deny cez fn_ma_pravo, audit bez hodnôt, jednotné chyby, max 100 riadkov, bez dynamického SQL, optimistické zamykanie `verzia`):
--    sp_role_over_upravu (spoločné: právo + voliteľne čerstvé 2FA), sp_role_nacitaj_zamkni (spoločné: načítanie roly FOR UPDATE + kontrola verzie),
--    sp_role_zoznam, sp_matica_nacitaj, sp_role_pridaj, sp_role_zmen, sp_role_nastav_aktivna, sp_role_zmaz, sp_role_prava_uloz.
--    Právo na správu rolí = `pouzivatelia.spravovat`, zobrazenie = `pouzivatelia.zobrazit`. Chyby: PRISTUP_ZAMIETNUTY, NEPLATNA_HODNOTA, ROLA_NEEXISTUJE,
--    ROLA_EXISTUJE, ROLA_CHRANENA (admin/systémová), ROLA_POUZITA, KONFLIKT_ZMENY, DVOJFAKTOR_POTREBNY, SEBA_ZAMKNUTIE.
--    Zmena práv roly, deaktivácia a zmazanie vyžadujú čerstvý kód 2FA. Pridanie prázdnej roly a zmena názvu/popisu nie.
-- D) Dôsledok pre existujúce testy: správca bude mať v role_prava 12 práv (doplnia sa hry.navrhnut, hry.schvalit) – testy sa upravia (10 -> 12).

-- ===== A) Tabuľky =====
ALTER TABLE prava
  ADD COLUMN akcia ENUM('vidi','prida','upravi','zmaze','osobitne') NOT NULL DEFAULT 'osobitne' AFTER nazov,
  ADD COLUMN poradie SMALLINT UNSIGNED NOT NULL DEFAULT 100 AFTER akcia,
  ADD COLUMN vyzaduje_2fa TINYINT(1) NOT NULL DEFAULT 0 AFTER poradie,
  ADD COLUMN aktivne TINYINT(1) NOT NULL DEFAULT 1 AFTER vyzaduje_2fa;

ALTER TABLE komponenty
  ADD COLUMN poradie SMALLINT UNSIGNED NOT NULL DEFAULT 100 AFTER popis,
  ADD COLUMN systemovy TINYINT(1) NOT NULL DEFAULT 0 AFTER poradie;

ALTER TABLE role
  ADD COLUMN verzia INT UNSIGNED NOT NULL DEFAULT 1 AFTER aktivna;

UPDATE prava SET akcia = 'vidi',    poradie = 10 WHERE kod IN ('pouzivatelia.zobrazit', 'nastavenia.zobrazit', 'texty.vidi');
UPDATE prava SET akcia = 'prida',   poradie = 20 WHERE kod IN ('pouzivatelia.pozyvat', 'hry.navrhnut');
UPDATE prava SET akcia = 'upravi',  poradie = 30 WHERE kod IN ('pouzivatelia.spravovat', 'nastavenia.spravovat', 'texty.upravit');
UPDATE prava SET akcia = 'osobitne', poradie = 50 WHERE kod IN ('pouzivatelia.deaktivovat', 'pouzivatelia.gdpr', 'hry.schvalit', 'texty.upravit_email');
UPDATE prava SET vyzaduje_2fa = 1 WHERE kod IN ('pouzivatelia.gdpr', 'texty.upravit_email');

UPDATE komponenty SET systemovy = 1 WHERE kod IN ('jadro', 'pouzivatelia', 'nastavenia', 'texty');
UPDATE komponenty SET poradie = CASE kod WHEN 'pouzivatelia' THEN 10 WHEN 'nastavenia' THEN 20 WHEN 'texty' THEN 30 WHEN 'hry' THEN 40 ELSE 100 END;

-- ===== B) Administrátor má všetko =====
DROP FUNCTION IF EXISTS fn_je_admin;
CREATE FUNCTION fn_je_admin (p_id INT UNSIGNED) RETURNS TINYINT
READS SQL DATA
BEGIN
  RETURN EXISTS (
    SELECT 1
      FROM pouzivatelia u
      JOIN pouzivatelia_role ur ON ur.id_pouzivatelia = u.id
      JOIN role r ON r.id = ur.id_role AND r.kod = 'admin' AND r.aktivna = 1
     WHERE u.id = p_id AND u.aktivny = 1
       AND (ur.platne_od IS NULL OR ur.platne_od <= NOW())
       AND (ur.platne_do IS NULL OR ur.platne_do >  NOW())
  );
END;

DROP FUNCTION IF EXISTS fn_ma_pravo;
CREATE FUNCTION fn_ma_pravo (p_id INT UNSIGNED, p_kod VARCHAR(80)) RETURNS TINYINT
READS SQL DATA
BEGIN
  RETURN EXISTS (
    SELECT 1
      FROM prava p
      JOIN komponenty k ON k.id = p.id_komponenty AND k.aktivny = 1
     WHERE p.kod = p_kod AND p.aktivne = 1
       AND EXISTS (SELECT 1 FROM pouzivatelia u WHERE u.id = p_id AND u.aktivny = 1)
       AND (
         fn_je_admin(p_id) = 1
         OR (
           (
             p.id IN (
               SELECT rp.id_prava
                 FROM pouzivatelia_role ur
                 JOIN role r        ON r.id = ur.id_role AND r.aktivna = 1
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

DROP PROCEDURE IF EXISTS sp_admin_dopln_prava;
CREATE PROCEDURE sp_admin_dopln_prava ()
BEGIN
  INSERT IGNORE INTO role_prava (id_role, id_prava)
  SELECT r.id, p.id FROM role r JOIN prava p ON p.aktivne = 1 WHERE r.kod = 'admin';
END;

CALL sp_admin_dopln_prava();

-- ===== C) Spoločné pomocné procedúry =====
-- Právo na správu rolí (+ voliteľne čerstvé 2FA). p_vyzaduj: 'zobrazit' alebo 'spravovat'.
DROP PROCEDURE IF EXISTS sp_role_over_upravu;
CREATE PROCEDURE sp_role_over_upravu (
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
  IF p_overit_2fa = 1 THEN
    IF NOT EXISTS (SELECT 1 FROM pouzivatelia WHERE id = p_id_konajuci AND dvojfaktor_zapnuty = 1) THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'DVOJFAKTOR_POTREBNY';
    END IF;
    CALL sp_totp_krok_over(p_id_konajuci, p_totp_krok, p_akcia, 'role', p_id_role);
  END IF;
END;

-- Načíta rolu s zámkom a skontroluje verziu.
DROP PROCEDURE IF EXISTS sp_role_nacitaj_zamkni;
CREATE PROCEDURE sp_role_nacitaj_zamkni (
  IN  p_id_role INT UNSIGNED,
  IN  p_verzia  INT UNSIGNED,
  OUT p_kod     VARCHAR(40),
  OUT p_systemova TINYINT
)
BEGIN
  DECLARE v_verzia INT UNSIGNED;
  SET p_kod = NULL;
  IF p_id_role IS NULL OR p_verzia IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  SELECT kod, systemova, verzia INTO p_kod, p_systemova, v_verzia FROM role WHERE id = p_id_role FOR UPDATE;
  IF p_kod IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'ROLA_NEEXISTUJE';
  END IF;
  IF v_verzia <> p_verzia THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'KONFLIKT_ZMENY';
  END IF;
END;

-- ===== C) Čítanie =====
DROP PROCEDURE IF EXISTS sp_role_zoznam;
CREATE PROCEDURE sp_role_zoznam (IN p_id_konajuci INT UNSIGNED)
BEGIN
  CALL sp_role_over_upravu(p_id_konajuci, 'zobrazit', 'role.zoznam', NULL, NULL, 0);
  SELECT r.id, r.kod, r.nazov, r.popis, r.systemova, r.aktivna, r.verzia,
         (SELECT COUNT(*) FROM pouzivatelia_role ur WHERE ur.id_role = r.id) AS pocet_pouzivatelov,
         (SELECT COUNT(*) FROM role_prava rp WHERE rp.id_role = r.id) AS pocet_prav
    FROM role r
   ORDER BY r.systemova DESC, r.nazov
   LIMIT 100;
END;

-- Matica: riadok = právo (zoskupené podľa modulu), stĺpec = akcia. zamknute = 1 pre rolu admin (má všetko, nedá sa meniť).
DROP PROCEDURE IF EXISTS sp_matica_nacitaj;
CREATE PROCEDURE sp_matica_nacitaj (IN p_id_konajuci INT UNSIGNED, IN p_id_role INT UNSIGNED)
BEGIN
  CALL sp_role_over_upravu(p_id_konajuci, 'zobrazit', 'role.matica', p_id_role, NULL, 0);
  IF NOT EXISTS (SELECT 1 FROM role WHERE id = p_id_role) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'ROLA_NEEXISTUJE';
  END IF;
  SELECT k.id AS id_komponenty, k.kod AS komponent_kod, k.nazov AS komponent_nazov, k.poradie AS komponent_poradie, k.systemovy,
         p.id AS id_prava, p.kod AS pravo_kod, p.nazov AS pravo_nazov, p.popis AS pravo_popis, p.akcia, p.poradie, p.vyzaduje_2fa,
         EXISTS (SELECT 1 FROM role_prava rp WHERE rp.id_role = p_id_role AND rp.id_prava = p.id) AS povolene,
         (SELECT r.kod = 'admin' FROM role r WHERE r.id = p_id_role) AS zamknute,
         (SELECT r.verzia FROM role r WHERE r.id = p_id_role) AS verzia_role
    FROM prava p
    JOIN komponenty k ON k.id = p.id_komponenty AND k.aktivny = 1
   WHERE p.aktivne = 1
   ORDER BY k.poradie, k.nazov, p.poradie, p.nazov
   LIMIT 100;
END;

-- ===== C) Zápis =====
DROP PROCEDURE IF EXISTS sp_role_pridaj;
CREATE PROCEDURE sp_role_pridaj (
  IN p_id_konajuci INT UNSIGNED,
  IN p_kod   VARCHAR(40),
  IN p_nazov VARCHAR(80),
  IN p_popis VARCHAR(255)
)
BEGIN
  DECLARE v_id INT UNSIGNED;
  CALL sp_role_over_upravu(p_id_konajuci, 'spravovat', 'role.pridaj', NULL, NULL, 0);
  IF p_kod IS NULL OR p_kod NOT REGEXP '(?-i)^[a-z][a-z0-9_]{2,39}$'
     OR p_nazov IS NULL OR CHAR_LENGTH(p_nazov) NOT BETWEEN 1 AND 80 OR p_nazov <> TRIM(p_nazov)
     OR LOCATE('<', CONCAT(p_nazov, IFNULL(p_popis, ''))) > 0 OR LOCATE('>', CONCAT(p_nazov, IFNULL(p_popis, ''))) > 0
     OR (p_popis IS NOT NULL AND CHAR_LENGTH(p_popis) > 255) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  IF EXISTS (SELECT 1 FROM role WHERE kod = p_kod) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'ROLA_EXISTUJE';
  END IF;
  INSERT INTO role (kod, nazov, popis, systemova, aktivna) VALUES (p_kod, p_nazov, p_popis, 0, 1);
  SET v_id = LAST_INSERT_ID();
  CALL sp_audit_zapis(p_id_konajuci, 'role.pridaj', 'role', v_id, p_kod, 1);
  SELECT v_id AS id;
END;

DROP PROCEDURE IF EXISTS sp_role_zmen;
CREATE PROCEDURE sp_role_zmen (
  IN p_id_konajuci INT UNSIGNED,
  IN p_id_role INT UNSIGNED,
  IN p_nazov   VARCHAR(80),
  IN p_popis   VARCHAR(255),
  IN p_verzia  INT UNSIGNED
)
BEGIN
  DECLARE v_kod VARCHAR(40);
  DECLARE v_system TINYINT;
  CALL sp_role_over_upravu(p_id_konajuci, 'spravovat', 'role.zmen', p_id_role, NULL, 0);
  CALL sp_role_nacitaj_zamkni(p_id_role, p_verzia, v_kod, v_system);
  IF p_nazov IS NULL OR CHAR_LENGTH(p_nazov) NOT BETWEEN 1 AND 80 OR p_nazov <> TRIM(p_nazov)
     OR LOCATE('<', CONCAT(p_nazov, IFNULL(p_popis, ''))) > 0 OR LOCATE('>', CONCAT(p_nazov, IFNULL(p_popis, ''))) > 0
     OR (p_popis IS NOT NULL AND CHAR_LENGTH(p_popis) > 255) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  UPDATE role SET nazov = p_nazov, popis = p_popis, verzia = verzia + 1 WHERE id = p_id_role;
  CALL sp_audit_zapis(p_id_konajuci, 'role.zmen', 'role', p_id_role, v_kod, 1);
END;

-- Aktivácia (bez 2FA) a deaktivácia (čerstvé 2FA). Rola admin sa nedá deaktivovať.
DROP PROCEDURE IF EXISTS sp_role_nastav_aktivna;
CREATE PROCEDURE sp_role_nastav_aktivna (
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
  CALL sp_audit_zapis(p_id_konajuci, IF(p_aktivna = 1, 'role.aktivuj', 'role.deaktivuj'), 'role', p_id_role, v_kod, 1);
END;

-- Zmazanie len nepoužitej, nesystémovej roly (čerstvé 2FA).
DROP PROCEDURE IF EXISTS sp_role_zmaz;
CREATE PROCEDURE sp_role_zmaz (
  IN p_id_konajuci INT UNSIGNED,
  IN p_id_role INT UNSIGNED,
  IN p_verzia  INT UNSIGNED,
  IN p_totp_krok BIGINT UNSIGNED
)
BEGIN
  DECLARE v_kod VARCHAR(40);
  DECLARE v_system TINYINT;
  CALL sp_role_over_upravu(p_id_konajuci, 'spravovat', 'role.zmaz', p_id_role, NULL, 0);
  CALL sp_role_nacitaj_zamkni(p_id_role, p_verzia, v_kod, v_system);
  IF v_system = 1 OR v_kod = 'admin' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'ROLA_CHRANENA';
  END IF;
  IF EXISTS (SELECT 1 FROM pouzivatelia_role WHERE id_role = p_id_role) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'ROLA_POUZITA';
  END IF;
  CALL sp_role_over_upravu(p_id_konajuci, 'spravovat', 'role.zmaz', p_id_role, p_totp_krok, 1);
  DELETE FROM role WHERE id = p_id_role;
  CALL sp_audit_zapis(p_id_konajuci, 'role.zmaz', 'role', p_id_role, v_kod, 1);
END;

-- Uloženie matice jednej roly: p_prava = zoznam id práv oddelených čiarkou ('' = žiadne). Nahradí celú sadu práv roly.
-- Rola admin je zamknutá. Konajúci (nie admin) si nesmie zmenou vlastnej roly odobrať právo na správu rolí (SEBA_ZAMKNUTIE).
DROP PROCEDURE IF EXISTS sp_role_prava_uloz;
CREATE PROCEDURE sp_role_prava_uloz (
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