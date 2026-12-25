-- 113: texty modulu sa nesmú orezať (modul Hry ich má už viac ako 200)
SET NAMES utf8mb4;

CREATE OR REPLACE PROCEDURE sp_texty_nacitaj(IN p_jazyk CHAR(2), IN p_predpona VARCHAR(60))
BEGIN
  IF p_jazyk IS NULL OR p_jazyk NOT REGEXP '(?-i)^[a-z]{2}$'
     OR p_predpona IS NULL OR p_predpona NOT REGEXP '(?-i)^[a-z0-9_.]{1,60}$' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  SELECT kluc, IF(text = '', predvoleny_text, text) AS text, typ
    FROM texty
   WHERE jazyk = p_jazyk AND aktivny = 1
     AND LEFT(kluc, CHAR_LENGTH(p_predpona)) = p_predpona
   ORDER BY kluc
   LIMIT 2000;
END;
