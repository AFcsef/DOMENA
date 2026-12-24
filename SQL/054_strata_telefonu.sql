-- 054: strata telefónu pri dvojfaktorovom overení (Martin odsúhlasil všetky tri cesty + hlášku o záložnom kóde)
--  1. správca zruší 2FA inému účtu (nové právo pouzivatelia.reset_2fa, kód z aplikácie)
--  2. používateľ si prenesie 2FA na nový telefón (aj pri povinnom overení)
--  3. núdzové zrušenie pre jediného správcu (volá ho len skript na PC, web ho volať nemôže)
SET NAMES utf8mb4;

INSERT IGNORE INTO prava (id_komponenty, kod, nazov, akcia, poradie, vyzaduje_2fa, popis)
  SELECT id_komponenty, 'pouzivatelia.reset_2fa', 'Zrušiť dvojfaktorové overenie používateľa', 'osobitne', 65, 1,
         'Pri strate telefónu aj záložných kódov; treba kód z aplikácie.'
    FROM prava WHERE kod = 'pouzivatelia.email_zmenit';

INSERT IGNORE INTO role_prava (id_role, id_prava)
  SELECT r.id, p.id FROM role r JOIN prava p ON p.kod = 'pouzivatelia.reset_2fa' WHERE r.kod = 'admin';

-- spoločné kroky: vypnutie (vlastné, správcom, núdzové) a uloženie (zapnutie, nový telefón)
DROP PROCEDURE IF EXISTS sp_dvojfaktor_zrus_udaje;

CREATE PROCEDURE sp_dvojfaktor_zrus_udaje(IN p_id INT UNSIGNED)
BEGIN
  -- posledný použitý krok ostáva, aby sa kód nedal použiť znova
  UPDATE pouzivatelia SET dvojfaktor_zapnuty = 0, dvojfaktor_ziadany = 0, dvojfaktor_tajomstvo = NULL WHERE id = p_id;
  DELETE FROM zalozne_kody WHERE id_pouzivatelia = p_id;
  DELETE FROM dovercive_zariadenia WHERE id_pouzivatelia = p_id;
END;

DROP PROCEDURE IF EXISTS sp_dvojfaktor_uloz_udaje;

CREATE PROCEDURE sp_dvojfaktor_uloz_udaje(IN p_id INT UNSIGNED, IN p_tajomstvo VARCHAR(255), IN p_kody_hash LONGTEXT)
BEGIN
  DECLARE v_spravnych INT DEFAULT 0;

  IF p_id IS NULL OR p_tajomstvo IS NULL OR p_kody_hash IS NULL OR NOT (p_tajomstvo REGEXP '^[A-Za-z0-9+/=]{40,255}$') THEN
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

  DELETE FROM dovercive_zariadenia WHERE id_pouzivatelia = p_id;
  DELETE FROM zalozne_kody WHERE id_pouzivatelia = p_id;
  INSERT INTO zalozne_kody (id_pouzivatelia, kod_hash)
  SELECT p_id, t.h FROM JSON_TABLE(p_kody_hash, '$[*]' COLUMNS (h CHAR(64) PATH '$')) AS t;
  UPDATE pouzivatelia SET dvojfaktor_tajomstvo = p_tajomstvo, dvojfaktor_zapnuty = 1 WHERE id = p_id;
END;

DROP PROCEDURE IF EXISTS sp_dvojfaktor_zapni;

CREATE PROCEDURE sp_dvojfaktor_zapni(
  IN p_id         INT UNSIGNED,
  IN p_tajomstvo  VARCHAR(255),
  IN p_krok       BIGINT UNSIGNED,
  IN p_kody_hash  LONGTEXT
)
BEGIN
  IF @@in_transaction = 0 OR p_id IS NULL OR p_krok IS NULL THEN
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
  CALL sp_dvojfaktor_uloz_udaje(p_id, p_tajomstvo, p_kody_hash);
  -- roly, ktoré čakali na 2FA, odteraz nahradia pôvodné
  CALL sp_role_dokonci_vymeny(p_id, NULL);
  CALL sp_audit_zapis(p_id, 'dvojfaktor.zapni', 'pouzivatelia', p_id, 'dvojfaktor_tajomstvo, zalozne_kody', 1);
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

  CALL sp_dvojfaktor_zrus_udaje(p_id);
  CALL sp_audit_zapis(p_id, 'dvojfaktor.vypni', 'pouzivatelia', p_id, 'dvojfaktor_tajomstvo, zalozne_kody', 1);
END;

-- nový telefón, krok 1: overí sa terajší kód (z aplikácie alebo záložný)
DROP PROCEDURE IF EXISTS sp_dvojfaktor_zmen_over;

