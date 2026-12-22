-- HRAME_STOLOVE_HRY – krok 012b (NÁVRH, NESPÚŠŤAŤ): spoločné funkcie a procedúry (štandard „žiadny opakovaný kód", Martin 22. 12. 2026)
-- Aktualizované: 22. 12. 2026 (AFCSEF-PC)
-- ZÁVISÍ OD: 012a a 012 (už spustené). Najprv záloha procedúr, potom spustenie, potom `test_012_2026-12-22.php` (musí prejsť rovnako).
-- Čo sa mení: opakované kúsky z 012a a 012 sa vyberajú do spoločných objektov a procedúry 012a/012 sa nimi nahrádzajú.
--   fn_je_hash          – kontrola tvaru 64-znakového hex hashu (bolo 5x)
--   fn_je_admin         – aktívna rola admin (bolo v pridaj; použije sa aj inde)
--   sp_audit_zapis      – jednotný zápis do audit_zmien (bolo 12x)
--   sp_totp_krok_over   – čerstvosť + jednorazovosť kroku TOTP a jeho uloženie (bolo 2x v 012/012a a 1x v 011)
-- Oprava chyby: sp_dovercive_zariadenie_over vracal 0, ak sa to isté zariadenie overilo dvakrát v tej istej sekunde
--   (ROW_COUNT() je 0, keď sa riadok nezmenil). Teraz sa najprv zistí platnosť a až potom sa zapíše čas použitia.
-- Staršie objekty (011: sp_pouzivatelia_totp_krok a ďalšie s vlastným auditom) sa prerobia v samostatnom kroku so zálohou a testom.

CREATE FUNCTION fn_je_hash (p VARCHAR(100)) RETURNS TINYINT(1)
DETERMINISTIC NO SQL
RETURN (p IS NOT NULL AND p REGEXP '^[0-9a-f]{64}$');

CREATE FUNCTION fn_je_admin (p_id INT UNSIGNED) RETURNS TINYINT(1)
READS SQL DATA
RETURN EXISTS (SELECT 1 FROM pouzivatelia_role pr JOIN role r ON r.id = pr.id_role AND r.kod = 'admin' AND r.aktivna = 1
                WHERE pr.id_pouzivatelia = p_id
                  AND (pr.platne_od IS NULL OR pr.platne_od <= NOW()) AND (pr.platne_do IS NULL OR pr.platne_do > NOW()));

CREATE PROCEDURE sp_audit_zapis (
  IN p_konajuci   INT UNSIGNED,
  IN p_akcia      VARCHAR(60),
  IN p_objekt     VARCHAR(40),
  IN p_id_objektu BIGINT UNSIGNED,
  IN p_zmeny      VARCHAR(500),
  IN p_uspesne    TINYINT
)
BEGIN
  INSERT INTO audit_zmien (id_pouzivatelia_konajuci, akcia, objekt, id_objektu, zmeny, uspesne)
  VALUES (p_konajuci, p_akcia, p_objekt, p_id_objektu, p_zmeny, p_uspesne);
END;

-- Overí, že krok TOTP je čerstvý (±1 krok) a novší ako posledný použitý, a uloží ho. Inak zapíše neúspešný audit a vyhlási OVERENIE_2FA.
-- Volajúci si sám overí, či má používateľ 2FA zapnuté, ak to jeho procedúra vyžaduje.
CREATE PROCEDURE sp_totp_krok_over (
  IN p_id         INT UNSIGNED,
  IN p_krok       BIGINT UNSIGNED,
  IN p_akcia      VARCHAR(60),
  IN p_objekt     VARCHAR(40),
  IN p_id_objektu BIGINT UNSIGNED
)
BEGIN
  DECLARE v_posledny BIGINT UNSIGNED;
  SELECT dvojfaktor_posledny_krok INTO v_posledny FROM pouzivatelia WHERE id = p_id FOR UPDATE;
  IF p_krok IS NULL OR p_krok < 1
     OR ABS(CAST(p_krok AS SIGNED) - CAST(FLOOR(UNIX_TIMESTAMP() / 30) AS SIGNED)) > 1
     OR (v_posledny IS NOT NULL AND p_krok <= v_posledny) THEN
    CALL sp_audit_zapis(p_id, p_akcia, p_objekt, p_id_objektu, NULL, 0);
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'OVERENIE_2FA';
  END IF;
  UPDATE pouzivatelia SET dvojfaktor_posledny_krok = p_krok WHERE id = p_id;
END;

-- ===== Prepracované procedúry z 012a a 012 =====
DROP PROCEDURE IF EXISTS sp_nastavenia_zmen;
DROP PROCEDURE IF EXISTS sp_dvojfaktor_zapni;
DROP PROCEDURE IF EXISTS sp_dvojfaktor_zalozny_kod_pouzi;
DROP PROCEDURE IF EXISTS sp_dovercive_zariadenie_pridaj;
DROP PROCEDURE IF EXISTS sp_dovercive_zariadenie_over;
DROP PROCEDURE IF EXISTS sp_dovercive_zariadenia_zrus;

CREATE PROCEDURE sp_nastavenia_zmen (
  IN p_id_konajuci INT UNSIGNED,
  IN p_kod         VARCHAR(60),
  IN p_hodnota     INT,
  IN p_verzia      INT UNSIGNED,
  IN p_totp_krok   BIGINT UNSIGNED
)
BEGIN
  DECLARE v_id INT UNSIGNED;
  DECLARE v_stara INT;
  DECLARE v_min INT;
  DECLARE v_max INT;
  DECLARE v_citlive TINYINT;
  DECLARE v_verzia INT UNSIGNED;

  IF p_id_konajuci IS NULL OR fn_ma_pravo(p_id_konajuci, 'nastavenia.spravovat') = 0 THEN
    CALL sp_audit_zapis(p_id_konajuci, 'nastavenia.zmen', 'nastavenia', NULL, NULL, 0);
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRISTUP_ZAMIETNUTY';
  END IF;
  IF p_kod IS NULL OR p_hodnota IS NULL OR p_verzia IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  SELECT id, hodnota, min_hodnota, max_hodnota, citlive, verzia
    INTO v_id, v_stara, v_min, v_max, v_citlive, v_verzia
    FROM nastavenia WHERE kod = p_kod FOR UPDATE;
  IF v_id IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NASTAVENIE_NEEXISTUJE';
  END IF;
  IF p_hodnota < v_min OR p_hodnota > v_max THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  IF v_verzia <> p_verzia THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'KONFLIKT_ZMENY';
  END IF;
  IF p_hodnota <> v_stara THEN
    IF v_citlive = 1 THEN
      IF NOT EXISTS (SELECT 1 FROM pouzivatelia WHERE id = p_id_konajuci AND dvojfaktor_zapnuty = 1) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'DVOJFAKTOR_POTREBNY';
      END IF;
      CALL sp_totp_krok_over(p_id_konajuci, p_totp_krok, 'nastavenia.zmen', 'nastavenia', v_id);
    END IF;
    UPDATE nastavenia
       SET hodnota = p_hodnota, verzia = verzia + 1, zmenene_o = NOW(), id_pouzivatelia_zmenil = p_id_konajuci
     WHERE id = v_id;
    CALL sp_audit_zapis(p_id_konajuci, 'nastavenia.zmen', 'nastavenia', v_id, CONCAT(p_kod, ': ', v_stara, ' -> ', p_hodnota), 1);
  END IF;
END;

CREATE PROCEDURE sp_dvojfaktor_zapni (
  IN p_id         INT UNSIGNED,
  IN p_tajomstvo  VARCHAR(255),
  IN p_krok       BIGINT UNSIGNED,
  IN p_kody_hash  LONGTEXT
)
BEGIN
  DECLARE v_spravnych INT DEFAULT 0;

  IF p_id IS NULL OR p_tajomstvo IS NULL OR p_krok IS NULL OR p_kody_hash IS NULL
     OR NOT (p_tajomstvo REGEXP '^[A-Za-z0-9+/=]{40,255}$') THEN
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

  IF NOT EXISTS (SELECT 1 FROM pouzivatelia WHERE id = p_id AND aktivny = 1 AND email_overeny_o IS NOT NULL) THEN
    CALL sp_audit_zapis(NULL, 'dvojfaktor.zapni', 'pouzivatelia', p_id, NULL, 0);
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRISTUP_ZAMIETNUTY';
  END IF;
  IF EXISTS (SELECT 1 FROM pouzivatelia WHERE id = p_id AND dvojfaktor_zapnuty = 1) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'DVOJFAKTOR_UZ_ZAPNUTY';
  END IF;
  CALL sp_totp_krok_over(p_id, p_krok, 'dvojfaktor.zapni', 'pouzivatelia', p_id);

  DELETE FROM dovercive_zariadenia WHERE id_pouzivatelia = p_id;
  DELETE FROM zalozne_kody WHERE id_pouzivatelia = p_id;
  INSERT INTO zalozne_kody (id_pouzivatelia, kod_hash)
  SELECT p_id, t.h FROM JSON_TABLE(p_kody_hash, '$[*]' COLUMNS (h CHAR(64) PATH '$')) AS t;
  UPDATE pouzivatelia SET dvojfaktor_tajomstvo = p_tajomstvo, dvojfaktor_zapnuty = 1 WHERE id = p_id;
  CALL sp_audit_zapis(p_id, 'dvojfaktor.zapni', 'pouzivatelia', p_id, 'dvojfaktor_tajomstvo, zalozne_kody', 1);
END;

CREATE PROCEDURE sp_dvojfaktor_zalozny_kod_pouzi (
  IN  p_id       INT UNSIGNED,
  IN  p_kod_hash CHAR(64),
  OUT p_ok       TINYINT
)
BEGIN
  SET p_ok = 0;
  IF p_id IS NULL OR fn_je_hash(p_kod_hash) = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  UPDATE zalozne_kody z
    JOIN pouzivatelia p ON p.id = z.id_pouzivatelia AND p.aktivny = 1 AND p.dvojfaktor_zapnuty = 1
     SET z.pouzity_o = NOW()
   WHERE z.id_pouzivatelia = p_id AND z.kod_hash = p_kod_hash AND z.pouzity_o IS NULL;
  IF ROW_COUNT() = 1 THEN
    SET p_ok = 1;
  END IF;
  CALL sp_audit_zapis(NULL, 'dvojfaktor.zalozny_kod', 'pouzivatelia', p_id, NULL, p_ok);
END;

CREATE PROCEDURE sp_dovercive_zariadenie_pridaj (
  IN p_id         INT UNSIGNED,
  IN p_token_hash CHAR(64),
  IN p_popis      VARCHAR(80)
)
BEGIN
  DECLARE v_dni INT DEFAULT fn_nastavenie('dovercive_dni_bezny');
  DECLARE v_max INT DEFAULT fn_nastavenie('dovercive_max_zariadeni') - 1;
  IF p_id IS NULL OR fn_je_hash(p_token_hash) = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pouzivatelia WHERE id = p_id AND aktivny = 1 AND dvojfaktor_zapnuty = 1) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRISTUP_ZAMIETNUTY';
  END IF;
  IF fn_je_admin(p_id) = 1 THEN
    SET v_dni = fn_nastavenie('dovercive_dni_admin');
  END IF;
  UPDATE dovercive_zariadenia SET zrusene_o = NOW()
   WHERE id_pouzivatelia = p_id AND zrusene_o IS NULL
     AND id NOT IN (SELECT id FROM (SELECT id FROM dovercive_zariadenia
                                     WHERE id_pouzivatelia = p_id AND zrusene_o IS NULL AND platne_do > NOW()
                                     ORDER BY vytvorene DESC LIMIT v_max) AS nove);
  INSERT INTO dovercive_zariadenia (id_pouzivatelia, token_hash, platne_do, popis)
  VALUES (p_id, p_token_hash, DATE_ADD(NOW(), INTERVAL v_dni DAY), LEFT(p_popis, 80));
  CALL sp_audit_zapis(p_id, 'dvojfaktor.zapamataj_zariadenie', 'pouzivatelia', p_id, NULL, 1);
