-- HRAME_STOLOVE_HRY – krok 8: prepracovanie už vytvorených procedúr podľa štandardu procedúr
-- Aktualizované: 22. 12. 2026 (AFCSEF-PC) – NÁVRH, NESCHVÁLENÉ, NESPUSTENÉ
-- Závisí od 007 (audit_zmien, fn_ma_pravo). Po schválení: záloha, DROP PROCEDURE pôvodnej, CREATE novej, test.
-- Výnimky z kontroly konajúceho (prihlásenie): prihlasenie_zlyhalo, prihlasenie_ok, vyber_podla_mena, pocet_ip.

-- SKUPINA A: správa používateľov

-- pridaj: vyžaduje právo pouzivatelia.spravovat; registráciu z pozvánky bude robiť samostatná procedúra
CREATE PROCEDURE sp_pouzivatelia_pridaj (
  IN  p_id_konajuci        INT UNSIGNED,
  IN  p_prihlasovacie_meno VARCHAR(50),
  IN  p_email              VARCHAR(190),
  IN  p_heslo_hash         VARCHAR(255),
  IN  p_zobrazene_meno     VARCHAR(80),
  OUT p_id                 INT UNSIGNED
)
BEGIN
  DECLARE EXIT HANDLER FOR 1062
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'POUZIVATEL_EXISTUJE';

  IF fn_ma_pravo(p_id_konajuci, 'pouzivatelia.spravovat') = 0 THEN
    INSERT INTO audit_zmien (id_pouzivatelia_konajuci, akcia, objekt, uspesne)
    VALUES (NULL, 'pouzivatelia.pridaj', 'pouzivatelia', 0);
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRISTUP_ZAMIETNUTY';
  END IF;
  IF p_prihlasovacie_meno IS NULL OR NOT (TRIM(p_prihlasovacie_meno) REGEXP '^[A-Za-z0-9._-]{3,50}$') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNE_MENO';
  END IF;
  IF p_email IS NULL OR p_email NOT LIKE '_%@_%._%' OR CHAR_LENGTH(p_email) > 190 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNY_EMAIL';
  END IF;
  -- len hash vo formáte Argon2id alebo bcrypt, nikdy čistý text
  IF p_heslo_hash IS NULL OR NOT (p_heslo_hash REGEXP '^\\$(argon2id\\$|2y\\$)') OR CHAR_LENGTH(p_heslo_hash) < 50 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNY_HASH';
  END IF;

  INSERT INTO pouzivatelia (prihlasovacie_meno, email, heslo_hash, zobrazene_meno)
  VALUES (TRIM(p_prihlasovacie_meno), LOWER(TRIM(p_email)), p_heslo_hash, NULLIF(TRIM(p_zobrazene_meno), ''));
  SET p_id = LAST_INSERT_ID();

  INSERT INTO audit_zmien (id_pouzivatelia_konajuci, akcia, objekt, id_objektu, zmeny, uspesne)
  VALUES (p_id_konajuci, 'pouzivatelia.pridaj', 'pouzivatelia', p_id, 'novy zaznam', 1);
END;

-- vyber_podla_id: vlastné údaje alebo právo pouzivatelia.zobrazit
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
         dvojfaktor_zapnuty, zamknuty_do, posledne_prihlasenie, vytvorene, upravene
    FROM pouzivatelia WHERE id = p_id;
END;

-- efektivne_prava: vlastné práva alebo právo pouzivatelia.zobrazit
CREATE PROCEDURE sp_pouzivatelia_efektivne_prava (
  IN p_id_konajuci INT UNSIGNED,
  IN p_id          INT UNSIGNED
)
BEGIN
  IF p_id_konajuci IS NULL OR p_id IS NULL
     OR (p_id_konajuci <> p_id AND fn_ma_pravo(p_id_konajuci, 'pouzivatelia.zobrazit') = 0)
     OR NOT EXISTS (SELECT 1 FROM pouzivatelia WHERE id = p_id_konajuci AND aktivny = 1) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRISTUP_ZAMIETNUTY';
  END IF;
  SELECT p.kod
    FROM prava p
    JOIN komponenty k ON k.id = p.id_komponenty AND k.aktivny = 1
   WHERE fn_ma_pravo(p_id, p.kod) = 1
   ORDER BY p.kod;
END;

-- vyčistenie starých pokusov: údržba, právo pouzivatelia.spravovat, zapíše audit s počtom (len číslo)
CREATE PROCEDURE sp_prihlasovacie_pokusy_vycisti (
  IN p_id_konajuci INT UNSIGNED
)
BEGIN
  DECLARE v_pocet INT UNSIGNED DEFAULT 0;
  IF fn_ma_pravo(p_id_konajuci, 'pouzivatelia.spravovat') = 0 THEN
    INSERT INTO audit_zmien (id_pouzivatelia_konajuci, akcia, objekt, uspesne)
    VALUES (NULL, 'prihlasovacie_pokusy.vycisti', 'prihlasovacie_pokusy', 0);
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRISTUP_ZAMIETNUTY';
  END IF;
  DELETE FROM prihlasovacie_pokusy WHERE cas < NOW() - INTERVAL 30 DAY;
  SET v_pocet = ROW_COUNT();
  INSERT INTO audit_zmien (id_pouzivatelia_konajuci, akcia, objekt, zmeny, uspesne)
  VALUES (p_id_konajuci, 'prihlasovacie_pokusy.vycisti', 'prihlasovacie_pokusy', CONCAT('zmazanych: ', v_pocet), 1);
  SELECT v_pocet AS zmazanych;
