-- 084: „Zostať prihlásený“ (Martin 24. 12.): náhodný token v cookie, v databáze len jeho hash
SET NAMES utf8mb4;

CREATE TABLE trvale_prihlasenia (
  id                INT UNSIGNED NOT NULL AUTO_INCREMENT,
  id_pouzivatelia   INT UNSIGNED NOT NULL,
  token_hash        CHAR(64) NOT NULL,
  predosly_hash     CHAR(64) NULL DEFAULT NULL,
  rotovane_o        DATETIME NULL DEFAULT NULL,
  otlacok           CHAR(64) NOT NULL,          -- zmena hesla alebo dvojfaktora zneplatní prihlásenie
  popis             VARCHAR(80) NULL DEFAULT NULL,
  vytvorene         DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  platne_do         DATETIME NOT NULL,
  posledne_pouzitie DATETIME NULL DEFAULT NULL,
  zrusene_o         DATETIME NULL DEFAULT NULL,
  PRIMARY KEY (id),
  UNIQUE KEY uq_trvale_prihlasenia_token (token_hash),
  KEY ix_trvale_prihlasenia_predosly (predosly_hash),
  KEY ix_trvale_prihlasenia_pouzivatel (id_pouzivatelia),
  CONSTRAINT fk_trvale_prihlasenia_pouzivatel FOREIGN KEY (id_pouzivatelia) REFERENCES pouzivatelia (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

INSERT INTO nastavenia (id_komponenty, kod, hodnota, predvolena, min_hodnota, max_hodnota, jednotka, nazov, popis, citlive)
  SELECT k.id, v.kod, v.hodnota, v.hodnota, 1, v.najviac, 'dni', v.nazov, v.popis, 1
    FROM komponenty k
    JOIN (SELECT 'zostat_prihlaseny_dni' AS kod, 30 AS hodnota, 90 AS najviac, 'Zostať prihlásený – bežný používateľ' AS nazov,
                 'Ako dlho web neodhlási toho, kto pri prihlásení zapol „Zostať prihlásený“' AS popis
          UNION ALL SELECT 'zostat_prihlaseny_dni_admin', 7, 30, 'Zostať prihlásený – administrátor',
                 'To isté pre administrátora (krátke, lebo ide o citlivý účet)') v
   WHERE k.kod = 'nastavenia';

INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, parametre, max_dlzka, popis)
  SELECT t.id_komponenty, 'prihlasenie.zostat', t.typ, 'Zostať prihlásený', 'Zostať prihlásený', NULL, 80, 'Prepínač na prihlásení'
    FROM texty t WHERE t.kluc = 'dvojfaktor.zapamataj';

-- spoločný otlačok účtu a spoločné pravidlo platnosti
CREATE FUNCTION fn_otlacok_uctu (p_id INT UNSIGNED) RETURNS CHAR(64)
READS SQL DATA
BEGIN
  RETURN (SELECT SHA2(CONCAT_WS('|', heslo_hash, IFNULL(dvojfaktor_tajomstvo, ''), dvojfaktor_zapnuty), 256)
            FROM pouzivatelia WHERE id = p_id);
END;

CREATE FUNCTION fn_trvale_platne_do (p_id_zaznamu INT UNSIGNED) RETURNS DATETIME
READS SQL DATA
BEGIN
  DECLARE v_do DATETIME DEFAULT NULL;
  SELECT LEAST(t.platne_do, DATE_ADD(t.vytvorene, INTERVAL IF(fn_je_admin(p.id) = 1,
           fn_nastavenie('zostat_prihlaseny_dni_admin'), fn_nastavenie('zostat_prihlaseny_dni')) DAY))
    INTO v_do
    FROM trvale_prihlasenia t
    JOIN pouzivatelia p ON p.id = t.id_pouzivatelia AND p.aktivny = 1 AND p.email_overeny_o IS NOT NULL
   WHERE t.id = p_id_zaznamu AND t.zrusene_o IS NULL AND t.otlacok = fn_otlacok_uctu(p.id);
  RETURN IF(v_do > NOW(), v_do, NULL);
END;

CREATE PROCEDURE sp_trvale_prihlasenie_pridaj (IN p_id INT UNSIGNED, IN p_token_hash CHAR(64), IN p_popis VARCHAR(80))
BEGIN
  DECLARE v_dni INT;
  DECLARE v_zaznam INT UNSIGNED;
  IF p_id IS NULL OR fn_je_hash(p_token_hash) = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pouzivatelia WHERE id = p_id AND aktivny = 1 AND email_overeny_o IS NOT NULL) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRISTUP_ZAMIETNUTY';
  END IF;
  SET v_dni = fn_nastavenie(IF(fn_je_admin(p_id) = 1, 'zostat_prihlaseny_dni_admin', 'zostat_prihlaseny_dni'));
  DELETE FROM trvale_prihlasenia WHERE id_pouzivatelia = p_id AND (platne_do <= NOW() OR zrusene_o IS NOT NULL);
  INSERT INTO trvale_prihlasenia (id_pouzivatelia, token_hash, otlacok, popis, platne_do)
  VALUES (p_id, p_token_hash, fn_otlacok_uctu(p_id), LEFT(p_popis, 80), DATE_ADD(NOW(), INTERVAL v_dni DAY));
  SET v_zaznam = LAST_INSERT_ID();
  CALL sp_audit_zapis(p_id, 'prihlasenie.zostat', 'pouzivatelia', p_id, NULL, 1);
  SELECT v_zaznam AS id_zaznamu, UNIX_TIMESTAMP(fn_trvale_platne_do(v_zaznam)) AS platne_do;
