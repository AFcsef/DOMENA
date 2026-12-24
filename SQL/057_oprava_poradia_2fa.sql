-- 057: oprava 054 (našla celá sada skúšok): údaje sa overia skôr, než sa spotrebuje kód z aplikácie,
--      a neúspešná zmena telefónu nezmaže posledný použitý kód (ochrana pred opakovaným použitím).
SET NAMES utf8mb4;

DROP PROCEDURE IF EXISTS sp_dvojfaktor_over_udaje;

CREATE PROCEDURE sp_dvojfaktor_over_udaje(IN p_tajomstvo VARCHAR(255), IN p_kody_hash LONGTEXT)
BEGIN
  DECLARE v_spravnych INT DEFAULT 0;

  IF p_tajomstvo IS NULL OR p_kody_hash IS NULL OR NOT (p_tajomstvo REGEXP '^[A-Za-z0-9+/=]{40,255}$') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  IF NOT JSON_VALID(p_kody_hash) OR JSON_TYPE(p_kody_hash) <> 'ARRAY' OR JSON_LENGTH(p_kody_hash) <> 10 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  SELECT COUNT(*) INTO v_spravnych
    FROM JSON_TABLE(p_kody_hash, '$[*]' COLUMNS (h VARCHAR(100) PATH '$')) AS t
   WHERE fn_je_hash(t.h) = 1;
  IF v_spravnych <> 10 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
END;

DROP PROCEDURE IF EXISTS sp_dvojfaktor_uloz_udaje;

CREATE PROCEDURE sp_dvojfaktor_uloz_udaje(IN p_id INT UNSIGNED, IN p_tajomstvo VARCHAR(255), IN p_kody_hash LONGTEXT)
BEGIN
  DELETE FROM dovercive_zariadenia WHERE id_pouzivatelia = p_id;
  DELETE FROM zalozne_kody WHERE id_pouzivatelia = p_id;
  INSERT INTO zalozne_kody (id_pouzivatelia, kod_hash)
  SELECT p_id, t.h FROM JSON_TABLE(p_kody_hash, '$[*]' COLUMNS (h CHAR(64) PATH '$')) AS t;
  UPDATE pouzivatelia SET dvojfaktor_tajomstvo = p_tajomstvo, dvojfaktor_zapnuty = 1 WHERE id = p_id;
END;

DROP PROCEDURE IF EXISTS sp_dvojfaktor_zapni;

CREATE PROCEDURE sp_dvojfaktor_zapni(
  IN p_id         INT UNSIGNED,
  IN p_tajomstvo  VARCHAR(255),
  IN p_krok       BIGINT UNSIGNED,
  IN p_kody_hash  LONGTEXT
)
BEGIN
  IF @@in_transaction = 0 OR p_id IS NULL OR p_krok IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  CALL sp_dvojfaktor_over_udaje(p_tajomstvo, p_kody_hash);
  IF NOT EXISTS (SELECT 1 FROM pouzivatelia WHERE id = p_id AND aktivny = 1 AND email_overeny_o IS NOT NULL) THEN
    CALL sp_audit_zapis(NULL, 'dvojfaktor.zapni', 'pouzivatelia', p_id, NULL, 0);
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRISTUP_ZAMIETNUTY';
  END IF;
  IF EXISTS (SELECT 1 FROM pouzivatelia WHERE id = p_id AND dvojfaktor_zapnuty = 1) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'DVOJFAKTOR_UZ_ZAPNUTY';
  END IF;
  CALL sp_totp_krok_over(p_id, p_krok, 'dvojfaktor.zapni', 'pouzivatelia', p_id);
  CALL sp_dvojfaktor_uloz_udaje(p_id, p_tajomstvo, p_kody_hash);
  -- roly, ktoré čakali na 2FA, odteraz nahradia pôvodné
  CALL sp_role_dokonci_vymeny(p_id, NULL);
  CALL sp_audit_zapis(p_id, 'dvojfaktor.zapni', 'pouzivatelia', p_id, 'dvojfaktor_tajomstvo, zalozne_kody', 1);
END;

DROP PROCEDURE IF EXISTS sp_dvojfaktor_zmen;

CREATE PROCEDURE sp_dvojfaktor_zmen(
  IN p_id         INT UNSIGNED,
  IN p_tajomstvo  VARCHAR(255),
  IN p_krok       BIGINT UNSIGNED,
  IN p_kody_hash  LONGTEXT
)
BEGIN
  DECLARE v_posledny BIGINT UNSIGNED;

  IF @@in_transaction = 0 OR p_id IS NULL OR p_krok IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  CALL sp_dvojfaktor_over_udaje(p_tajomstvo, p_kody_hash);
  IF NOT EXISTS (SELECT 1 FROM pouzivatelia WHERE id = p_id AND aktivny = 1 AND dvojfaktor_zapnuty = 1) THEN
    CALL sp_audit_zapis(NULL, 'dvojfaktor.zmen', 'pouzivatelia', p_id, NULL, 0);
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRISTUP_ZAMIETNUTY';
  END IF;
  -- nové tajomstvo: krok použitý starým telefónom sa naň nevzťahuje; pri zlom kóde sa vráti späť
  SELECT dvojfaktor_posledny_krok INTO v_posledny FROM pouzivatelia WHERE id = p_id FOR UPDATE;
  UPDATE pouzivatelia SET dvojfaktor_posledny_krok = NULL WHERE id = p_id;
  BEGIN
    DECLARE EXIT HANDLER FOR SQLSTATE '45000'
    BEGIN
      UPDATE pouzivatelia SET dvojfaktor_posledny_krok = v_posledny WHERE id = p_id;
      RESIGNAL;
    END;
    CALL sp_totp_krok_over(p_id, p_krok, 'dvojfaktor.zmen', 'pouzivatelia', p_id);
  END;
  CALL sp_dvojfaktor_uloz_udaje(p_id, p_tajomstvo, p_kody_hash);
  CALL sp_audit_zapis(p_id, 'dvojfaktor.zmen', 'pouzivatelia', p_id, 'dvojfaktor_tajomstvo, zalozne_kody', 1);
END;