END;

CREATE PROCEDURE sp_dovercive_zariadenie_over (
  IN  p_id         INT UNSIGNED,
  IN  p_token_hash CHAR(64),
  OUT p_ok         TINYINT
)
BEGIN
  DECLARE v_id INT UNSIGNED;
  SET p_ok = 0;
  IF p_id IS NULL OR fn_je_hash(p_token_hash) = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  SELECT d.id INTO v_id
    FROM dovercive_zariadenia d
    JOIN pouzivatelia p ON p.id = d.id_pouzivatelia AND p.aktivny = 1 AND p.dvojfaktor_zapnuty = 1
   WHERE d.id_pouzivatelia = p_id AND d.token_hash = p_token_hash
     AND d.zrusene_o IS NULL AND d.platne_do > NOW()
     AND (p.heslo_zmenene_o IS NULL OR d.vytvorene >= p.heslo_zmenene_o);
  IF v_id IS NOT NULL THEN
    UPDATE dovercive_zariadenia SET posledne_pouzitie = NOW() WHERE id = v_id;
    SET p_ok = 1;
  END IF;
END;

CREATE PROCEDURE sp_dovercive_zariadenia_zrus (
  IN p_id INT UNSIGNED
)
BEGIN
  IF p_id IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  UPDATE dovercive_zariadenia SET zrusene_o = NOW() WHERE id_pouzivatelia = p_id AND zrusene_o IS NULL;
  CALL sp_audit_zapis(p_id, 'dvojfaktor.zrus_zariadenia', 'pouzivatelia', p_id, NULL, 1);
END;
