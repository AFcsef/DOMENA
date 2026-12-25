-- 120: pri trvalom zmazaní hry sa mazajú aj nahraté súbory, ktoré už nič nepoužíva
SET NAMES utf8mb4;

CREATE OR REPLACE PROCEDURE sp_stolove_hry_subory_hry(IN p_id_konajuci INT UNSIGNED, IN p_id_hry INT UNSIGNED)
BEGIN
  IF p_id_konajuci IS NULL OR fn_ma_pravo(p_id_konajuci, 'stolove_hry.zmazat') = 0 THEN
    CALL sp_stolove_hry_zakaz(p_id_konajuci, 'stolove_hry.subory_hry', p_id_hry);
  END IF;
  SELECT DISTINCT p.cesta
    FROM stolove_hry_prilohy p JOIN stolove_hry h ON h.id = p.id_stolove_hry
   WHERE (h.id = p_id_hry OR h.id_stolove_hry_povodna = p_id_hry) AND p.ulozisko = 'server';
END;

CREATE OR REPLACE PROCEDURE sp_stolove_hry_subor_volny(IN p_id_konajuci INT UNSIGNED, IN p_cesta VARCHAR(600), IN p_nazov VARCHAR(80))
BEGIN
  IF p_id_konajuci IS NULL OR fn_ma_pravo(p_id_konajuci, 'stolove_hry.zmazat') = 0 THEN
    CALL sp_stolove_hry_zakaz(p_id_konajuci, 'stolove_hry.subor_volny', NULL);
  END IF;
  -- súbor je voľný, ak ho nemá žiadna hra, kópia, zmazaná hra ani záznam v histórii verzií
  SELECT IF(EXISTS (SELECT 1 FROM stolove_hry_prilohy WHERE cesta = p_cesta)
         OR EXISTS (SELECT 1 FROM stolove_hry_verzie WHERE INSTR(zmeny, p_nazov) > 0), 0, 1) AS volny;
END;