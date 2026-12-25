-- 097: správa modulov ukazuje odoberateľné moduly so zapnutím a vypnutím (vlastné právo <kod>.aktivovat); texty ľavej lišty
SET NAMES utf8mb4;
INSERT INTO prava (id_komponenty, kod, nazov, akcia, poradie, popis)
  SELECT id, CONCAT(kod, '.aktivovat'), 'Zapnúť a vypnúť modul', 'osobitne', 95, 'Zapnutie alebo vypnutie celého modulu v správe modulov. Údaje modulu ostanú zachované.' FROM komponenty WHERE systemovy = 0;
INSERT IGNORE INTO role_prava (id_role, id_prava) SELECT r.id, p.id FROM role r JOIN prava p ON p.kod LIKE '%.aktivovat' WHERE r.kod = 'admin';

CREATE OR REPLACE PROCEDURE sp_komponenty_aktivne()
BEGIN
  SELECT kod FROM komponenty WHERE aktivny = 1;
END;

CREATE OR REPLACE PROCEDURE sp_komponenty_moduly(IN p_id_konajuci INT UNSIGNED)
BEGIN
  SELECT kod, nazov, popis, aktivny, fn_ma_pravo(p_id_konajuci, CONCAT(kod, '.aktivovat')) AS moze
    FROM komponenty WHERE systemovy = 0 ORDER BY poradie, nazov;
END;

CREATE OR REPLACE PROCEDURE sp_komponenty_nastav_aktivny(IN p_id_konajuci INT UNSIGNED, IN p_kod VARCHAR(40), IN p_aktivny TINYINT)
BEGIN
  DECLARE v_id INT UNSIGNED DEFAULT NULL;
  SET v_id = (SELECT id FROM komponenty WHERE kod = p_kod AND systemovy = 0 FOR UPDATE);
  IF v_id IS NULL OR p_aktivny IS NULL OR p_aktivny NOT IN (0, 1) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  IF p_id_konajuci IS NULL OR fn_ma_pravo(p_id_konajuci, CONCAT(p_kod, '.aktivovat')) = 0 THEN
    CALL sp_audit_zapis(p_id_konajuci, 'modul.zmena_stavu', 'komponenty', v_id, NULL, 0);
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRISTUP_ZAMIETNUTY';
  END IF;
  UPDATE komponenty SET aktivny = p_aktivny WHERE id = v_id;
  CALL sp_audit_zapis(p_id_konajuci, IF(p_aktivny = 1, 'modul.zapnuty', 'modul.vypnuty'), 'komponenty', v_id, NULL, 1);
END;

INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, max_dlzka, popis)
  SELECT id_komponenty, 'jadro.lista.zbalit', typ, 'Zbaliť lištu', 'Zbaliť lištu', 100, 'Tlačidlo ľavej lišty' FROM texty WHERE kluc = 'jadro.zaklad.menu_popis' AND jazyk = 'sk' AND verzia = 1;
INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, max_dlzka, popis)
  SELECT id_komponenty, 'jadro.lista.rozbalit', typ, 'Rozbaliť lištu', 'Rozbaliť lištu', 100, 'Tlačidlo ľavej lišty' FROM texty WHERE kluc = 'jadro.zaklad.menu_popis' AND jazyk = 'sk' AND verzia = 1;
INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, max_dlzka, popis)
  SELECT id_komponenty, 'moduly.zapnuty', typ, 'Modul je zapnutý', 'Modul je zapnutý', 100, 'Správa modulov' FROM texty WHERE kluc = 'jadro.zaklad.menu_popis' AND jazyk = 'sk' AND verzia = 1;
INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, max_dlzka, popis)
  SELECT id_komponenty, 'moduly.vypnuty', typ, 'vypnutý', 'vypnutý', 100, 'Správa modulov' FROM texty WHERE kluc = 'jadro.zaklad.menu_popis' AND jazyk = 'sk' AND verzia = 1;
INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, max_dlzka, popis)
  SELECT id_komponenty, 'moduly.vypnutie_popis', typ, 'Vypnutý modul sa nikomu nezobrazuje. Údaje ostanú zachované.', 'Vypnutý modul sa nikomu nezobrazuje. Údaje ostanú zachované.', 200, 'Správa modulov' FROM texty WHERE kluc = 'jadro.zaklad.menu_popis' AND jazyk = 'sk' AND verzia = 1;