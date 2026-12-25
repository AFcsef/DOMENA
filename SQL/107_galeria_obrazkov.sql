-- 107: galéria obrázkov hry – poradie obrázkov (prvý je titulný), bez bežného limitu počtu, texty
SET NAMES utf8mb4;

CREATE OR REPLACE PROCEDURE sp_stolove_hry_obrazky_poradie(IN p_id_konajuci INT UNSIGNED, IN p_id_hry INT UNSIGNED, IN p_ids VARCHAR(12000))
BEGIN
  CALL sp_stolove_hry_over_upravu(p_id_konajuci, p_id_hry, 'stolove_hry.priloha_uloz');
  IF p_ids IS NULL OR p_ids NOT REGEXP '^[0-9]+(,[0-9]+)*$' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  -- mení len obrázky tejto hry; prvý v zozname dostane príznak titulného
  UPDATE stolove_hry_prilohy p
    JOIN JSON_TABLE(CONCAT('[', p_ids, ']'), '$[*]' COLUMNS (por FOR ORDINALITY, id INT UNSIGNED PATH '$')) j ON j.id = p.id
     SET p.poradie = j.por * 10, p.hlavny = IF(j.por = 1, 1, 0)
   WHERE p.id_stolove_hry = p_id_hry AND p.druh = 'obrazok';
  CALL sp_stolove_hry_zaznam(p_id_konajuci, 'stolove_hry.priloha_uloz', p_id_hry, NULL);
END;

CREATE OR REPLACE PROCEDURE sp_stolove_hry_priloha_uloz(IN p_id_konajuci INT UNSIGNED, IN p_id_hry INT UNSIGNED, IN p_id INT UNSIGNED,
  IN p_druh VARCHAR(12), IN p_nazov VARCHAR(400), IN p_cesta VARCHAR(600), IN p_jazyk VARCHAR(20), IN p_hlavny TINYINT, IN p_skupina VARCHAR(400))
BEGIN
  DECLARE EXIT HANDLER FOR 4025, 1264, 1265, 1366, 1406
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  CALL sp_stolove_hry_over_upravu(p_id_konajuci, p_id_hry, 'stolove_hry.priloha_uloz');
  IF p_druh IS NULL OR p_druh NOT IN ('obrazok', 'odkaz', 'video', 'subor', 'pocitacova') OR IFNULL(p_hlavny, 0) NOT IN (0, 1) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  IF p_hlavny = 1 THEN
    UPDATE stolove_hry_prilohy SET hlavny = 0 WHERE id_stolove_hry = p_id_hry;
  END IF;
  IF p_id IS NULL THEN
    -- poistka proti zahlteniu, nie bežný limit
    IF (SELECT COUNT(*) FROM stolove_hry_prilohy WHERE id_stolove_hry = p_id_hry) >= 2000 THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRILIS_VELA';
    END IF;
    INSERT INTO stolove_hry_prilohy (id_stolove_hry, druh, nazov, cesta, jazyk, hlavny, skupina, id_pouzivatelia_vytvoril, poradie)
      SELECT p_id_hry, p_druh, TRIM(p_nazov), TRIM(p_cesta), NULLIF(TRIM(p_jazyk), ''), IFNULL(p_hlavny, 0), NULLIF(TRIM(p_skupina), ''), p_id_konajuci, IFNULL(MAX(poradie), 0) + 10
        FROM stolove_hry_prilohy WHERE id_stolove_hry = p_id_hry;
  ELSE
    UPDATE stolove_hry_prilohy SET druh = p_druh, nazov = TRIM(p_nazov), cesta = TRIM(p_cesta), jazyk = NULLIF(TRIM(p_jazyk), ''), hlavny = IFNULL(p_hlavny, 0), skupina = NULLIF(TRIM(p_skupina), '')
     WHERE id = p_id AND id_stolove_hry = p_id_hry;
  END IF;
  -- súbory uložené v novom webe sa poznajú podľa adresy vlastného vydávača
  UPDATE stolove_hry_prilohy SET ulozisko = IF(INSTR(cesta, '/HRAME_STOLOVE_HRY/stolove_hry/subor.php?s=') = 1, 'server', 'odkaz') WHERE id_stolove_hry = p_id_hry;
  CALL sp_stolove_hry_zaznam(p_id_konajuci, 'stolove_hry.priloha_uloz', p_id_hry, NULL);
END;

INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, parametre, max_dlzka, popis)
  SELECT k.id, v.kluc, 'text', v.text, v.text, v.parametre, 200, 'Stolové hry: galéria obrázkov'
    FROM komponenty k
    JOIN (
          SELECT 'stolove_hry.obrazky' AS kluc, 'Obrázky' AS text, NULL AS parametre
    UNION ALL SELECT 'stolove_hry.obrazky_rozsah', '{od}–{do} z {spolu}', 'od,do,spolu'
    UNION ALL SELECT 'stolove_hry.obrazky_predosly', 'Predošlý obrázok', NULL
    UNION ALL SELECT 'stolove_hry.obrazky_dalsi', 'Ďalší obrázok', NULL
    UNION ALL SELECT 'stolove_hry.obrazky_zavriet', 'Zavrieť', NULL
    UNION ALL SELECT 'stolove_hry.obrazky_zvacsit', 'Zobraziť na celú obrazovku', NULL
    UNION ALL SELECT 'stolove_hry.obrazky_hry', 'Obrázky hry', NULL
    UNION ALL SELECT 'stolove_hry.obrazky_spolu', 'Počet obrázkov: {pocet}', 'pocet'
    UNION ALL SELECT 'stolove_hry.obrazky_popis', 'Poradie zmeníte ťahaním. Prvý obrázok je titulný a použije sa v zozname hier.', NULL
    UNION ALL SELECT 'stolove_hry.titulny', 'Titulný', NULL
    UNION ALL SELECT 'stolove_hry.obrazok_cislo', 'č. {n}', 'n'
    UNION ALL SELECT 'stolove_hry.obrazky_pridat', 'Pridať obrázky', NULL
    UNION ALL SELECT 'stolove_hry.obrazky_pustit', 'alebo pustite súbory sem', NULL
    ) v
   WHERE k.kod = 'stolove_hry';
