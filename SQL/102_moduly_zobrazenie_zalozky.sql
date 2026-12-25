-- 102: zobrazenie modulu (vlastná záložka, súčasť iného modulu, na jeho stránke pred alebo za ním), názov a poradie
SET NAMES utf8mb4;

ALTER TABLE komponenty
  ADD COLUMN zobrazenie ENUM('zalozka','sucast','pred','za') NOT NULL DEFAULT 'zalozka',
  ADD COLUMN id_komponenty_hostitel INT UNSIGNED NULL,
  ADD COLUMN nazov_zalozky VARCHAR(40) NULL,
  ADD CONSTRAINT fk_komponenty_hostitel FOREIGN KEY (id_komponenty_hostitel) REFERENCES komponenty (id);

CREATE OR REPLACE PROCEDURE sp_komponenty_moduly(IN p_id_konajuci INT UNSIGNED)
BEGIN
  SELECT k.kod, k.nazov, k.popis, k.aktivny, fn_ma_pravo(p_id_konajuci, CONCAT(k.kod, '.aktivovat')) AS moze,
         k.zobrazenie, h.kod AS hostitel, h.nazov AS hostitel_nazov, k.nazov_zalozky
    FROM komponenty k LEFT JOIN komponenty h ON h.id = k.id_komponenty_hostitel
   WHERE k.systemovy = 0 ORDER BY k.poradie, k.nazov;
END;

CREATE OR REPLACE PROCEDURE sp_komponenty_zalozky()
BEGIN
  SELECT k.kod, IFNULL(k.nazov_zalozky, k.nazov) AS nazov, k.zobrazenie, h.kod AS hostitel
    FROM komponenty k LEFT JOIN komponenty h ON h.id = k.id_komponenty_hostitel
   WHERE k.systemovy = 0 AND k.aktivny = 1 ORDER BY k.poradie, k.nazov;
END;

CREATE OR REPLACE PROCEDURE sp_komponenty_nastav_zobrazenie(IN p_id_konajuci INT UNSIGNED, IN p_kod VARCHAR(40),
  IN p_zobrazenie VARCHAR(10), IN p_hostitel VARCHAR(40), IN p_nazov VARCHAR(100), IN p_posun TINYINT)
BEGIN
  DECLARE v_id, v_hostitel, v_sused INT UNSIGNED DEFAULT NULL;
  DECLARE v_poradie SMALLINT UNSIGNED;
  SET v_id = (SELECT id FROM komponenty WHERE kod = p_kod AND systemovy = 0 FOR UPDATE);
  IF v_id IS NULL OR p_zobrazenie IS NULL OR p_zobrazenie NOT IN ('zalozka', 'sucast', 'pred', 'za')
     OR CHAR_LENGTH(IFNULL(p_nazov, '')) > 40 OR IFNULL(p_posun, 0) NOT IN (-1, 0, 1) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  IF p_id_konajuci IS NULL OR fn_ma_pravo(p_id_konajuci, CONCAT(p_kod, '.aktivovat')) = 0 THEN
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
  CALL sp_audit_zapis(p_id_konajuci, 'modul.zmena_zobrazenia', 'komponenty', v_id, NULL, 1);
END;

INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, parametre, max_dlzka, popis)
  SELECT t.id_komponenty, v.kluc, t.typ, v.text, v.text, v.parametre, 200, 'Správa modulov'
    FROM texty t JOIN (
          SELECT 'moduly.zobrazenie' AS kluc, 'Zobrazenie' AS text, NULL AS parametre
    UNION SELECT 'moduly.zalozka', 'samostatná záložka', NULL
    UNION SELECT 'moduly.sucast', 'súčasť modulu {modul}', 'modul'
    UNION SELECT 'moduly.pred', 'na stránke modulu {modul}, pred ním', 'modul'
    UNION SELECT 'moduly.za', 'na stránke modulu {modul}, za ním', 'modul'
    UNION SELECT 'moduly.zalozka_volba', 'Samostatná záložka', NULL
    UNION SELECT 'moduly.sucast_volba', 'Súčasť iného modulu', NULL
    UNION SELECT 'moduly.pred_volba', 'Na jednej stránke pred iným modulom', NULL
    UNION SELECT 'moduly.za_volba', 'Na jednej stránke za iným modulom', NULL
    UNION SELECT 'moduly.treba_dalsi', 'Ďalšie možnosti sa sprístupnia, keď pribudne druhý modul.', NULL
    UNION SELECT 'moduly.hostitel', 'Ktorý modul', NULL
    UNION SELECT 'moduly.nazov_zalozky', 'Názov záložky', NULL
    UNION SELECT 'moduly.poradie', 'Poradie', NULL
    UNION SELECT 'moduly.poradie_cislo', 'č. {n} z {spolu}', 'n,spolu'
    UNION SELECT 'moduly.hore', 'Posunúť dopredu', NULL
    UNION SELECT 'moduly.dole', 'Posunúť dozadu', NULL
    UNION SELECT 'moduly.bez_zalozky', 'nemá záložku (je to správa webu)', NULL
    UNION SELECT 'moduly.zalozky', 'Moduly', NULL
    UNION SELECT 'moduly.zalozky_popis', 'Záložky sa zobrazia, keď sú aspoň dva moduly so záložkou.', NULL
    ) v
   WHERE t.kluc = 'moduly.zapnuty' AND t.jazyk = 'sk';
