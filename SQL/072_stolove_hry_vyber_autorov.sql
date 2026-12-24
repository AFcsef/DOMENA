-- 072: editor vyberá zo zoznamov aj autorov a výrobcov (Martin 24. 12.: "co najmenej roboty pre editora nepisem vyberam")
SET NAMES utf8mb4;

DROP PROCEDURE IF EXISTS sp_stolove_hry_nazvy;

CREATE PROCEDURE sp_stolove_hry_nazvy(IN p_id_konajuci INT UNSIGNED, IN p_co VARCHAR(12))
BEGIN
  IF fn_ma_pravo(p_id_konajuci, 'stolove_hry.zobrazit') = 0 THEN
    CALL sp_stolove_hry_zakaz(p_id_konajuci, 'stolove_hry.nazvy', NULL);
  END IF;
  IF p_co = 'komponenty' THEN
    SELECT DISTINCT 0 AS id, k.nazov FROM stolove_hry_komponenty k JOIN stolove_hry h ON h.id = k.id_stolove_hry
     WHERE k.druh = 'polozka' AND fn_stolove_hry_vidi(p_id_konajuci, h.stav, h.id_pouzivatelia_vytvoril) = 1 ORDER BY k.nazov LIMIT 1000;
  ELSEIF p_co = 'autori' THEN
    SELECT DISTINCT a.id, a.nazov FROM stolove_hry_autori a JOIN stolove_hry_hry_autori x ON x.id_stolove_hry_autori = a.id JOIN stolove_hry h ON h.id = x.id_stolove_hry
     WHERE fn_stolove_hry_vidi(p_id_konajuci, h.stav, h.id_pouzivatelia_vytvoril) = 1 ORDER BY a.nazov LIMIT 1000;
  ELSEIF p_co = 'vydavatelia' THEN
    SELECT DISTINCT a.id, a.nazov FROM stolove_hry_vydavatelia a JOIN stolove_hry_hry_vydavatelia x ON x.id_stolove_hry_vydavatelia = a.id JOIN stolove_hry h ON h.id = x.id_stolove_hry
     WHERE fn_stolove_hry_vidi(p_id_konajuci, h.stav, h.id_pouzivatelia_vytvoril) = 1 ORDER BY a.nazov LIMIT 1000;
  ELSE
    SELECT id, nazov FROM stolove_hry h
     WHERE IF(p_co = 'zaklady', h.typ = 1, h.typ <> 1) AND fn_stolove_hry_vidi(p_id_konajuci, h.stav, h.id_pouzivatelia_vytvoril) = 1 ORDER BY nazov LIMIT 1000;
  END IF;
END;

INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, max_dlzka, popis)
  SELECT k.id, 'stolove_hry.vybrat_zo_zapisanych', 'text', 'vybrať zo zapísaných', 'vybrať zo zapísaných', 200, 'Stolové hry: editor'
    FROM komponenty k WHERE k.kod = 'stolove_hry';
