-- HRAME_STOLOVE_HRY – krok 020 (NÁVRH, NESPÚŠŤAŤ bez schválenia): kontrola, či e-mail a prihlasovacie meno (nick) už existujú
-- Aktualizované: 22. 12. 2026 (AFCSEF-PC)
-- ZÁVISÍ OD: 018, 019.
--
-- A) sp_registracia_over: povie, či je meno voľné a či už existuje účet s e-mailom z pozvánky. Odpovie LEN držiteľovi platnej pozvánky,
--    takže cudzí človek ani robot nemôže zisťovať, kto má na webe účet. Nič nemení.
-- B) sp_pozvanky_vytvor: pribudol jediný blok – kto má právo `pouzivatelia.zobrazit`, dostane presný dôvod EMAIL_EXISTUJE.
--    Ostatní naďalej len všeobecné POZVANKA_NEMOZNA. Zvyšok procedúry je rovnaký ako v 018.
-- C) 3 texty.
-- Meno sa kontroluje po odoslaní formulára, ostatné údaje (okrem hesla) ostanú vyplnené.
-- Registrácia bez pozvánky (do budúcna, zapne ju správca) tu ešte nie je; bude mať vlastnú procedúru s neutrálnymi odpoveďami.

-- ===== A) kontrola pri registrácii =====
DROP PROCEDURE IF EXISTS sp_registracia_over;
CREATE PROCEDURE sp_registracia_over (
  IN p_token_hash         CHAR(64),
  IN p_prihlasovacie_meno VARCHAR(50)
)
BEGIN
  DECLARE v_email VARCHAR(190) DEFAULT NULL;
  IF fn_je_hash(p_token_hash) = 1 THEN
    SELECT email INTO v_email FROM pozvanky
     WHERE token_hash = p_token_hash AND stav = 'odoslana' AND platne_do > NOW()
     LIMIT 1;
  END IF;
  IF v_email IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'POZVANKA_NEPLATNA';
  END IF;
  IF p_prihlasovacie_meno IS NULL OR NOT (TRIM(p_prihlasovacie_meno) REGEXP '^[A-Za-z0-9._-]{3,50}$') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNE_MENO';
  END IF;
  SELECT NOT EXISTS (SELECT 1 FROM pouzivatelia WHERE prihlasovacie_meno = TRIM(p_prihlasovacie_meno)) AS meno_volne,
         NOT EXISTS (SELECT 1 FROM pouzivatelia WHERE email = v_email) AS email_volny;
END;

-- ===== B) presný dôvod pre správcu =====
DROP PROCEDURE IF EXISTS sp_pozvanky_vytvor;
CREATE PROCEDURE sp_pozvanky_vytvor (
  IN  p_id_konajuci INT UNSIGNED,
  IN  p_email       VARCHAR(190),
  IN  p_meno        VARCHAR(80),
  IN  p_token_hash  CHAR(64),
  OUT p_id          INT UNSIGNED
)
BEGIN
  DECLARE v_email VARCHAR(190) DEFAULT LOWER(TRIM(p_email));
  DECLARE v_meno  VARCHAR(80)  DEFAULT NULLIF(TRIM(p_meno), '');
  DECLARE v_zamok INT UNSIGNED;
  DECLARE v_pocet INT DEFAULT 0;

  CALL sp_pozvanky_over_pravo(p_id_konajuci, 'pozvanky.vytvor', NULL, 0);
  IF @@in_transaction = 0 OR fn_je_hash(p_token_hash) = 0
     OR (v_meno IS NOT NULL AND v_meno REGEXP '[[:cntrl:]]') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  IF v_email IS NULL OR v_email NOT LIKE '_%@_%._%' OR v_email REGEXP '[[:space:][:cntrl:]]' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNY_EMAIL';
  END IF;

  -- zámok pozývajúceho: dve súčasné požiadavky neobídu denný limit
  SELECT id INTO v_zamok FROM pouzivatelia WHERE id = p_id_konajuci FOR UPDATE;
  SELECT COUNT(*) INTO v_pocet FROM pozvanky
   WHERE id_pouzivatelia_pozval = p_id_konajuci AND vytvorene > NOW() - INTERVAL 24 HOUR;
  IF v_pocet >= fn_nastavenie('pozvanky_limit_den') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'LIMIT_POZVANOK';
  END IF;

  -- kto smie vidieť používateľov, dostane presný dôvod; ostatní len všeobecnú chybu nižšie
  IF fn_ma_pravo(p_id_konajuci, 'pouzivatelia.zobrazit') = 1
     AND EXISTS (SELECT 1 FROM pouzivatelia WHERE email = v_email) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'EMAIL_EXISTUJE';
  END IF;
  IF EXISTS (SELECT 1 FROM pouzivatelia WHERE email = v_email)
     OR (fn_ma_pravo(p_id_konajuci, 'pouzivatelia.spravovat') = 0
         AND EXISTS (SELECT 1 FROM pozvanky WHERE email = v_email AND stav = 'odoslana' AND platne_do > NOW()
                                              AND id_pouzivatelia_pozval <> p_id_konajuci)) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'POZVANKA_NEMOZNA';
  END IF;

  UPDATE pozvanky SET stav = 'zrusena' WHERE email = v_email AND stav = 'odoslana';
  INSERT INTO pozvanky (email, meno_pozvaneho, id_pouzivatelia_pozval, token_hash, platne_do)
  VALUES (v_email, v_meno, p_id_konajuci, p_token_hash, NOW() + INTERVAL fn_nastavenie('pozvanky_platnost_dni') DAY);
  SET p_id = LAST_INSERT_ID();
  CALL sp_audit_zapis(p_id_konajuci, 'pozvanky.vytvor', 'pozvanky', p_id, 'nova pozvanka', 1);
END;

-- ===== C) texty =====
INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, parametre, povinne_parametre, max_dlzka, popis)
  SELECT k.id, v.kluc, v.typ, v.text, v.text, NULL, NULL, 300, v.popis
    FROM komponenty k
    JOIN (
      SELECT 'registracia.chyba_meno_obsadene' AS kluc, 'chyba' AS typ, 'Toto prihlasovacie meno je už obsadené. Zvoľte iné.' AS text, 'Po odoslaní formulára' AS popis
      UNION ALL SELECT 'registracia.chyba_email_existuje', 'chyba', 'Účet s vaším e-mailom už existuje. Prihláste sa.', 'Účet vznikol skôr, ako bola pozvánka použitá'
      UNION ALL SELECT 'pozvanky.chyba_email_existuje', 'chyba', 'Používateľ s týmto e-mailom už existuje.', 'Len pre toho, kto smie vidieť používateľov'
    ) v
   WHERE k.kod = 'pouzivatelia';