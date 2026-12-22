-- HRAME_STOLOVE_HRY – krok 022 (NÁVRH, NESPÚŠŤAŤ bez schválenia): môj profil
-- Aktualizované: 22. 12. 2026 (AFCSEF-PC)
-- 1. sp_profil_zmen: vlastné zobrazené meno (prihlasovacie meno mení len správca)
-- 2. sp_dvojfaktor_vypni: vypnutie 2FA kódom z aplikácie ALEBO záložným kódom (stratený telefón)
-- 3. sp_pouzivatelia_email_zmen_ziadost: pri zapnutom 2FA vyžaduje aj čerstvý kód (nový parameter p_krok)
-- 4. sp_overovacie_tokeny_over: po zmene e-mailu prestanú platiť odkazy na obnovu hesla poslané na starú adresu
--    Správca (rola admin) si 2FA vypnúť nemôže (DVOJFAKTOR_POVINNY); výmena telefónu príde s nastavením podľa roly.
-- 5. 15 textov
-- Súčasné heslo overuje PHP (Argon2id), databáza dostane len kód 2FA. Tabuľky sa nemenia.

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

  IF fn_je_admin(p_id) = 1 THEN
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
      UNION ALL SELECT 'nastavenie_2fa.chyba_povinne', 'chyba', 'Pre vašu rolu je dvojfaktorové overenie povinné, preto sa nedá vypnúť.', NULL, 300, 'Správca sa pokúsil vypnúť 2FA'
      UNION ALL SELECT 'email.zmena_emailu.telo', 'email_telo', 'Dobrý deň,\n\nnovú adresu k svojmu účtu potvrdíte na tomto odkaze (platí 24 hodín):\n{odkaz}\n\nAk ste o zmenu nežiadali, tento e-mail ignorujte.', 'odkaz', 2000, 'Ide na NOVÚ adresu; predmet je email.overenie_emailu.predmet'
      UNION ALL SELECT 'email.zmena_emailu_oznam.predmet', 'email_predmet', 'Žiadosť o zmenu e-mailu', NULL, 150, 'Ide na STARÚ adresu'
      UNION ALL SELECT 'email.zmena_emailu_oznam.telo', 'email_telo', 'Dobrý deň,\n\nk vášmu účtu bola zadaná žiadosť o zmenu e-mailu. Zmena platí až po potvrdení novej adresy.\n\nAk ste to neboli vy, hneď si zmeňte heslo a dajte vedieť správcovi.', NULL, 2000, 'Ide na STARÚ adresu; zámerne bez novej adresy a bez odkazu'
      UNION ALL SELECT 'email.dvojfaktor_vypnuty.predmet', 'email_predmet', 'Dvojfaktorové overenie bolo vypnuté', NULL, 150, 'Upozornenie po vypnutí'
      UNION ALL SELECT 'email.dvojfaktor_vypnuty.telo', 'email_telo', 'Dobrý deň,\n\nna vašom účte bolo práve vypnuté dvojfaktorové overenie.\n\nAk ste to neboli vy, hneď si zmeňte heslo, overenie znova zapnite a dajte vedieť správcovi.', NULL, 2000, 'Telo upozornenia; zámerne bez odkazu'
    ) v
   WHERE k.kod = 'pouzivatelia';