END;

-- obnoví prihlásenie z tokenu a vymení ho za nový; starý ešte minútu platí pre súbežné požiadavky
CREATE PROCEDURE sp_trvale_prihlasenie_obnov (IN p_token_hash CHAR(64), IN p_novy_hash CHAR(64))
BEGIN
  DECLARE v_zaznam INT UNSIGNED DEFAULT NULL;
  DECLARE v_vymeneny TINYINT DEFAULT 0;
  IF fn_je_hash(p_token_hash) = 0 OR fn_je_hash(p_novy_hash) = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  SET v_zaznam = (SELECT id FROM trvale_prihlasenia WHERE token_hash = p_token_hash);
  IF v_zaznam IS NOT NULL THEN
    UPDATE trvale_prihlasenia SET predosly_hash = token_hash, token_hash = p_novy_hash, rotovane_o = NOW(), posledne_pouzitie = NOW()
     WHERE id = v_zaznam AND token_hash = p_token_hash AND fn_trvale_platne_do(v_zaznam) IS NOT NULL;
    SET v_vymeneny = ROW_COUNT();
  ELSE
    SET v_zaznam = (SELECT id FROM trvale_prihlasenia WHERE predosly_hash = p_token_hash
                       AND rotovane_o > DATE_SUB(NOW(), INTERVAL 60 SECOND) LIMIT 1);
  END IF;
  SELECT id AS id_zaznamu, id_pouzivatelia, UNIX_TIMESTAMP(fn_trvale_platne_do(id)) AS platne_do, v_vymeneny AS vymeneny
    FROM trvale_prihlasenia WHERE id = v_zaznam AND fn_trvale_platne_do(id) IS NOT NULL;
END;

CREATE PROCEDURE sp_trvale_prihlasenie_platne (IN p_id_zaznamu INT UNSIGNED, IN p_id INT UNSIGNED)
BEGIN
  SELECT UNIX_TIMESTAMP(fn_trvale_platne_do(id)) AS platne_do
    FROM trvale_prihlasenia WHERE id = p_id_zaznamu AND id_pouzivatelia = p_id;
END;

CREATE PROCEDURE sp_trvale_prihlasenie_zrus (IN p_id_zaznamu INT UNSIGNED, IN p_id INT UNSIGNED)
BEGIN
  UPDATE trvale_prihlasenia SET zrusene_o = NOW() WHERE id = p_id_zaznamu AND id_pouzivatelia = p_id AND zrusene_o IS NULL;
END;

-- „zrušiť zapamätané zariadenia“ ruší aj trvalé prihlásenia
CREATE OR REPLACE PROCEDURE sp_dovercive_zariadenia_zrus (IN p_id INT UNSIGNED)
BEGIN
  IF p_id IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  UPDATE dovercive_zariadenia SET zrusene_o = NOW() WHERE id_pouzivatelia = p_id AND zrusene_o IS NULL;
  UPDATE trvale_prihlasenia SET zrusene_o = NOW() WHERE id_pouzivatelia = p_id AND zrusene_o IS NULL;
  CALL sp_audit_zapis(p_id, 'dvojfaktor.zrus_zariadenia', 'pouzivatelia', p_id, NULL, 1);
END;
