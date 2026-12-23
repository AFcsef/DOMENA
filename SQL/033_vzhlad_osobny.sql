-- HRAME_STOLOVE_HRY – krok 033: osobné nastavenia vzhľadu a farby, ktoré správca povolí používateľom
-- Aktualizované: 23. 12. 2026 (AFCSEF-PC). Schválené (Martin: "navrhni osobne nastavenia pre pouzivatelov", "ok zarad").

ALTER TABLE vzhlad
  ADD COLUMN povolene_farby SET('indigova','modra','tyrkysova','zelena','vinova','cervena','fialova','hneda') NOT NULL
    DEFAULT 'indigova,modra,tyrkysova,zelena,vinova,cervena,fialova,hneda' AFTER hustota;

CREATE TABLE pouzivatelia_vzhlad (
  id_pouzivatelia  INT UNSIGNED NOT NULL,
  rezim            ENUM('svetly','tmavy','system') NULL DEFAULT NULL,
  velkost          ENUM('mala','bezna','velka') NULL DEFAULT NULL,
  hustota          ENUM('kompaktna','bezna','vzdusna') NULL DEFAULT NULL,
  farba            ENUM('indigova','modra','tyrkysova','zelena','vinova','cervena','fialova','hneda') NULL DEFAULT NULL,
  animacie         TINYINT(1) NOT NULL DEFAULT 1,
  zmenene_o        DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id_pouzivatelia),
  CONSTRAINT fk_pouzivatelia_vzhlad FOREIGN KEY (id_pouzivatelia) REFERENCES pouzivatelia (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

DROP PROCEDURE IF EXISTS sp_vzhlad_nacitaj;

CREATE PROCEDURE sp_vzhlad_nacitaj ()
BEGIN
  SELECT farba, pozadie, rezim, pismo, velkost, zaoblenie, hustota, povolene_farby, logo IS NOT NULL AS ma_logo, verzia FROM vzhlad WHERE id = 1;
END;

CREATE PROCEDURE sp_vzhlad_farby_povol (
  IN p_id_konajuci INT UNSIGNED,
  IN p_farby       VARCHAR(200)
)
BEGIN
  DECLARE v_pred VARCHAR(200);

  IF p_id_konajuci IS NULL OR fn_ma_pravo(p_id_konajuci, 'vzhlad.upravit') = 0 THEN
    CALL sp_audit_zapis(p_id_konajuci, 'vzhlad.farby', 'vzhlad', 1, NULL, 0);
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRISTUP_ZAMIETNUTY';
  END IF;
  IF p_farby IS NULL OR p_farby NOT REGEXP '^((indigova|modra|tyrkysova|zelena|vinova|cervena|fialova|hneda)(,|$))*$' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  SELECT povolene_farby INTO v_pred FROM vzhlad WHERE id = 1 FOR UPDATE;
  UPDATE vzhlad SET povolene_farby = p_farby WHERE id = 1;
  IF (SELECT povolene_farby FROM vzhlad WHERE id = 1) <> v_pred THEN
    CALL sp_audit_zapis(p_id_konajuci, 'vzhlad.farby', 'vzhlad', 1, CONCAT(v_pred, ' -> ', p_farby), 1);
  END IF;
END;

-- Len vlastné nastavenie konajúceho; cudzie sa nedá čítať ani meniť.
CREATE PROCEDURE sp_vzhlad_osobny_nacitaj (
  IN p_id_konajuci INT UNSIGNED
)
BEGIN
  SELECT rezim, velkost, hustota, farba, animacie FROM pouzivatelia_vzhlad WHERE id_pouzivatelia = p_id_konajuci;
END;

CREATE PROCEDURE sp_vzhlad_osobny_zmen (
  IN p_id_konajuci INT UNSIGNED,
  IN p_rezim       VARCHAR(20),
  IN p_velkost     VARCHAR(20),
  IN p_hustota     VARCHAR(20),
  IN p_farba       VARCHAR(20),
  IN p_animacie    TINYINT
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
  THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  INSERT INTO pouzivatelia_vzhlad (id_pouzivatelia, rezim, velkost, hustota, farba, animacie)
    VALUES (p_id_konajuci, p_rezim, p_velkost, p_hustota, p_farba, p_animacie)
    ON DUPLICATE KEY UPDATE rezim = p_rezim, velkost = p_velkost, hustota = p_hustota, farba = p_farba, animacie = p_animacie, zmenene_o = NOW();
END;

INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, max_dlzka, popis)
  SELECT k.id, v.kluc, v.typ, v.text, v.text, v.max_dlzka, v.popis
    FROM komponenty k
    JOIN (
      SELECT 'vzhlad.pole_povolene' AS kluc, 'text' AS typ, 'Farby, z ktorých si môžu vyberať používatelia' AS text, 80 AS max_dlzka, 'Nadpis zoznamu farieb' AS popis
      UNION ALL SELECT 'vzhlad.osobny_popis', 'text', 'Platí len pre váš účet, na počítači aj na telefóne.', 200, 'Vysvetlenie na osobnej stránke'
      UNION ALL SELECT 'vzhlad.podla_webu', 'text', 'Podľa webu', 40, 'Voľba: použiť nastavenie webu'
      UNION ALL SELECT 'vzhlad.pole_animacie', 'text', 'Animácie', 40, 'Popis poľa'
      UNION ALL SELECT 'vzhlad.animacie.zapnute', 'text', 'Zapnuté', 40, 'Voľba animácií'
      UNION ALL SELECT 'vzhlad.animacie.vypnute', 'text', 'Vypnuté', 40, 'Voľba animácií'
      UNION ALL SELECT 'vzhlad.farba.indigova', 'text', 'Indigová', 40, 'Názov farby'
      UNION ALL SELECT 'vzhlad.farba.modra', 'text', 'Modrá', 40, 'Názov farby'
      UNION ALL SELECT 'vzhlad.farba.tyrkysova', 'text', 'Tyrkysová', 40, 'Názov farby'
      UNION ALL SELECT 'vzhlad.farba.zelena', 'text', 'Zelená', 40, 'Názov farby'
      UNION ALL SELECT 'vzhlad.farba.vinova', 'text', 'Vínová', 40, 'Názov farby'
      UNION ALL SELECT 'vzhlad.farba.cervena', 'text', 'Červená', 40, 'Názov farby'
      UNION ALL SELECT 'vzhlad.farba.fialova', 'text', 'Fialová', 40, 'Názov farby'
      UNION ALL SELECT 'vzhlad.farba.hneda', 'text', 'Hnedá', 40, 'Názov farby'
    ) v ON k.kod = 'vzhlad';
