-- 085: „Ste prihlásený aj inde“ (Martin 24. 12.): evidujú sa všetky prihlásenia, ostatné sa dajú odhlásiť
SET NAMES utf8mb4;

RENAME TABLE trvale_prihlasenia TO prihlasenia;
ALTER TABLE prihlasenia ADD COLUMN trvale TINYINT(1) NOT NULL DEFAULT 1 AFTER popis;

DROP PROCEDURE sp_trvale_prihlasenie_pridaj;
DROP PROCEDURE sp_trvale_prihlasenie_obnov;
DROP PROCEDURE sp_trvale_prihlasenie_platne;
DROP PROCEDURE sp_trvale_prihlasenie_zrus;
DROP FUNCTION fn_trvale_platne_do;

-- dokedy prihlásenie platí; trvalé navyše stráži dobu z nastavení a zmenu hesla či dvojfaktora
CREATE FUNCTION fn_prihlasenie_platne_do (p_id_zaznamu INT UNSIGNED) RETURNS DATETIME
READS SQL DATA
BEGIN
  DECLARE v_do DATETIME DEFAULT NULL;
  SELECT IF(t.trvale = 1, LEAST(t.platne_do, DATE_ADD(t.vytvorene, INTERVAL IF(fn_je_admin(p.id) = 1,
           fn_nastavenie('zostat_prihlaseny_dni_admin'), fn_nastavenie('zostat_prihlaseny_dni')) DAY)), t.platne_do)
    INTO v_do
    FROM prihlasenia t
    JOIN pouzivatelia p ON p.id = t.id_pouzivatelia AND p.aktivny = 1 AND p.email_overeny_o IS NOT NULL
   WHERE t.id = p_id_zaznamu AND t.zrusene_o IS NULL AND (t.trvale = 0 OR t.otlacok = fn_otlacok_uctu(p.id));
  RETURN IF(v_do > NOW(), v_do, NULL);
END;

CREATE PROCEDURE sp_prihlasenie_pridaj (IN p_id INT UNSIGNED, IN p_token_hash CHAR(64), IN p_popis VARCHAR(80), IN p_trvale TINYINT)
BEGIN
  DECLARE v_do DATETIME;
  DECLARE v_zaznam INT UNSIGNED;
  IF p_id IS NULL OR fn_je_hash(p_token_hash) = 0 OR p_trvale NOT IN (0, 1) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pouzivatelia WHERE id = p_id AND aktivny = 1 AND email_overeny_o IS NOT NULL) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRISTUP_ZAMIETNUTY';
  END IF;
  SET v_do = IF(p_trvale = 1,
       DATE_ADD(NOW(), INTERVAL fn_nastavenie(IF(fn_je_admin(p_id) = 1, 'zostat_prihlaseny_dni_admin', 'zostat_prihlaseny_dni')) DAY),
       DATE_ADD(NOW(), INTERVAL 8 HOUR));
  DELETE FROM prihlasenia WHERE id_pouzivatelia = p_id AND (platne_do <= NOW() OR zrusene_o IS NOT NULL);
  INSERT INTO prihlasenia (id_pouzivatelia, token_hash, otlacok, popis, trvale, platne_do, posledne_pouzitie)
  VALUES (p_id, p_token_hash, fn_otlacok_uctu(p_id), LEFT(p_popis, 80), p_trvale, v_do, NOW());
  SET v_zaznam = LAST_INSERT_ID();
  IF p_trvale = 1 THEN
    CALL sp_audit_zapis(p_id, 'prihlasenie.zostat', 'pouzivatelia', p_id, NULL, 1);
  END IF;
  SELECT v_zaznam AS id_zaznamu, UNIX_TIMESTAMP(v_do) AS platne_do;
END;

-- obnoví trvalé prihlásenie z tokenu a vymení ho za nový; starý ešte minútu platí pre súbežné požiadavky
CREATE PROCEDURE sp_prihlasenie_obnov (IN p_token_hash CHAR(64), IN p_novy_hash CHAR(64))
BEGIN
  DECLARE v_zaznam INT UNSIGNED DEFAULT NULL;
  DECLARE v_vymeneny TINYINT DEFAULT 0;
  IF fn_je_hash(p_token_hash) = 0 OR fn_je_hash(p_novy_hash) = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  SET v_zaznam = (SELECT id FROM prihlasenia WHERE token_hash = p_token_hash AND trvale = 1);
  IF v_zaznam IS NOT NULL THEN
    UPDATE prihlasenia SET predosly_hash = token_hash, token_hash = p_novy_hash, rotovane_o = NOW(), posledne_pouzitie = NOW()
     WHERE id = v_zaznam AND token_hash = p_token_hash AND fn_prihlasenie_platne_do(v_zaznam) IS NOT NULL;
    SET v_vymeneny = ROW_COUNT();
  ELSE
    SET v_zaznam = (SELECT id FROM prihlasenia WHERE predosly_hash = p_token_hash AND trvale = 1
                       AND rotovane_o > DATE_SUB(NOW(), INTERVAL 60 SECOND) LIMIT 1);
  END IF;
  SELECT id AS id_zaznamu, id_pouzivatelia, UNIX_TIMESTAMP(fn_prihlasenie_platne_do(id)) AS platne_do, v_vymeneny AS vymeneny
    FROM prihlasenia WHERE id = v_zaznam AND fn_prihlasenie_platne_do(id) IS NOT NULL;
