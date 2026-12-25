-- 087: počet hier a rozšírení na hlavnej stránke (Martin 25. 12.); počíta sa len to, čo si pozerajúci smie pozrieť
SET NAMES utf8mb4;

CREATE OR REPLACE PROCEDURE sp_stolove_hry_pocty(IN p_id_konajuci INT UNSIGNED)
BEGIN
  IF IF(p_id_konajuci IS NULL, fn_stolove_hry_verejne(), fn_ma_pravo(p_id_konajuci, 'stolove_hry.zobrazit')) = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRISTUP_ZAMIETNUTY';
  END IF;
  SELECT IFNULL(SUM(typ IN (1, 3)), 0) AS hry, IFNULL(SUM(typ IN (2, 4)), 0) AS rozsirenia
    FROM stolove_hry WHERE fn_stolove_hry_vidi(p_id_konajuci, stav, id_pouzivatelia_vytvoril) = 1;
END;

INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, parametre, max_dlzka, popis)
  SELECT k.id, 'stolove_hry.pocty', 'text', v.hodnota, v.hodnota, 'hry,rozsirenia', 200, 'Stolové hry: počty na hlavnej stránke'
    FROM komponenty k JOIN (SELECT 'Hry: {hry}, rozšírenia: {rozsirenia}' AS hodnota) v
   WHERE k.kod = 'stolove_hry';
