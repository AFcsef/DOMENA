-- 048: osobná voľba, kde otvárať externé odkazy (Martin: "eksterne odkazy otvarat v tomto vebe alebo v novej karte na vyber default v inej karte")
SET NAMES utf8mb4;
ALTER TABLE pouzivatelia_vzhlad ADD COLUMN IF NOT EXISTS odkazy_nova_karta TINYINT(1) NOT NULL DEFAULT 1 AFTER animacie;

DROP PROCEDURE IF EXISTS sp_vzhlad_osobny_nacitaj;

CREATE PROCEDURE sp_vzhlad_osobny_nacitaj(IN p_id_konajuci INT UNSIGNED)
BEGIN
  SELECT rezim, velkost, hustota, farba, animacie, odkazy_nova_karta FROM pouzivatelia_vzhlad WHERE id_pouzivatelia = p_id_konajuci;
END;

DROP PROCEDURE IF EXISTS sp_vzhlad_osobny_zmen;

CREATE PROCEDURE sp_vzhlad_osobny_zmen(
  IN p_id_konajuci INT UNSIGNED,
  IN p_rezim       VARCHAR(20),
  IN p_velkost     VARCHAR(20),
  IN p_hustota     VARCHAR(20),
  IN p_farba       VARCHAR(20),
  IN p_animacie    TINYINT,
  IN p_odkazy      TINYINT
)
BEGIN
  IF p_id_konajuci IS NULL OR NOT EXISTS (SELECT 1 FROM pouzivatelia WHERE id = p_id_konajuci AND aktivny = 1) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRISTUP_ZAMIETNUTY';
  END IF;
  IF (p_rezim IS NOT NULL AND p_rezim NOT IN ('svetly','tmavy','system'))
     OR (p_velkost IS NOT NULL AND p_velkost NOT IN ('mala','bezna','velka'))
     OR (p_hustota IS NOT NULL AND p_hustota NOT IN ('kompaktna','bezna','vzdusna'))
     OR (p_farba IS NOT NULL AND (p_farba NOT IN ('indigova','modra','tyrkysova','zelena','vinova','cervena','fialova','hneda')
          OR NOT EXISTS (SELECT 1 FROM vzhlad WHERE id = 1 AND FIND_IN_SET(p_farba, povolene_farby) > 0)))
     OR p_animacie IS NULL OR p_animacie NOT IN (0, 1)
     OR p_odkazy IS NULL OR p_odkazy NOT IN (0, 1)
  THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  INSERT INTO pouzivatelia_vzhlad (id_pouzivatelia, rezim, velkost, hustota, farba, animacie, odkazy_nova_karta)
    VALUES (p_id_konajuci, p_rezim, p_velkost, p_hustota, p_farba, p_animacie, p_odkazy)
    ON DUPLICATE KEY UPDATE rezim = p_rezim, velkost = p_velkost, hustota = p_hustota, farba = p_farba, animacie = p_animacie, odkazy_nova_karta = p_odkazy, zmenene_o = NOW();
END;

INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, max_dlzka, popis)
  SELECT texty.id_komponenty, v.kluc, 'text', v.text, v.text, 100, v.popis
    FROM texty
    JOIN (
      SELECT 'vzhlad.pole_odkazy' AS kluc, 'Externé odkazy otvárať' AS text, 'Môj vzhľad: voľba pre externé odkazy' AS popis
      UNION ALL SELECT 'vzhlad.odkazy.nova', 'V novej karte', 'Môj vzhľad: externé odkazy, voľba'
      UNION ALL SELECT 'vzhlad.odkazy.tato', 'V tejto karte', 'Môj vzhľad: externé odkazy, voľba'
    ) v
   WHERE texty.kluc = 'vzhlad.pole_animacie';