CREATE PROCEDURE sp_dvojfaktor_zmen_over(
  IN p_id       INT UNSIGNED,
  IN p_krok     BIGINT UNSIGNED,
  IN p_kod_hash CHAR(64)
)
BEGIN
  DECLARE v_ok TINYINT DEFAULT 0;

  IF @@in_transaction = 0 OR (p_krok IS NULL) = (p_kod_hash IS NULL) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pouzivatelia WHERE id = p_id AND aktivny = 1 AND dvojfaktor_zapnuty = 1) THEN
    CALL sp_audit_zapis(NULL, 'dvojfaktor.zmen_over', 'pouzivatelia', p_id, NULL, 0);
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRISTUP_ZAMIETNUTY';
  END IF;
  IF p_krok IS NOT NULL THEN
    CALL sp_totp_krok_over(p_id, p_krok, 'dvojfaktor.zmen_over', 'pouzivatelia', p_id);
  ELSE
    CALL sp_dvojfaktor_zalozny_kod_pouzi(p_id, p_kod_hash, v_ok);
    IF v_ok <> 1 THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'OVERENIE_2FA';
    END IF;
  END IF;
  CALL sp_audit_zapis(p_id, 'dvojfaktor.zmen_over', 'pouzivatelia', p_id, NULL, 1);
END;

-- nový telefón, krok 2: kód z nového telefónu; starý telefón, staré záložné kódy a zapamätané zariadenia prestanú platiť
DROP PROCEDURE IF EXISTS sp_dvojfaktor_zmen;

CREATE PROCEDURE sp_dvojfaktor_zmen(
  IN p_id         INT UNSIGNED,
  IN p_tajomstvo  VARCHAR(255),
  IN p_krok       BIGINT UNSIGNED,
  IN p_kody_hash  LONGTEXT
)
BEGIN
  IF @@in_transaction = 0 OR p_id IS NULL OR p_krok IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pouzivatelia WHERE id = p_id AND aktivny = 1 AND dvojfaktor_zapnuty = 1) THEN
    CALL sp_audit_zapis(NULL, 'dvojfaktor.zmen', 'pouzivatelia', p_id, NULL, 0);
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRISTUP_ZAMIETNUTY';
  END IF;
  -- nové tajomstvo: krok použitý starým telefónom sa naň nevzťahuje
  UPDATE pouzivatelia SET dvojfaktor_posledny_krok = NULL WHERE id = p_id;
  CALL sp_totp_krok_over(p_id, p_krok, 'dvojfaktor.zmen', 'pouzivatelia', p_id);
  CALL sp_dvojfaktor_uloz_udaje(p_id, p_tajomstvo, p_kody_hash);
  CALL sp_audit_zapis(p_id, 'dvojfaktor.zmen', 'pouzivatelia', p_id, 'dvojfaktor_tajomstvo, zalozne_kody', 1);
END;

DROP PROCEDURE IF EXISTS sp_dvojfaktor_zrus_spravcom;

CREATE PROCEDURE sp_dvojfaktor_zrus_spravcom(
  IN p_id_konajuci INT UNSIGNED,
  IN p_id          INT UNSIGNED,
  IN p_krok        BIGINT UNSIGNED
)
BEGIN
  IF @@in_transaction = 0 OR p_id IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  IF p_id_konajuci IS NULL OR fn_ma_pravo(p_id_konajuci, 'pouzivatelia.reset_2fa') = 0 THEN
    CALL sp_audit_zapis(p_id_konajuci, 'dvojfaktor.zrus_spravcom', 'pouzivatelia', p_id, NULL, 0);
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRISTUP_ZAMIETNUTY';
  END IF;
  IF p_id = p_id_konajuci THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'VLASTNA_ZMENA';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pouzivatelia WHERE id = p_id AND aktivny = 1 AND dvojfaktor_zapnuty = 1) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'POUZIVATEL_NEEXISTUJE';
  END IF;
  -- kto nie je správca, nesmie oslabiť účet s právom, ktoré sám nemá (rovnako ako pri zmene e-mailu)
  IF fn_je_admin(p_id_konajuci) = 0 AND (fn_je_admin(p_id) = 1 OR EXISTS (
       SELECT 1 FROM prava p
        WHERE (p.id IN (SELECT rp.id_prava FROM pouzivatelia_role ur JOIN role_prava rp ON rp.id_role = ur.id_role WHERE ur.id_pouzivatelia = p_id)
               OR p.id IN (SELECT up.id_prava FROM pouzivatelia_prava up WHERE up.id_pouzivatelia = p_id AND up.povolene = 1))
          AND fn_ma_pravo(p_id_konajuci, p.kod) = 0)) THEN
    CALL sp_audit_zapis(p_id_konajuci, 'dvojfaktor.zrus_spravcom', 'pouzivatelia', p_id, NULL, 0);
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRISTUP_ZAMIETNUTY';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pouzivatelia WHERE id = p_id_konajuci AND dvojfaktor_zapnuty = 1) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'DVOJFAKTOR_POTREBNY';
  END IF;
  CALL sp_totp_krok_over(p_id_konajuci, p_krok, 'dvojfaktor.zrus_spravcom', 'pouzivatelia', p_id);
  CALL sp_dvojfaktor_zrus_udaje(p_id);
  CALL sp_audit_zapis(p_id_konajuci, 'dvojfaktor.zrus_spravcom', 'pouzivatelia', p_id, 'dvojfaktor_tajomstvo, zalozne_kody', 1);
