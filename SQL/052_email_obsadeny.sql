-- 052: prihlásený sa dozvie, že e-mail už používa iný účet (Martin: "pridaj hlasku email je uz pouzity"); hádanie adries brzdí limit
-- p_stav / p_vytvorene: 1 = žiadosť vytvorená, 2 = adresu už má iný účet, 3 = priveľa žiadostí za hodinu
SET NAMES utf8mb4;
DROP PROCEDURE IF EXISTS sp_email_ziadost_stav;

CREATE PROCEDURE sp_email_ziadost_stav(
  IN  p_id          INT UNSIGNED,
  IN  p_email       VARCHAR(190),
  IN  p_pocet       INT,
  IN  p_aj_zalozne  TINYINT,
  OUT p_stav        TINYINT
)
BEGIN
  SET p_stav = 0;
  IF p_pocet >= 3 OR (SELECT COUNT(*) FROM audit_zmien
                       WHERE id_pouzivatelia_konajuci = p_id AND cas > NOW() - INTERVAL 1 HOUR
                         AND akcia = 'pouzivatelia.email_obsadeny') >= 5 THEN
    SET p_stav = 3;
  ELSEIF EXISTS (SELECT 1 FROM pouzivatelia WHERE email = LOWER(TRIM(p_email)))
      OR (p_aj_zalozne = 1 AND EXISTS (SELECT 1 FROM pouzivatelia_zalozny_email
                                        WHERE email = LOWER(TRIM(p_email)) AND id_pouzivatelia <> p_id)) THEN
    CALL sp_audit_zapis(p_id, 'pouzivatelia.email_obsadeny', 'pouzivatelia', p_id, NULL, 0);
    SET p_stav = 2;
  END IF;
END;

DROP PROCEDURE IF EXISTS sp_pouzivatelia_email_zmen_ziadost;

CREATE PROCEDURE `sp_pouzivatelia_email_zmen_ziadost`(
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
  CALL sp_email_ziadost_stav(p_id_konajuci, p_novy_email, v_pocet, 0, p_vytvorene);
  IF p_vytvorene = 0 THEN
    UPDATE overovacie_tokeny SET platne_do = NOW()
     WHERE id_pouzivatelia = p_id_konajuci AND ucel = 'zmena_emailu' AND pouzity_o IS NULL AND platne_do > NOW();
    INSERT INTO overovacie_tokeny (id_pouzivatelia, ucel, email, token_hash, platne_do)
    VALUES (p_id_konajuci, 'zmena_emailu', LOWER(TRIM(p_novy_email)), p_token_hash, NOW() + INTERVAL 24 HOUR);
    CALL sp_audit_zapis(p_id_konajuci, 'pouzivatelia.email_zmen_ziadost', 'pouzivatelia', p_id_konajuci, 'email', 1);
    SET p_vytvorene = 1;
  END IF;
END;

DROP PROCEDURE IF EXISTS sp_zalozny_email_ziadost;

CREATE PROCEDURE `sp_zalozny_email_ziadost`(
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
  CALL sp_email_ziadost_stav(p_id_konajuci, p_email, v_pocet, 1, p_vytvorene);
  IF p_vytvorene = 0 THEN
    UPDATE overovacie_tokeny SET platne_do = NOW()
     WHERE id_pouzivatelia = p_id_konajuci AND ucel = 'zalozny_email' AND pouzity_o IS NULL AND platne_do > NOW();
    INSERT INTO overovacie_tokeny (id_pouzivatelia, ucel, email, token_hash, platne_do)
    VALUES (p_id_konajuci, 'zalozny_email', LOWER(TRIM(p_email)), p_token_hash, NOW() + INTERVAL 24 HOUR);
    CALL sp_audit_zapis(p_id_konajuci, 'pouzivatelia.zalozny_email_ziadost', 'pouzivatelia', p_id_konajuci, 'zalozny_email', 1);
    SET p_vytvorene = 1;
  END IF;
END;

UPDATE texty SET text = 'Overovací odkaz na {adresa} je odoslaný. Čaká na potvrdenie.', predvoleny_text = 'Overovací odkaz na {adresa} je odoslaný. Čaká na potvrdenie.'
 WHERE kluc = 'profil.caka_overenie' AND verzia = 1;

UPDATE texty SET text = 'Na novú adresu sme poslali overovací odkaz. Dovtedy platí pôvodný e-mail.', predvoleny_text = 'Na novú adresu sme poslali overovací odkaz. Dovtedy platí pôvodný e-mail.'
 WHERE kluc = 'profil.email_hotovo' AND verzia = 1;

UPDATE texty SET text = 'Na záložnú adresu sme poslali overovací odkaz.', predvoleny_text = 'Na záložnú adresu sme poslali overovací odkaz.'
 WHERE kluc = 'profil.zalozny_hotovo' AND verzia = 1;
