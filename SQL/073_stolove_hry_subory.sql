-- 073: súbory (obrázky, PDF) uložené v novom webe; vydá ich len tomu, kto smie hru vidieť (Martin 24. 12.: "pokial sa da preniest prenes nerob url odkaz")
SET NAMES utf8mb4;

DROP PROCEDURE IF EXISTS sp_stolove_hry_priloha_uloz;

CREATE PROCEDURE sp_stolove_hry_priloha_uloz(IN p_id_konajuci INT UNSIGNED, IN p_id_hry INT UNSIGNED, IN p_id INT UNSIGNED,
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
    IF (SELECT COUNT(*) FROM stolove_hry_prilohy WHERE id_stolove_hry = p_id_hry) >= 200 THEN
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

DROP PROCEDURE IF EXISTS sp_stolove_hry_subor;

CREATE PROCEDURE sp_stolove_hry_subor(IN p_id_konajuci INT UNSIGNED, IN p_cesta VARCHAR(600))
BEGIN
  IF p_id_konajuci IS NULL OR fn_ma_pravo(p_id_konajuci, 'stolove_hry.zobrazit') = 0 THEN
    CALL sp_stolove_hry_zakaz(p_id_konajuci, 'stolove_hry.subor', NULL);
  END IF;
  SELECT p.nazov
    FROM stolove_hry_prilohy p JOIN stolove_hry h ON h.id = p.id_stolove_hry
   WHERE p.cesta = p_cesta AND p.ulozisko = 'server' AND fn_stolove_hry_vidi(p_id_konajuci, h.stav, h.id_pouzivatelia_vytvoril) = 1
   LIMIT 1;
END;

INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, max_dlzka, popis)
  SELECT k.id, v.kluc, 'text', v.text, v.text, 200, 'Stolové hry: súbory'
    FROM komponenty k
    JOIN (
      SELECT 'stolove_hry.pole.subor' AS kluc, 'Nahrať súbor' AS text
      UNION ALL SELECT 'stolove_hry.subor_popis', 'Obrázky a PDF najviac {velkost}. Súbor alebo adresa, stačí jedno.'
      UNION ALL SELECT 'stolove_hry.chyba_subor', 'Súbor sa nepodarilo uložiť. Povolené sú obrázky a PDF najviac {velkost}.'
    ) v
   WHERE k.kod = 'stolove_hry';
UPDATE texty SET parametre = 'velkost' WHERE kluc IN ('stolove_hry.subor_popis', 'stolove_hry.chyba_subor');
