-- HRAME_STOLOVE_HRY – krok 4: procedúry pre pouzivatelia
-- Aktualizované: 21. 12. 2026 (AFCSEF-PC)
-- STAV: NÁVRH, NESCHVÁLENÉ, NESPUSTENÉ. Navrhuje sa po jednej; zatiaľ len sp_pouzivatelia_pridaj.
-- Každý CREATE PROCEDURE sa spúšťa ako jeden príkaz (cez PDO bez DELIMITER).
-- Hash hesla vytvára PHP (password_hash); procedúra heslo nikdy nevidí.

CREATE PROCEDURE sp_pouzivatelia_pridaj (
  IN  p_prihlasovacie_meno VARCHAR(50),
  IN  p_email              VARCHAR(190),
  IN  p_heslo_hash         VARCHAR(255),
  IN  p_zobrazene_meno     VARCHAR(80),
  OUT p_id                 INT UNSIGNED
)
BEGIN
  DECLARE EXIT HANDLER FOR 1062
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'POUZIVATEL_EXISTUJE';

  IF p_prihlasovacie_meno IS NULL OR CHAR_LENGTH(TRIM(p_prihlasovacie_meno)) < 3 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNE_MENO';
  END IF;
  IF p_email IS NULL OR p_email NOT LIKE '_%@_%._%' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNY_EMAIL';
  END IF;
  IF p_heslo_hash IS NULL OR CHAR_LENGTH(p_heslo_hash) < 20 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNY_HASH';
  END IF;

  INSERT INTO pouzivatelia (prihlasovacie_meno, email, heslo_hash, zobrazene_meno)
  VALUES (TRIM(p_prihlasovacie_meno), LOWER(TRIM(p_email)), p_heslo_hash, NULLIF(TRIM(p_zobrazene_meno), ''));

  SET p_id = LAST_INSERT_ID();
END;

-- NÁVRH 2 (neschválené): výbery
CREATE PROCEDURE sp_pouzivatelia_vyber_podla_id (
  IN p_id INT UNSIGNED
)
BEGIN
  SELECT id, prihlasovacie_meno, email, email_overeny_o, zobrazene_meno, aktivny,
         dvojfaktor_zapnuty, zamknuty_do, posledne_prihlasenie, vytvorene, upravene
  FROM pouzivatelia
  WHERE id = p_id;
END;

CREATE PROCEDURE sp_pouzivatelia_vyber_podla_mena (
  IN p_prihlasenie VARCHAR(190)
)
BEGIN
  SELECT id, prihlasovacie_meno, email, email_overeny_o, heslo_hash, aktivny,
         dvojfaktor_zapnuty, dvojfaktor_tajomstvo, neuspesne_prihlasenia, zamknuty_do
  FROM pouzivatelia
  WHERE prihlasovacie_meno = TRIM(p_prihlasenie) OR email = LOWER(TRIM(p_prihlasenie))
  LIMIT 1;
END;

-- NÁVRH 3 (neschválené): ochrana proti hádaniu hesla
CREATE PROCEDURE sp_pouzivatelia_prihlasenie_zlyhalo (
  IN p_id        INT UNSIGNED,
  IN p_ip_hash   CHAR(64),
  IN p_meno_hash CHAR(64)
)
BEGIN
  INSERT INTO prihlasovacie_pokusy (ip_hash, meno_hash, uspesny) VALUES (p_ip_hash, p_meno_hash, 0);
  IF p_id IS NOT NULL THEN
    -- v MariaDB sa SET vyhodnocuje zľava doprava, počítadlo je už zvýšené
    UPDATE pouzivatelia
       SET neuspesne_prihlasenia = neuspesne_prihlasenia + 1,
           zamknuty_do = IF(neuspesne_prihlasenia % 5 = 0,
                            NOW() + INTERVAL LEAST(1440, 15 * POW(2, neuspesne_prihlasenia DIV 5 - 1)) MINUTE,
                            zamknuty_do)
     WHERE id = p_id;
    SELECT neuspesne_prihlasenia, zamknuty_do FROM pouzivatelia WHERE id = p_id;
  END IF;
END;

CREATE PROCEDURE sp_pouzivatelia_prihlasenie_ok (
  IN p_id        INT UNSIGNED,
  IN p_ip_hash   CHAR(64),
  IN p_meno_hash CHAR(64)
)
BEGIN
  UPDATE pouzivatelia
     SET neuspesne_prihlasenia = 0, zamknuty_do = NULL, posledne_prihlasenie = NOW()
   WHERE id = p_id;
  INSERT INTO prihlasovacie_pokusy (ip_hash, meno_hash, uspesny) VALUES (p_ip_hash, p_meno_hash, 1);
END;

CREATE PROCEDURE sp_prihlasovacie_pokusy_vycisti ()
BEGIN
  DELETE FROM prihlasovacie_pokusy WHERE cas < NOW() - INTERVAL 30 DAY;
  SELECT ROW_COUNT() AS zmazanych;
END;

-- NÁVRH 4 (neschválené)
CREATE PROCEDURE sp_prihlasovacie_pokusy_pocet_ip (
  IN p_ip_hash CHAR(64),
  IN p_minut   SMALLINT UNSIGNED
)
BEGIN
  SELECT COUNT(*) AS pokusov
    FROM prihlasovacie_pokusy
   WHERE ip_hash = p_ip_hash AND uspesny = 0
     AND cas >= NOW() - INTERVAL p_minut MINUTE;
END;

CREATE PROCEDURE sp_pouzivatelia_deaktivuj (
  IN p_id INT UNSIGNED
)
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pouzivatelia WHERE id = p_id) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'POUZIVATEL_NEEXISTUJE';
  END IF;
  UPDATE pouzivatelia SET aktivny = 0 WHERE id = p_id;
END;
