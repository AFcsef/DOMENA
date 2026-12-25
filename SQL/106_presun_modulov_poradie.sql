-- 106: presúvanie modulov myšou hore/dole a medzi záložkami (poradie podľa miesta pustenia)
SET NAMES utf8mb4;
UPDATE texty SET text = 'Modul ťahajte myšou (na telefóne za bodky) hore a dole, na iný modul, na nadpis záložky alebo na „Nová záložka“. Dajú sa použiť aj šípky.',
       predvoleny_text = 'Modul ťahajte myšou (na telefóne za bodky) hore a dole, na iný modul, na nadpis záložky alebo na „Nová záložka“. Dajú sa použiť aj šípky.'
 WHERE kluc = 'moduly.rozlozenie_navod';
INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, parametre, max_dlzka, popis)
  SELECT id_komponenty, 'moduly.zalozka_pred', typ, 'záložka pred: {nazov}', 'záložka pred: {nazov}', 'nazov', max_dlzka, popis
    FROM texty WHERE kluc = 'moduly.vlozit_pred' AND jazyk = 'sk';
CREATE OR REPLACE PROCEDURE sp_komponenty_nastav_zobrazenie(IN p_id_konajuci INT UNSIGNED, IN p_kod VARCHAR(40),
  IN p_zobrazenie VARCHAR(10), IN p_hostitel VARCHAR(40), IN p_nazov VARCHAR(100), IN p_posun TINYINT, IN p_pred VARCHAR(40))
BEGIN
  DECLARE v_id, v_hostitel, v_sused INT UNSIGNED DEFAULT NULL;
  DECLARE v_poradie SMALLINT UNSIGNED;
  SET v_id = (SELECT id FROM komponenty WHERE kod = p_kod AND systemovy = 0 FOR UPDATE);
  IF v_id IS NULL OR p_zobrazenie IS NULL OR p_zobrazenie NOT IN ('zalozka', 'sucast', 'pred', 'za')
     OR CHAR_LENGTH(IFNULL(p_nazov, '')) > 40 OR IFNULL(p_posun, 0) NOT IN (-1, 0, 1) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  IF p_id_konajuci IS NULL OR fn_ma_pravo(p_id_konajuci, 'nastavenia.rozlozenie') = 0 THEN
    CALL sp_audit_zapis(p_id_konajuci, 'modul.zmena_zobrazenia', 'komponenty', v_id, NULL, 0);
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRISTUP_ZAMIETNUTY';
  END IF;
  IF p_zobrazenie <> 'zalozka' THEN
    -- druhý modul musí mať vlastnú záložku a modul, na ktorom sú iné moduly, sa nedá vnoriť
    SET v_hostitel = (SELECT id FROM komponenty WHERE kod = p_hostitel AND systemovy = 0 AND zobrazenie = 'zalozka' AND id <> v_id);
    IF v_hostitel IS NULL OR EXISTS (SELECT 1 FROM komponenty WHERE id_komponenty_hostitel = v_id) THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
    END IF;
  END IF;
  UPDATE komponenty SET zobrazenie = p_zobrazenie, id_komponenty_hostitel = v_hostitel, nazov_zalozky = NULLIF(TRIM(IFNULL(p_nazov, '')), '') WHERE id = v_id;
  IF IFNULL(p_posun, 0) <> 0 THEN
    SET @i = 0;
    UPDATE komponenty SET poradie = (@i := @i + 10) WHERE systemovy = 0 ORDER BY poradie, nazov;
    SET v_poradie = (SELECT poradie FROM komponenty WHERE id = v_id);
    SET v_sused = (SELECT id FROM komponenty WHERE systemovy = 0 AND poradie = v_poradie + p_posun * 10);
    IF v_sused IS NOT NULL THEN
      UPDATE komponenty SET poradie = v_poradie + p_posun * 10 WHERE id = v_id;
      UPDATE komponenty SET poradie = v_poradie WHERE id = v_sused;
    END IF;
  END IF;
  -- pustenie myšou: '*' = na koniec, inak pred zadaný modul
  IF p_pred IS NOT NULL AND p_pred <> p_kod THEN
    SET @i = 0;
    UPDATE komponenty SET poradie = (@i := @i + 10) WHERE systemovy = 0 ORDER BY poradie, nazov;
    SET v_poradie = IF(p_pred = '*', (SELECT MAX(poradie) + 10 FROM komponenty WHERE systemovy = 0),
                                     (SELECT poradie - 5 FROM komponenty WHERE kod = p_pred AND systemovy = 0));
    IF v_poradie IS NULL THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
    END IF;
    UPDATE komponenty SET poradie = v_poradie WHERE id = v_id;
  END IF;
  CALL sp_audit_zapis(p_id_konajuci, 'modul.zmena_zobrazenia', 'komponenty', v_id, NULL, 1);
END;
