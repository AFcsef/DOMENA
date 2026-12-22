-- HRAME_STOLOVE_HRY – krok 9: GDPR procedúry pre admina
-- Aktualizované: 22. 12. 2026 (AFCSEF-PC) – NÁVRH, NESCHVÁLENÉ, NESPUSTENÉ
-- Právo pouzivatelia.gdpr sa priradí len systémovej role admin. Právne posúdenie je mimo nášho rozsahu.
-- POZNÁMKA: keď vzniknú tabuľky overovacie_tokeny a zalozne_kody, anonymizuj ich musí zmazať záznamy používateľa.

-- ANONYMIZÁCIA (výmaz osobných údajov na žiadosť). Nevratné: vyžaduje potvrdenie p_potvrdenie = 'ANONYMIZUJ'.
CREATE PROCEDURE sp_pouzivatelia_anonymizuj (
  IN p_id_konajuci INT UNSIGNED,
  IN p_id          INT UNSIGNED,
  IN p_potvrdenie  VARCHAR(20)
)
BEGIN
  DECLARE v_email VARCHAR(190);

  IF fn_ma_pravo(p_id_konajuci, 'pouzivatelia.gdpr') = 0 THEN
    INSERT INTO audit_zmien (id_pouzivatelia_konajuci, akcia, objekt, id_objektu, uspesne)
    VALUES (NULL, 'pouzivatelia.anonymizuj', 'pouzivatelia', p_id, 0);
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

  INSERT INTO audit_zmien (id_pouzivatelia_konajuci, akcia, objekt, id_objektu, zmeny, uspesne)
  VALUES (p_id_konajuci, 'pouzivatelia.anonymizuj', 'pouzivatelia', p_id, 'osobne udaje nahradene', 1);
END;

-- EXPORT údajov používateľa (právo na prístup). Viac výsledkov; heslo a tajomstvo 2FA sa nevydávajú.
CREATE PROCEDURE sp_pouzivatelia_export (
  IN p_id_konajuci INT UNSIGNED,
  IN p_id          INT UNSIGNED
)
BEGIN
  IF fn_ma_pravo(p_id_konajuci, 'pouzivatelia.gdpr') = 0 THEN
    INSERT INTO audit_zmien (id_pouzivatelia_konajuci, akcia, objekt, id_objektu, uspesne)
    VALUES (NULL, 'pouzivatelia.export', 'pouzivatelia', p_id, 0);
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

  INSERT INTO audit_zmien (id_pouzivatelia_konajuci, akcia, objekt, id_objektu, zmeny, uspesne)
  VALUES (p_id_konajuci, 'pouzivatelia.export', 'pouzivatelia', p_id, 'export udajov', 1);
END;
