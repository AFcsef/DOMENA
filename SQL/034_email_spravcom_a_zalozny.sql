-- HRAME_STOLOVE_HRY – krok 034: zmena e-mailu správcom a záložný e-mail s overením
-- Aktualizované: 23. 12. 2026 (AFCSEF-PC). Schválené (Martin: "ano daj doplnit zmenu emailu spravcom a zalozny email z overenim pridaj do povoleni").

CREATE TABLE pouzivatelia_zalozny_email (
  id_pouzivatelia INT UNSIGNED NOT NULL,
  email           VARCHAR(190) NOT NULL,
  overeny_o       DATETIME     NOT NULL,
  PRIMARY KEY (id_pouzivatelia),
  UNIQUE KEY uq_zalozny_email (email),
  CONSTRAINT fk_zalozny_email_pouzivatel FOREIGN KEY (id_pouzivatelia) REFERENCES pouzivatelia (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

ALTER TABLE overovacie_tokeny DROP CONSTRAINT ck_overovacie_tokeny_ucel;

ALTER TABLE overovacie_tokeny ADD CONSTRAINT ck_overovacie_tokeny_ucel CHECK (ucel IN ('registracia','zmena_emailu','reset_hesla','zalozny_email'));

INSERT INTO prava (id_komponenty, kod, nazov, popis, akcia, poradie)
  SELECT k.id, v.kod, v.nazov, v.popis, 'osobitne', v.poradie
    FROM komponenty k
    JOIN (
      SELECT 'pouzivatelia.email_zmenit' AS kod, 'Meniť e-mail používateľom' AS nazov, 'Zadať používateľovi novú adresu; platí až po jeho potvrdení' AS popis, 60 AS poradie
      UNION ALL SELECT 'pouzivatelia.zalozny_email', 'Mať záložný e-mail', 'Nastaviť si vlastný záložný e-mail na obnovu hesla', 70
    ) v ON k.kod = 'pouzivatelia';

INSERT INTO role_prava (id_role, id_prava)
  SELECT r.id, p.id FROM role r JOIN prava p
      ON (r.kod = 'admin' AND p.kod IN ('pouzivatelia.email_zmenit', 'pouzivatelia.zalozny_email'))
      OR (r.kod = 'pouzivatel' AND p.kod = 'pouzivatelia.zalozny_email');

CREATE PROCEDURE sp_pouzivatelia_email_zmen_spravca (
  IN p_id_konajuci INT UNSIGNED,
  IN p_id          INT UNSIGNED,
  IN p_novy_email  VARCHAR(190),
  IN p_token_hash  CHAR(64),
  IN p_krok        BIGINT UNSIGNED
)
BEGIN
  DECLARE v_pocet INT DEFAULT 0;

  IF @@in_transaction = 0 OR p_id IS NULL OR p_novy_email IS NULL OR p_novy_email NOT LIKE '_%@_%._%'
     OR CHAR_LENGTH(p_novy_email) > 190 OR fn_je_hash(p_token_hash) = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  IF p_id_konajuci IS NULL OR fn_ma_pravo(p_id_konajuci, 'pouzivatelia.email_zmenit') = 0 THEN
    CALL sp_audit_zapis(p_id_konajuci, 'pouzivatelia.email_zmen_spravca', 'pouzivatelia', p_id, NULL, 0);
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRISTUP_ZAMIETNUTY';
  END IF;
  IF p_id = p_id_konajuci THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'VLASTNA_ZMENA';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pouzivatelia WHERE id = p_id AND aktivny = 1) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'POUZIVATEL_NEEXISTUJE';
  END IF;
  -- cez cudzí e-mail sa dá účet prevziať: kto nie je správca, nesmie meniť účet s právom, ktoré sám nemá
  IF fn_je_admin(p_id_konajuci) = 0 AND (fn_je_admin(p_id) = 1 OR EXISTS (
       SELECT 1 FROM prava p
        WHERE (p.id IN (SELECT rp.id_prava FROM pouzivatelia_role ur JOIN role_prava rp ON rp.id_role = ur.id_role WHERE ur.id_pouzivatelia = p_id)
               OR p.id IN (SELECT up.id_prava FROM pouzivatelia_prava up WHERE up.id_pouzivatelia = p_id AND up.povolene = 1))
          AND fn_ma_pravo(p_id_konajuci, p.kod) = 0)) THEN
    CALL sp_audit_zapis(p_id_konajuci, 'pouzivatelia.email_zmen_spravca', 'pouzivatelia', p_id, NULL, 0);
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRISTUP_ZAMIETNUTY';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pouzivatelia WHERE id = p_id_konajuci AND dvojfaktor_zapnuty = 1) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'DVOJFAKTOR_POTREBNY';
  END IF;
  CALL sp_totp_krok_over(p_id_konajuci, p_krok, 'pouzivatelia.email_zmen_spravca', 'pouzivatelia', p_id);

  IF EXISTS (SELECT 1 FROM pouzivatelia WHERE email = LOWER(TRIM(p_novy_email))) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'EMAIL_OBSADENY';
  END IF;
  SELECT COUNT(*) INTO v_pocet FROM overovacie_tokeny
   WHERE id_pouzivatelia = p_id AND ucel = 'zmena_emailu' AND vytvorene > NOW() - INTERVAL 1 HOUR;
  IF v_pocet >= 3 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'EMAIL_LIMIT';
  END IF;

  -- staré odkazy (zmena, obnova hesla, registrácia) prestávajú platiť
  UPDATE overovacie_tokeny SET platne_do = NOW()
   WHERE id_pouzivatelia = p_id AND ucel IN ('zmena_emailu','reset_hesla','registracia') AND pouzity_o IS NULL AND platne_do > NOW();
  INSERT INTO overovacie_tokeny (id_pouzivatelia, ucel, email, token_hash, platne_do)
  VALUES (p_id, 'zmena_emailu', LOWER(TRIM(p_novy_email)), p_token_hash, NOW() + INTERVAL 24 HOUR);
  CALL sp_audit_zapis(p_id_konajuci, 'pouzivatelia.email_zmen_spravca', 'pouzivatelia', p_id, 'email', 1);
END;

CREATE PROCEDURE sp_zalozny_email_nacitaj (
  IN p_id_konajuci INT UNSIGNED
)
BEGIN
  SELECT email FROM pouzivatelia_zalozny_email WHERE id_pouzivatelia = p_id_konajuci;
END;

CREATE PROCEDURE sp_zalozny_email_ziadost (
  IN  p_id_konajuci INT UNSIGNED,
  IN  p_email       VARCHAR(190),
  IN  p_token_hash  CHAR(64),
  IN  p_krok        BIGINT UNSIGNED,
  OUT p_vytvorene   TINYINT
)
BEGIN
  DECLARE v_pocet INT DEFAULT 0;

  SET p_vytvorene = 0;
  IF @@in_transaction = 0 OR p_email IS NULL OR p_email NOT LIKE '_%@_%._%' OR CHAR_LENGTH(p_email) > 190
     OR fn_je_hash(p_token_hash) = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  IF p_id_konajuci IS NULL OR fn_ma_pravo(p_id_konajuci, 'pouzivatelia.zalozny_email') = 0
     OR NOT EXISTS (SELECT 1 FROM pouzivatelia WHERE id = p_id_konajuci AND email_overeny_o IS NOT NULL) THEN
    CALL sp_audit_zapis(p_id_konajuci, 'pouzivatelia.zalozny_email_ziadost', 'pouzivatelia', p_id_konajuci, NULL, 0);
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRISTUP_ZAMIETNUTY';
  END IF;
  IF EXISTS (SELECT 1 FROM pouzivatelia WHERE id = p_id_konajuci AND dvojfaktor_zapnuty = 1) THEN
    CALL sp_totp_krok_over(p_id_konajuci, p_krok, 'pouzivatelia.zalozny_email_ziadost', 'pouzivatelia', p_id_konajuci);
  END IF;

  SELECT COUNT(*) INTO v_pocet FROM overovacie_tokeny
   WHERE id_pouzivatelia = p_id_konajuci AND ucel = 'zalozny_email' AND vytvorene > NOW() - INTERVAL 1 HOUR;
  IF v_pocet < 3
     AND NOT EXISTS (SELECT 1 FROM pouzivatelia WHERE email = LOWER(TRIM(p_email)))
     AND NOT EXISTS (SELECT 1 FROM pouzivatelia_zalozny_email WHERE email = LOWER(TRIM(p_email))) THEN
    UPDATE overovacie_tokeny SET platne_do = NOW()
     WHERE id_pouzivatelia = p_id_konajuci AND ucel = 'zalozny_email' AND pouzity_o IS NULL AND platne_do > NOW();
    INSERT INTO overovacie_tokeny (id_pouzivatelia, ucel, email, token_hash, platne_do)
    VALUES (p_id_konajuci, 'zalozny_email', LOWER(TRIM(p_email)), p_token_hash, NOW() + INTERVAL 24 HOUR);
    CALL sp_audit_zapis(p_id_konajuci, 'pouzivatelia.zalozny_email_ziadost', 'pouzivatelia', p_id_konajuci, 'zalozny_email', 1);
    SET p_vytvorene = 1;
  END IF;
END;

CREATE PROCEDURE sp_zalozny_email_odstran (
  IN p_id_konajuci INT UNSIGNED,
  IN p_krok        BIGINT UNSIGNED
)
BEGIN
  IF @@in_transaction = 0 OR NOT EXISTS (SELECT 1 FROM pouzivatelia WHERE id = p_id_konajuci AND aktivny = 1) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRISTUP_ZAMIETNUTY';
  END IF;
  IF EXISTS (SELECT 1 FROM pouzivatelia WHERE id = p_id_konajuci AND dvojfaktor_zapnuty = 1) THEN
    CALL sp_totp_krok_over(p_id_konajuci, p_krok, 'pouzivatelia.zalozny_email_odstran', 'pouzivatelia', p_id_konajuci);
  END IF;
  DELETE FROM pouzivatelia_zalozny_email WHERE id_pouzivatelia = p_id_konajuci;
  UPDATE overovacie_tokeny SET platne_do = NOW()
   WHERE id_pouzivatelia = p_id_konajuci AND ucel IN ('zalozny_email','reset_hesla') AND pouzity_o IS NULL AND platne_do > NOW();
  CALL sp_audit_zapis(p_id_konajuci, 'pouzivatelia.zalozny_email_odstran', 'pouzivatelia', p_id_konajuci, 'zalozny_email', 1);
END;

DROP PROCEDURE IF EXISTS sp_overovacie_tokeny_poziadaj;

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
  SET v_id = (SELECT id FROM pouzivatelia
               WHERE email = LOWER(TRIM(p_email)) AND aktivny = 1
                 AND ((p_ucel = 'registracia' AND email_overeny_o IS NULL)
                   OR (p_ucel = 'reset_hesla'  AND email_overeny_o IS NOT NULL))
               LIMIT 1);
  -- obnova hesla aj na overený záložný e-mail (adresa, ktorá nie je hlavnou adresou nikoho)
  IF v_id IS NULL AND p_ucel = 'reset_hesla'
     AND NOT EXISTS (SELECT 1 FROM pouzivatelia WHERE email = LOWER(TRIM(p_email))) THEN
    SET v_id = (SELECT u.id FROM pouzivatelia_zalozny_email z JOIN pouzivatelia u ON u.id = z.id_pouzivatelia
                 WHERE z.email = LOWER(TRIM(p_email)) AND u.aktivny = 1 AND u.email_overeny_o IS NOT NULL
                   AND fn_ma_pravo(u.id, 'pouzivatelia.zalozny_email') = 1
                 LIMIT 1);
  END IF;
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

DROP PROCEDURE IF EXISTS sp_overovacie_tokeny_over;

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

  IF @@in_transaction = 0 OR fn_je_hash(p_token_hash) = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;

  SELECT id, id_pouzivatelia, ucel, email INTO v_token, p_id, p_ucel, v_email
    FROM overovacie_tokeny
   WHERE token_hash = p_token_hash AND pouzity_o IS NULL AND platne_do > NOW()
     AND ucel IN ('registracia','zmena_emailu','zalozny_email')
   LIMIT 1 FOR UPDATE;
  IF v_token IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'TOKEN_NEPLATNY';
  END IF;

  UPDATE overovacie_tokeny SET pouzity_o = NOW() WHERE id = v_token;
  IF p_ucel = 'registracia' THEN
    UPDATE pouzivatelia SET email_overeny_o = NOW() WHERE id = p_id AND aktivny = 1 AND email_overeny_o IS NULL;
  ELSEIF p_ucel = 'zmena_emailu' THEN
    UPDATE pouzivatelia SET email = v_email, email_overeny_o = NOW() WHERE id = p_id AND aktivny = 1;
    -- záložná adresa rovnaká ako nová hlavná už nemá zmysel
    DELETE FROM pouzivatelia_zalozny_email WHERE id_pouzivatelia = p_id AND email = v_email;
    -- odkazy na obnovu hesla poslané na starú adresu už neplatia
    UPDATE overovacie_tokeny SET platne_do = NOW()
     WHERE id_pouzivatelia = p_id AND ucel = 'reset_hesla' AND pouzity_o IS NULL AND platne_do > NOW();
  ELSE
    IF EXISTS (SELECT 1 FROM pouzivatelia WHERE email = v_email)
       OR NOT EXISTS (SELECT 1 FROM pouzivatelia WHERE id = p_id AND aktivny = 1) THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'TOKEN_NEPLATNY';
    END IF;
    -- cudzí záložný e-mail s rovnakou adresou zastaví jedinečný kľúč (chyba 1062)
    DELETE FROM pouzivatelia_zalozny_email WHERE id_pouzivatelia = p_id;
    INSERT INTO pouzivatelia_zalozny_email (id_pouzivatelia, email, overeny_o) VALUES (p_id, v_email, NOW());
    UPDATE overovacie_tokeny SET platne_do = NOW()
     WHERE id_pouzivatelia = p_id AND ucel = 'reset_hesla' AND pouzity_o IS NULL AND platne_do > NOW();
  END IF;
  CALL sp_audit_zapis(p_id, CONCAT('tokeny.over.', p_ucel), 'pouzivatelia', p_id, 'email', 1);
END;

INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, parametre, povinne_parametre, max_dlzka, popis)
  SELECT k.id, v.kluc, v.typ, v.text, v.text, v.parametre, v.parametre, v.max_dlzka, v.popis
    FROM komponenty k
    JOIN (
      SELECT 'detail.email_popis' AS kluc, 'text' AS typ, 'Nová adresa začne platiť, až keď ju používateľ potvrdí z odkazu. Vopred si overte, že o zmenu žiada naozaj on.' AS text, NULL AS parametre, 300 AS max_dlzka, 'Zmena e-mailu správcom' AS popis
      UNION ALL SELECT 'detail.email_hotovo', 'hlaska', 'Na novú adresu sme poslali odkaz na potvrdenie.', NULL, 300, 'Po zadaní novej adresy správcom'
      UNION ALL SELECT 'detail.chyba_email_obsadeny', 'chyba', 'Túto adresu už používa iný účet.', NULL, 300, 'Zmena e-mailu správcom'
      UNION ALL SELECT 'detail.chyba_email_limit', 'chyba', 'Pre tento účet bolo za poslednú hodinu priveľa žiadostí. Skúste to neskôr.', NULL, 300, 'Zmena e-mailu správcom'
      UNION ALL SELECT 'profil.zalozny_nadpis', 'text', 'Záložný e-mail', NULL, 100, 'Blok v profile'
      UNION ALL SELECT 'profil.zalozny_popis', 'text', 'Ak hlavná adresa prestane fungovať, odkaz na obnovenie hesla si môžete dať poslať na záložnú.', NULL, 300, 'Blok v profile'
      UNION ALL SELECT 'profil.zalozny_pole', 'text', 'Nová záložná adresa', NULL, 100, 'Pole formulára'
      UNION ALL SELECT 'profil.zalozny_poslat', 'text', 'Poslať overovací odkaz', NULL, 100, 'Tlačidlo'
      UNION ALL SELECT 'profil.zalozny_hotovo', 'hlaska', 'Ak sa adresa dá použiť, poslali sme na ňu overovací odkaz.', NULL, 300, 'Odpoveď je rovnaká, aj keď adresu už má iný účet'
      UNION ALL SELECT 'profil.zalozny_odstranit', 'text', 'Odstrániť záložný e-mail', NULL, 100, 'Nadpis a tlačidlo'
      UNION ALL SELECT 'profil.zalozny_odstraneny', 'hlaska', 'Záložný e-mail je odstránený.', NULL, 300, 'Po odstránení'
      UNION ALL SELECT 'profil.chyba_zalozny_rovnaky', 'chyba', 'Záložná adresa musí byť iná ako hlavná.', NULL, 300, 'Rovnaká ako hlavný e-mail'
      UNION ALL SELECT 'email.zmena_emailu_spravca.telo', 'email_telo', 'Dobrý deň,\n\nsprávca zadal túto adresu k vášmu účtu. Potvrdíte ju na tomto odkaze (platí 24 hodín):\n{odkaz}\n\nAk o účte neviete, tento e-mail ignorujte.', 'odkaz', 2000, 'Na novú adresu pri zmene správcom'
      UNION ALL SELECT 'email.zmena_emailu_spravca_oznam.telo', 'email_telo', 'Dobrý deň,\n\nsprávca zadal k vášmu účtu novú e-mailovú adresu. Zmena platí až po jej potvrdení.\n\nAk ste o to nežiadali, hneď sa obráťte na správcu.', NULL, 2000, 'Na pôvodnú adresu pri zmene správcom'
      UNION ALL SELECT 'email.zalozny_email.telo', 'email_telo', 'Dobrý deň,\n\ntúto adresu si niekto zadal ako záložnú. Potvrdíte ju na tomto odkaze (platí 24 hodín):\n{odkaz}\n\nAk ste to neboli vy, tento e-mail ignorujte.', 'odkaz', 2000, 'Overenie záložnej adresy'
      UNION ALL SELECT 'email.zalozny_email_oznam.predmet', 'email_predmet', 'Zmena záložného e-mailu', NULL, 150, 'Na hlavnú adresu'
      UNION ALL SELECT 'email.zalozny_email_oznam.telo', 'email_telo', 'Dobrý deň,\n\nk vášmu účtu sa nastavuje alebo mení záložný e-mail.\n\nAk ste to neboli vy, hneď si zmeňte heslo a dajte vedieť správcovi.', NULL, 2000, 'Na hlavnú adresu'
    ) v ON k.kod = 'pouzivatelia';
