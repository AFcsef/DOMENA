-- 108: pri hre môže byť zapnuté najviac jedno z „Mám“ a „Chcem“; kde boli obe, ostáva „Mám“
SET NAMES utf8mb4;
UPDATE stolove_hry_pouzivatelia SET chcem = 0 WHERE mam = 1 AND chcem = 1;
ALTER TABLE stolove_hry_pouzivatelia ADD CONSTRAINT ck_stolove_hry_mam_alebo_chcem CHECK (NOT (mam = 1 AND chcem = 1));

CREATE OR REPLACE PROCEDURE sp_stolove_hry_mam_chcem(IN p_id_konajuci INT UNSIGNED, IN p_id_hry INT UNSIGNED, IN p_mam TINYINT, IN p_chcem TINYINT)
BEGIN
  CALL sp_stolove_hry_over_citat(p_id_konajuci, p_id_hry);
  IF p_mam NOT IN (0, 1) OR p_chcem NOT IN (0, 1) OR p_mam IS NULL OR p_chcem IS NULL OR (p_mam = 1 AND p_chcem = 1) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  INSERT INTO stolove_hry_pouzivatelia (id_stolove_hry, id_pouzivatelia, mam, chcem)
    VALUES (p_id_hry, p_id_konajuci, p_mam, p_chcem)
    ON DUPLICATE KEY UPDATE mam = p_mam, chcem = p_chcem;
END;
