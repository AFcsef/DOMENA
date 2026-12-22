-- HRAME_STOLOVE_HRY – krok 7 (prepracované): audit, kontrola práv, zoznam, zmen, deaktivuj
-- Aktualizované: 21. 12. 2026 (AFCSEF-PC) – NÁVRH, NESCHVÁLENÉ, NESPUSTENÉ
-- Bezpečnostné prvky: predvolene zakázané (kontrola práva v databáze), audit zmien bez citlivých hodnôt,
-- jednotné chybové kódy, bez citlivých údajov vo výstupe, obmedzenie počtu riadkov, validácia znakov a dĺžok.

-- 1. Tabuľka auditu (len pridávanie; aplikačný účet má len EXECUTE, takže ju priamo nezmení ani nezmaže)
CREATE TABLE audit_zmien (
  id                       BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  id_pouzivatelia_konajuci INT UNSIGNED NULL DEFAULT NULL,
  akcia                    VARCHAR(60)  NOT NULL,
  objekt                   VARCHAR(40)  NOT NULL,
  id_objektu               BIGINT UNSIGNED NULL DEFAULT NULL,
  zmeny                    VARCHAR(500) NULL DEFAULT NULL,
  uspesne                  TINYINT(1)   NOT NULL,
  cas                      DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY ix_audit_objekt (objekt, id_objektu),
  KEY ix_audit_konajuci (id_pouzivatelia_konajuci, cas),
  KEY ix_audit_cas (cas),
  CONSTRAINT fk_audit_konajuci FOREIGN KEY (id_pouzivatelia_konajuci) REFERENCES pouzivatelia (id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 2. Kontrola práva: 1 = má, 0 = nemá (neaktívny alebo neexistujúci používateľ nemá nikdy; rovnaká logika ako efektívne práva)
CREATE FUNCTION fn_ma_pravo (p_id INT UNSIGNED, p_kod VARCHAR(80))
RETURNS TINYINT(1)
READS SQL DATA
BEGIN
  RETURN EXISTS (
    SELECT 1
      FROM prava p
      JOIN komponenty k ON k.id = p.id_komponenty AND k.aktivny = 1
     WHERE p.kod = p_kod
       AND EXISTS (SELECT 1 FROM pouzivatelia u WHERE u.id = p_id AND u.aktivny = 1)
       AND (
         p.id IN (
           SELECT rp.id_prava
             FROM pouzivatelia_role ur
             JOIN role r        ON r.id = ur.id_role AND r.aktivna = 1
             JOIN role_prava rp ON rp.id_role = r.id
            WHERE ur.id_pouzivatelia = p_id
              AND (ur.platne_od IS NULL OR ur.platne_od <= NOW())
              AND (ur.platne_do IS NULL OR ur.platne_do >  NOW())
         )
         OR p.id IN (
           SELECT up.id_prava FROM pouzivatelia_prava up
            WHERE up.id_pouzivatelia = p_id AND up.povolene = 1
              AND (up.platne_od IS NULL OR up.platne_od <= NOW())
              AND (up.platne_do IS NULL OR up.platne_do >  NOW())
         )
       )
       AND p.id NOT IN (
         SELECT up.id_prava FROM pouzivatelia_prava up
          WHERE up.id_pouzivatelia = p_id AND up.povolene = 0
            AND (up.platne_od IS NULL OR up.platne_od <= NOW())
            AND (up.platne_do IS NULL OR up.platne_do >  NOW())
       )
  );
END;

-- 3. Zoznam: vyžaduje právo pouzivatelia.zobrazit
CREATE PROCEDURE sp_pouzivatelia_zoznam (
  IN p_id_konajuci INT UNSIGNED,
  IN p_hladaj      VARCHAR(100),
  IN p_aktivny     TINYINT,
  IN p_strana      INT UNSIGNED,
  IN p_na_stranu   SMALLINT UNSIGNED
)
BEGIN
  DECLARE v_na_stranu SMALLINT UNSIGNED DEFAULT LEAST(GREATEST(IFNULL(p_na_stranu, 20), 1), 100);
  DECLARE v_posun     INT UNSIGNED DEFAULT (LEAST(GREATEST(IFNULL(p_strana, 1), 1), 100000) - 1) * v_na_stranu;
  DECLARE v_vzor      VARCHAR(210) DEFAULT NULL;

  IF fn_ma_pravo(p_id_konajuci, 'pouzivatelia.zobrazit') = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRISTUP_ZAMIETNUTY';
  END IF;

  IF p_hladaj IS NOT NULL AND TRIM(p_hladaj) <> '' THEN
    SET v_vzor = CONCAT('%',
      REPLACE(REPLACE(REPLACE(TRIM(p_hladaj), '\\', '\\\\'), '%', '\\%'), '_', '\\_'), '%');
  END IF;

  SELECT id, prihlasovacie_meno, email, email_overeny_o, zobrazene_meno, aktivny,
         dvojfaktor_zapnuty, zamknuty_do, posledne_prihlasenie, vytvorene,
         COUNT(*) OVER () AS celkom
    FROM pouzivatelia
   WHERE (v_vzor IS NULL OR prihlasovacie_meno LIKE v_vzor OR email LIKE v_vzor OR zobrazene_meno LIKE v_vzor)
     AND (p_aktivny IS NULL OR aktivny = p_aktivny)
   ORDER BY prihlasovacie_meno
   LIMIT v_na_stranu OFFSET v_posun;
END;

-- 4. Zmena: vyžaduje právo pouzivatelia.spravovat; audit (aj zamietnutých pokusov), bez hodnôt v audite
CREATE PROCEDURE sp_pouzivatelia_zmen (
  IN p_id_konajuci        INT UNSIGNED,
  IN p_id                 INT UNSIGNED,
  IN p_prihlasovacie_meno VARCHAR(50),
  IN p_email              VARCHAR(190),
  IN p_zobrazene_meno     VARCHAR(80),
  IN p_aktivny            TINYINT
)
BEGIN
  DECLARE v_zmeny VARCHAR(500) DEFAULT '';

  DECLARE EXIT HANDLER FOR 1062
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'POUZIVATEL_EXISTUJE';

  IF fn_ma_pravo(p_id_konajuci, 'pouzivatelia.spravovat') = 0 THEN
    INSERT INTO audit_zmien (id_pouzivatelia_konajuci, akcia, objekt, id_objektu, uspesne)
    VALUES (NULL, 'pouzivatelia.zmen', 'pouzivatelia', p_id, 0);
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRISTUP_ZAMIETNUTY';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pouzivatelia WHERE id = p_id) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'POUZIVATEL_NEEXISTUJE';
  END IF;
  IF p_prihlasovacie_meno IS NOT NULL
     AND NOT (TRIM(p_prihlasovacie_meno) REGEXP '^[A-Za-z0-9._-]{3,50}$') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNE_MENO';
  END IF;
  IF p_email IS NOT NULL AND (p_email NOT LIKE '_%@_%._%' OR CHAR_LENGTH(p_email) > 190) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNY_EMAIL';
  END IF;
  IF p_aktivny IS NOT NULL AND p_aktivny NOT IN (0, 1) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  -- zákaz zablokovať sám seba
  IF p_aktivny = 0 AND p_id = p_id_konajuci THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;

  IF p_prihlasovacie_meno IS NOT NULL THEN SET v_zmeny = CONCAT(v_zmeny, 'prihlasovacie_meno,'); END IF;
  IF p_email              IS NOT NULL THEN SET v_zmeny = CONCAT(v_zmeny, 'email,'); END IF;
  IF p_zobrazene_meno     IS NOT NULL THEN SET v_zmeny = CONCAT(v_zmeny, 'zobrazene_meno,'); END IF;
  IF p_aktivny            IS NOT NULL THEN SET v_zmeny = CONCAT(v_zmeny, 'aktivny,'); END IF;

  UPDATE pouzivatelia
     SET prihlasovacie_meno = COALESCE(TRIM(p_prihlasovacie_meno), prihlasovacie_meno),
         email_overeny_o    = IF(p_email IS NOT NULL AND LOWER(TRIM(p_email)) <> email, NULL, email_overeny_o),
         email              = COALESCE(LOWER(TRIM(p_email)), email),
         zobrazene_meno     = IF(p_zobrazene_meno IS NULL, zobrazene_meno, NULLIF(TRIM(p_zobrazene_meno), '')),
         aktivny            = COALESCE(p_aktivny, aktivny)
   WHERE id = p_id;

  INSERT INTO audit_zmien (id_pouzivatelia_konajuci, akcia, objekt, id_objektu, zmeny, uspesne)
  VALUES (p_id_konajuci, 'pouzivatelia.zmen', 'pouzivatelia', p_id, TRIM(TRAILING ',' FROM v_zmeny), 1);
END;

-- 5. Deaktivácia len pre admina (právo pouzivatelia.deaktivovat, nie spravovat). Nahradenie už vytvorenej sp_pouzivatelia_deaktivuj (po schválení najprv DROP PROCEDURE sp_pouzivatelia_deaktivuj)
CREATE PROCEDURE sp_pouzivatelia_deaktivuj (
  IN p_id_konajuci INT UNSIGNED,
  IN p_id          INT UNSIGNED
)
BEGIN
  IF fn_ma_pravo(p_id_konajuci, 'pouzivatelia.deaktivovat') = 0 THEN
    INSERT INTO audit_zmien (id_pouzivatelia_konajuci, akcia, objekt, id_objektu, uspesne)
    VALUES (NULL, 'pouzivatelia.deaktivuj', 'pouzivatelia', p_id, 0);
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRISTUP_ZAMIETNUTY';
  END IF;
  IF p_id = p_id_konajuci THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pouzivatelia WHERE id = p_id) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'POUZIVATEL_NEEXISTUJE';
  END IF;
  UPDATE pouzivatelia SET aktivny = 0 WHERE id = p_id;
  INSERT INTO audit_zmien (id_pouzivatelia_konajuci, akcia, objekt, id_objektu, zmeny, uspesne)
  VALUES (p_id_konajuci, 'pouzivatelia.deaktivuj', 'pouzivatelia', p_id, 'aktivny', 1);
END;