END;

DROP PROCEDURE IF EXISTS sp_dvojfaktor_zrus_nudzovo;

CREATE PROCEDURE sp_dvojfaktor_zrus_nudzovo(IN p_meno VARCHAR(190))
BEGIN
  DECLARE v_id INT UNSIGNED DEFAULT NULL;

  IF @@in_transaction = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  SELECT id INTO v_id FROM pouzivatelia WHERE prihlasovacie_meno = TRIM(p_meno) AND aktivny = 1 AND dvojfaktor_zapnuty = 1;
  IF v_id IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'POUZIVATEL_NEEXISTUJE';
  END IF;
  CALL sp_dvojfaktor_zrus_udaje(v_id);
  CALL sp_audit_zapis(NULL, 'dvojfaktor.zrus_nudzovo', 'pouzivatelia', v_id, 'dvojfaktor_tajomstvo, zalozne_kody', 1);
END;

INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, max_dlzka, popis)
  SELECT texty.id_komponenty, v.kluc, v.typ, v.text, v.text, v.dlzka, v.popis
    FROM texty
    JOIN (
      SELECT 'dvojfaktor.strata' AS kluc, 'text' AS typ, 'Stratili ste telefón? Zadajte jeden zo záložných kódov. Potom si v profile zvoľte Zmeniť telefón.' AS text, 300 AS dlzka, 'Prihlásenie: zadanie kódu' AS popis
      UNION ALL SELECT 'profil.telefon_nadpis', 'text', 'Telefón s overovacou aplikáciou', 100, 'Môj profil: riadok'
      UNION ALL SELECT 'profil.telefon_popis', 'text', 'Potvrďte heslom a kódom. Ak telefón nemáte, zadajte záložný kód. Potom naskenujete nový QR kód a dostanete nové záložné kódy.', 300, 'Môj profil: zmena telefónu'
      UNION ALL SELECT 'profil.telefon_zmenit', 'tlacidlo', 'Zmeniť telefón', 40, 'Môj profil: tlačidlo'
      UNION ALL SELECT 'detail.dvojfaktor_zrusit', 'tlacidlo', 'Zrušiť dvojfaktorové overenie', 60, 'Detail používateľa: tlačidlo'
      UNION ALL SELECT 'detail.dvojfaktor_popis', 'text', 'Použite len pri strate telefónu aj záložných kódov. Vopred si overte, že o to žiada naozaj on.', 300, 'Detail používateľa: upozornenie'
      UNION ALL SELECT 'detail.dvojfaktor_zruseny', 'text', 'Dvojfaktorové overenie používateľa je zrušené.', 200, 'Detail používateľa: hláška'
      UNION ALL SELECT 'email.dvojfaktor_zruseny.predmet', 'email_predmet', 'Správca zrušil vaše dvojfaktorové overenie', 150, 'Ide používateľovi'
      UNION ALL SELECT 'email.dvojfaktor_zruseny.telo', 'email_telo', 'Dobrý deň,\n\nsprávca zrušil dvojfaktorové overenie vášho účtu. Po prihlásení si ho zapnite znova.\n\nAk ste o to nežiadali, hneď si zmeňte heslo a dajte vedieť správcovi.', 2000, 'Ide používateľovi'
      UNION ALL SELECT 'email.dvojfaktor_zmeneny.predmet', 'email_predmet', 'Dvojfaktorové overenie je na novom telefóne', 150, 'Ide používateľovi'
      UNION ALL SELECT 'email.dvojfaktor_zmeneny.telo', 'email_telo', 'Dobrý deň,\n\ndvojfaktorové overenie vášho účtu bolo prenesené na nový telefón. Starý telefón a staré záložné kódy už neplatia.\n\nAk ste to neboli vy, hneď dajte vedieť správcovi.', 2000, 'Ide používateľovi'
    ) v
   WHERE texty.kluc = 'email.zmena_emailu_oznam.telo';
