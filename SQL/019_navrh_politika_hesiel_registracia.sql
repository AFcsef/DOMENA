-- HRAME_STOLOVE_HRY – krok 019 (NÁVRH, NESPÚŠŤAŤ bez schválenia): politika hesiel podľa najnovších štandardov, náhodné heslo a voľba 2FA pri registrácii
-- Aktualizované: 22. 12. 2026 (AFCSEF-PC)
-- ZÁVISÍ OD: 018. Podklad: NIST SP 800-63B-4, OWASP Authentication / Password Storage Cheat Sheet.
--
-- A) Najkratšie heslo 15 znakov (bolo 14). NIST: 15 znakov, ak je heslo jediný faktor; 2FA je u nás voliteľné, preto platí pre všetkých a nedá sa znížiť pod 15.
--    Platí len pre nové a zmenené heslá, existujúce heslá ostávajú platné.
-- B) Nové nastavenie: kontrola hesla v databáze unikutých hesiel (haveibeenpwned.com). Von ide len prvých 5 znakov odtlačku SHA-1, nikdy heslo, meno ani e-mail.
--    Keď služba neodpovedá, registrácia pokračuje. Správca ju vie vypnúť (0).
-- C) sp_heslo_politika: PHP číta pravidlá hesla z nastavení (doteraz mal dĺžku napevno v kóde). Nevracia nič tajné, preto nepotrebuje právo.
-- D) pouzivatelia.dvojfaktor_ziadany: pri registrácii sa zaškrtne „chcem 2FA“; po prihlásení web otvorí nastavenie 2FA, kým nie je zapnuté.
-- E) sp_pozvanky_prijmi: nový parameter p_chce_2fa, ostatné bez zmeny. sp_pouzivatelia_vyber_podla_id: nový stĺpec dvojfaktor_ziadany na konci.
-- F) 7 textov.

-- ===== A) + B) nastavenia =====
UPDATE nastavenia SET min_hodnota = 15, hodnota = GREATEST(hodnota, 15), predvolena = 15 WHERE kod = 'heslo_min_dlzka';
INSERT INTO nastavenia (kod, hodnota, predvolena, min_hodnota, max_hodnota, jednotka, nazov, popis) VALUES
  ('heslo_kontrola_unikov', 1, 1, 0, 1, 'áno/nie', 'Kontrola uniknutých hesiel', 'Nové heslo sa porovná s databázou uniknutých hesiel (odosiela sa len 5 znakov odtlačku)');

-- ===== C) politika hesiel pre PHP =====
DROP PROCEDURE IF EXISTS sp_heslo_politika;
CREATE PROCEDURE sp_heslo_politika ()
BEGIN
  SELECT fn_nastavenie('heslo_min_dlzka') AS min_dlzka, fn_nastavenie('heslo_kontrola_unikov') AS kontrola_unikov;
END;

-- ===== D) želanie zapnúť 2FA =====
ALTER TABLE pouzivatelia ADD COLUMN dvojfaktor_ziadany TINYINT(1) NOT NULL DEFAULT 0 AFTER dvojfaktor_zapnuty;

-- ===== E) prijatie pozvánky s voľbou 2FA =====
DROP PROCEDURE IF EXISTS sp_pozvanky_prijmi;
CREATE PROCEDURE sp_pozvanky_prijmi (
  IN  p_token_hash         CHAR(64),
  IN  p_prihlasovacie_meno VARCHAR(50),
  IN  p_heslo_hash         VARCHAR(255),
  IN  p_overovaci_hash     CHAR(64),
  IN  p_chce_2fa           TINYINT,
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
  INSERT INTO pouzivatelia (prihlasovacie_meno, email, heslo_hash, zobrazene_meno, dvojfaktor_ziadany)
  VALUES (TRIM(p_prihlasovacie_meno), LOWER(TRIM(v_email)), p_heslo_hash, NULLIF(TRIM(v_meno), ''), IF(p_chce_2fa = 1, 1, 0));
  SET p_id = LAST_INSERT_ID();

  INSERT INTO pouzivatelia_role (id_pouzivatelia, id_role) SELECT p_id, id FROM role WHERE kod = 'pouzivatel';
  UPDATE pozvanky SET stav = 'prijata', id_pouzivatelia_pozvany = p_id WHERE id = v_pozvanka;

  INSERT INTO overovacie_tokeny (id_pouzivatelia, ucel, token_hash, platne_do)
  VALUES (p_id, 'registracia', p_overovaci_hash, NOW() + INTERVAL 24 HOUR);

  CALL sp_audit_zapis(p_id, 'pozvanky.prijmi', 'pozvanky', v_pozvanka, 'registracia z pozvanky, email caka na overenie', 1);
END;

DROP PROCEDURE IF EXISTS sp_pouzivatelia_vyber_podla_id;
CREATE PROCEDURE sp_pouzivatelia_vyber_podla_id (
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
         dvojfaktor_zapnuty, zamknuty_do, posledne_prihlasenie, vytvorene, upravene, dvojfaktor_ziadany
    FROM pouzivatelia WHERE id = p_id;
END;

-- ===== F) texty =====
INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, parametre, povinne_parametre, max_dlzka, popis)
  SELECT k.id, v.kluc, v.typ, v.text, v.text, NULL, NULL, v.max_dlzka, v.popis
    FROM komponenty k
    JOIN (
      SELECT 'heslo.vygenerovat' AS kluc, 'text' AS typ, 'Vygenerovať náhodné heslo' AS text, 100 AS max_dlzka, 'Tlačidlo; heslo vznikne v prehliadači používateľa' AS popis
      UNION ALL SELECT 'heslo.zobrazit', 'text', 'Zobraziť heslo', 100, 'Prepínač zobrazenia hesla'
      UNION ALL SELECT 'heslo.napoveda_vygenerovane', 'text', 'Heslo si hneď uložte do správcu hesiel. Neskôr sa už nedá zobraziť.', 300, 'Zobrazí sa po vygenerovaní hesla'
      UNION ALL SELECT 'heslo.napoveda', 'text', 'Môžete použiť medzery aj diakritiku. Veľké písmená, číslice ani znaky nie sú povinné, dôležitá je dĺžka.', 300, 'Bublina pri poli hesla'
      UNION ALL SELECT 'heslo.chyba_uniknute', 'chyba', 'Toto heslo sa nachádza v databáze uniknutých hesiel. Zvoľte iné.', 300, 'Nález v databáze uniknutých hesiel'
      UNION ALL SELECT 'registracia.chce_2fa', 'text', 'Chcem zapnúť dvojfaktorové overenie (odporúčame)', 100, 'Zaškrtávacie pole'
      UNION ALL SELECT 'registracia.napoveda_2fa', 'text', 'Po prihlásení vás prevedieme nastavením. Budete potrebovať overovaciu aplikáciu v telefóne.', 300, 'Bublina pri voľbe 2FA'
    ) v
   WHERE k.kod = 'pouzivatelia';
