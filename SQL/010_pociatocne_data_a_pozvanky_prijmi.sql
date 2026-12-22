-- HRAME_STOLOVE_HRY – krok 10: počiatočné dáta, prvý admin, registrácia z pozvánky
-- Aktualizované: 22. 12. 2026 (AFCSEF-PC) – NÁVRH, NESCHVÁLENÉ, NESPUSTENÉ
-- Dáta (INSERT) sa tiež spúšťajú až po výslovnom schválení; heslá a mená konkrétnych ľudí tu nie sú.

-- A. Počiatočné dáta
INSERT INTO komponenty (kod, nazov, popis)
VALUES ('pouzivatelia', 'Používatelia', 'Prihlásenie a správa používateľov');

INSERT INTO prava (id_komponenty, kod, nazov, popis)
SELECT k.id, v.kod, v.nazov, v.popis
  FROM komponenty k
  JOIN (SELECT 'pouzivatelia.zobrazit'    AS kod, 'Zobraziť používateľov' AS nazov, 'Zoznam a údaje používateľov' AS popis
        UNION ALL SELECT 'pouzivatelia.spravovat',   'Spravovať používateľov', 'Pridať a meniť údaje používateľov'
        UNION ALL SELECT 'pouzivatelia.pozyvat',     'Pozývať používateľov', 'Posielať pozvánky emailom'
        UNION ALL SELECT 'pouzivatelia.deaktivovat', 'Deaktivovať používateľov', 'Len admin'
        UNION ALL SELECT 'pouzivatelia.gdpr',        'GDPR (anonymizácia, export)', 'Len admin') v
 WHERE k.kod = 'pouzivatelia';

INSERT INTO role (kod, nazov, popis, systemova)
VALUES ('admin', 'Administrátor', 'Plný prístup ku komponentu používatelia', 1),
       ('pouzivatel', 'Používateľ', 'Bežný prihlásený používateľ bez správcovských práv', 1);

INSERT INTO role_prava (id_role, id_prava)
SELECT r.id, p.id FROM role r JOIN prava p ON p.kod LIKE 'pouzivatelia.%' WHERE r.kod = 'admin';

-- B. Prvý admin: použiteľné len raz, keď v tabuľke nie je žiadny používateľ. Heslo zadá Martin pri inštalácii (v kóde sa len zhashuje).
CREATE PROCEDURE sp_instalacia_prvy_admin (
  IN  p_prihlasovacie_meno VARCHAR(50),
  IN  p_email              VARCHAR(190),
  IN  p_heslo_hash         VARCHAR(255),
  OUT p_id                 INT UNSIGNED
)
BEGIN
  IF EXISTS (SELECT 1 FROM pouzivatelia) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRISTUP_ZAMIETNUTY';
  END IF;
  IF p_prihlasovacie_meno IS NULL OR NOT (TRIM(p_prihlasovacie_meno) REGEXP '^[A-Za-z0-9._-]{3,50}$') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNE_MENO';
  END IF;
  IF p_email IS NULL OR p_email NOT LIKE '_%@_%._%' OR CHAR_LENGTH(p_email) > 190 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNY_EMAIL';
  END IF;
  IF p_heslo_hash IS NULL OR NOT (p_heslo_hash REGEXP '^\\$(argon2id\\$|2y\\$)') OR CHAR_LENGTH(p_heslo_hash) < 50 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNY_HASH';
  END IF;
  INSERT INTO pouzivatelia (prihlasovacie_meno, email, email_overeny_o, heslo_hash)
  VALUES (TRIM(p_prihlasovacie_meno), LOWER(TRIM(p_email)), NOW(), p_heslo_hash);
  SET p_id = LAST_INSERT_ID();
  INSERT INTO pouzivatelia_role (id_pouzivatelia, id_role) SELECT p_id, id FROM role WHERE kod = 'admin';
  INSERT INTO audit_zmien (id_pouzivatelia_konajuci, akcia, objekt, id_objektu, zmeny, uspesne)
  VALUES (p_id, 'instalacia.prvy_admin', 'pouzivatelia', p_id, 'novy zaznam', 1);
END;

-- C. Registrácia z pozvánky. Volať v transakcii PDO (commit až po úspechu). Jednotná chyba POZVANKA_NEPLATNA
-- pre neexistujúcu, použitú, zrušenú aj expirovanú pozvánku.
CREATE PROCEDURE sp_pozvanky_prijmi (
  IN  p_token_hash         CHAR(64),
  IN  p_prihlasovacie_meno VARCHAR(50),
  IN  p_heslo_hash         VARCHAR(255),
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
  IF p_token_hash IS NULL OR NOT (p_token_hash REGEXP '^[0-9a-f]{64}$') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'POZVANKA_NEPLATNA';
  END IF;
  IF p_prihlasovacie_meno IS NULL OR NOT (TRIM(p_prihlasovacie_meno) REGEXP '^[A-Za-z0-9._-]{3,50}$') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNE_MENO';
  END IF;
  IF p_heslo_hash IS NULL OR NOT (p_heslo_hash REGEXP '^\\$(argon2id\\$|2y\\$)') OR CHAR_LENGTH(p_heslo_hash) < 50 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNY_HASH';
  END IF;

  -- pozvánku zamkneme a ihneď vezmeme ako použitú (nedá sa použiť dvakrát)
  SELECT id, email, meno_pozvaneho INTO v_pozvanka, v_email, v_meno
    FROM pozvanky
   WHERE token_hash = p_token_hash AND stav = 'odoslana' AND platne_do > NOW()
   LIMIT 1 FOR UPDATE;
  IF v_pozvanka IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'POZVANKA_NEPLATNA';
  END IF;

  INSERT INTO pouzivatelia (prihlasovacie_meno, email, email_overeny_o, heslo_hash, zobrazene_meno)
  VALUES (TRIM(p_prihlasovacie_meno), LOWER(TRIM(v_email)), NOW(), p_heslo_hash, NULLIF(TRIM(v_meno), ''));
  SET p_id = LAST_INSERT_ID();

  INSERT INTO pouzivatelia_role (id_pouzivatelia, id_role) SELECT p_id, id FROM role WHERE kod = 'pouzivatel';
  UPDATE pozvanky SET stav = 'prijata', id_pouzivatelia_pozvany = p_id WHERE id = v_pozvanka;

  INSERT INTO audit_zmien (id_pouzivatelia_konajuci, akcia, objekt, id_objektu, zmeny, uspesne)
  VALUES (p_id, 'pozvanky.prijmi', 'pozvanky', v_pozvanka, 'registracia z pozvanky', 1);
END;