END;

CREATE PROCEDURE sp_prihlasenie_platne (IN p_id_zaznamu INT UNSIGNED, IN p_id INT UNSIGNED)
BEGIN
  UPDATE prihlasenia SET posledne_pouzitie = NOW()
   WHERE id = p_id_zaznamu AND id_pouzivatelia = p_id AND posledne_pouzitie < DATE_SUB(NOW(), INTERVAL 1 MINUTE);
  SELECT UNIX_TIMESTAMP(fn_prihlasenie_platne_do(id)) AS platne_do
    FROM prihlasenia WHERE id = p_id_zaznamu AND id_pouzivatelia = p_id;
END;

CREATE PROCEDURE sp_prihlasenie_zrus (IN p_id_zaznamu INT UNSIGNED, IN p_id INT UNSIGNED)
BEGIN
  UPDATE prihlasenia SET zrusene_o = NOW() WHERE id = p_id_zaznamu AND id_pouzivatelia = p_id AND zrusene_o IS NULL;
END;

-- živé prihlásenia používateľa: trvalé po celú dobu platnosti, bežné 20 minút od poslednej činnosti
CREATE PROCEDURE sp_prihlasenia_zoznam (IN p_id INT UNSIGNED, IN p_id_aktualne INT UNSIGNED)
BEGIN
  SELECT id, popis, trvale, id = IFNULL(p_id_aktualne, 0) AS aktualne,
         DATE_FORMAT(vytvorene, '%e. %c. %Y %H:%i') AS od, DATE_FORMAT(posledne_pouzitie, '%e. %c. %Y %H:%i') AS naposledy
    FROM prihlasenia
   WHERE id_pouzivatelia = p_id AND fn_prihlasenie_platne_do(id) IS NOT NULL
     AND (trvale = 1 OR id = IFNULL(p_id_aktualne, 0) OR posledne_pouzitie > DATE_SUB(NOW(), INTERVAL 20 MINUTE))
   ORDER BY aktualne DESC, posledne_pouzitie DESC LIMIT 20;
END;

CREATE PROCEDURE sp_prihlasenia_zrus_ostatne (IN p_id INT UNSIGNED, IN p_id_aktualne INT UNSIGNED)
BEGIN
  IF p_id IS NULL OR p_id_aktualne IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  UPDATE prihlasenia SET zrusene_o = NOW() WHERE id_pouzivatelia = p_id AND id <> p_id_aktualne AND zrusene_o IS NULL;
  CALL sp_audit_zapis(p_id, 'prihlasenie.zrus_ostatne', 'pouzivatelia', p_id, NULL, 1);
END;

-- po vlastnej zmene hesla alebo dvojfaktora ostane toto zariadenie prihlásené
CREATE PROCEDURE sp_prihlasenie_otlacok (IN p_id_zaznamu INT UNSIGNED, IN p_id INT UNSIGNED)
BEGIN
  UPDATE prihlasenia SET otlacok = fn_otlacok_uctu(p_id) WHERE id = p_id_zaznamu AND id_pouzivatelia = p_id AND zrusene_o IS NULL;
END;

CREATE OR REPLACE PROCEDURE sp_dovercive_zariadenia_zrus (IN p_id INT UNSIGNED)
BEGIN
  IF p_id IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  UPDATE dovercive_zariadenia SET zrusene_o = NOW() WHERE id_pouzivatelia = p_id AND zrusene_o IS NULL;
  UPDATE prihlasenia SET zrusene_o = NOW() WHERE id_pouzivatelia = p_id AND zrusene_o IS NULL AND trvale = 1;
  CALL sp_audit_zapis(p_id, 'dvojfaktor.zrus_zariadenia', 'pouzivatelia', p_id, NULL, 1);
END;

INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, parametre, max_dlzka, popis)
  SELECT t.id_komponenty, v.kluc, t.typ, v.hodnota, v.hodnota, v.parametre, 200, 'Prihlásenia na iných zariadeniach'
    FROM texty t
    JOIN (SELECT 'prihlasenie.inde_nadpis' AS kluc, 'Ste prihlásený aj inde' AS hodnota, NULL AS parametre
          UNION ALL SELECT 'prihlasenie.inde_ponechat', 'Ponechať', NULL
          UNION ALL SELECT 'prihlasenie.inde_odhlasit', 'Odhlásiť ostatné', NULL
          UNION ALL SELECT 'prihlasenie.zariadenia', 'Prihlásené zariadenia', NULL
          UNION ALL SELECT 'prihlasenie.toto', 'toto zariadenie', NULL
          UNION ALL SELECT 'prihlasenie.casy', 'prihlásenie {od}, naposledy {naposledy}', 'od,naposledy'
          UNION ALL SELECT 'prihlasenie.trvale_stitok', 'ostáva prihlásené', NULL
          UNION ALL SELECT 'prihlasenie.nezname', 'Neznáme zariadenie', NULL
          UNION ALL SELECT 'prihlasenie.odhlasene', 'Ostatné zariadenia sú odhlásené.', NULL) v
   WHERE t.kluc = 'dvojfaktor.zapamataj';