END;

-- SKUPINA B: prihlásenie (bez konajúceho, ale prísna validácia a obrana do hĺbky)

-- vyber_podla_mena: jediná procedúra, ktorá vracia hash; len na prihlásenie, max. 1 riadok
CREATE PROCEDURE sp_pouzivatelia_vyber_podla_mena (
  IN p_prihlasenie VARCHAR(190)
)
BEGIN
  IF p_prihlasenie IS NULL OR CHAR_LENGTH(TRIM(p_prihlasenie)) < 3 THEN
    SELECT NULL AS id LIMIT 0;
  ELSE
    SELECT id, prihlasovacie_meno, email, email_overeny_o, heslo_hash, aktivny,
           dvojfaktor_zapnuty, dvojfaktor_tajomstvo, neuspesne_prihlasenia, zamknuty_do
      FROM pouzivatelia
     WHERE prihlasovacie_meno = TRIM(p_prihlasenie) OR email = LOWER(TRIM(p_prihlasenie))
     LIMIT 1;
  END IF;
END;

-- prihlasenie_zlyhalo: validácia hashov; audit len pri zamknutí účtu
CREATE PROCEDURE sp_pouzivatelia_prihlasenie_zlyhalo (
  IN p_id        INT UNSIGNED,
  IN p_ip_hash   CHAR(64),
  IN p_meno_hash CHAR(64)
)
BEGIN
  DECLARE v_pred SMALLINT UNSIGNED DEFAULT 0;
  DECLARE v_po   SMALLINT UNSIGNED DEFAULT 0;

  IF p_ip_hash IS NULL OR NOT (p_ip_hash REGEXP '^[0-9a-f]{64}$')
     OR (p_meno_hash IS NOT NULL AND NOT (p_meno_hash REGEXP '^[0-9a-f]{64}$')) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;

  INSERT INTO prihlasovacie_pokusy (ip_hash, meno_hash, uspesny) VALUES (p_ip_hash, p_meno_hash, 0);

  IF p_id IS NOT NULL THEN
    UPDATE pouzivatelia
       SET neuspesne_prihlasenia = neuspesne_prihlasenia + 1,
           zamknuty_do = IF(neuspesne_prihlasenia % 5 = 0,
                            NOW() + INTERVAL LEAST(1440, 15 * POW(2, neuspesne_prihlasenia DIV 5 - 1)) MINUTE,
                            zamknuty_do)
     WHERE id = p_id;
    SELECT neuspesne_prihlasenia INTO v_po FROM pouzivatelia WHERE id = p_id;
    IF v_po > 0 AND v_po % 5 = 0 THEN
      INSERT INTO audit_zmien (id_pouzivatelia_konajuci, akcia, objekt, id_objektu, zmeny, uspesne)
      VALUES (NULL, 'pouzivatelia.zamknutie', 'pouzivatelia', p_id, CONCAT('pokusov: ', v_po), 1);
    END IF;
    SELECT neuspesne_prihlasenia, zamknuty_do FROM pouzivatelia WHERE id = p_id;
  END IF;
END;

-- prihlasenie_ok: obrana do hĺbky, nepustí zamknutý ani neaktívny účet, aj keby PHP zlyhalo
CREATE PROCEDURE sp_pouzivatelia_prihlasenie_ok (
  IN p_id        INT UNSIGNED,
  IN p_ip_hash   CHAR(64),
  IN p_meno_hash CHAR(64)
)
BEGIN
  IF p_ip_hash IS NULL OR NOT (p_ip_hash REGEXP '^[0-9a-f]{64}$')
     OR (p_meno_hash IS NOT NULL AND NOT (p_meno_hash REGEXP '^[0-9a-f]{64}$')) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pouzivatelia
                  WHERE id = p_id AND aktivny = 1 AND (zamknuty_do IS NULL OR zamknuty_do <= NOW())) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRISTUP_ZAMIETNUTY';
  END IF;
  UPDATE pouzivatelia
     SET neuspesne_prihlasenia = 0, zamknuty_do = NULL, posledne_prihlasenie = NOW()
   WHERE id = p_id;
  INSERT INTO prihlasovacie_pokusy (ip_hash, meno_hash, uspesny) VALUES (p_ip_hash, p_meno_hash, 1);
END;

-- pocet_ip: validácia hashu a rozsahu minút
CREATE PROCEDURE sp_prihlasovacie_pokusy_pocet_ip (
  IN p_ip_hash CHAR(64),
  IN p_minut   SMALLINT UNSIGNED
)
BEGIN
  IF p_ip_hash IS NULL OR NOT (p_ip_hash REGEXP '^[0-9a-f]{64}$')
     OR p_minut IS NULL OR p_minut < 1 OR p_minut > 1440 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  SELECT COUNT(*) AS pokusov FROM prihlasovacie_pokusy
   WHERE ip_hash = p_ip_hash AND uspesny = 0
     AND cas >= NOW() - INTERVAL p_minut MINUTE;
END;
