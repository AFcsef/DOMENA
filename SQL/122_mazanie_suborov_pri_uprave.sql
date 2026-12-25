-- 122: nepoužité súbory sa mažú aj po zmazaní jednej prílohy, zrušení kópie a schválení úpravy
SET NAMES utf8mb4;

CREATE OR REPLACE PROCEDURE sp_stolove_hry_subor_volny(IN p_id_konajuci INT UNSIGNED, IN p_cesta VARCHAR(600), IN p_nazov VARCHAR(80))
BEGIN
  IF p_id_konajuci IS NULL OR (fn_ma_pravo(p_id_konajuci, 'stolove_hry.zmazat') = 0 AND fn_ma_pravo(p_id_konajuci, 'stolove_hry.upravit') = 0
     AND fn_ma_pravo(p_id_konajuci, 'stolove_hry.navrhnut') = 0 AND fn_ma_pravo(p_id_konajuci, 'stolove_hry.schvalit') = 0) THEN
    CALL sp_stolove_hry_zakaz(p_id_konajuci, 'stolove_hry.subor_volny', NULL);
  END IF;
  -- súbor je voľný, ak ho nemá žiadna hra ani kópia a nespomína ho história verzií
  SELECT IF(EXISTS (SELECT 1 FROM stolove_hry_prilohy WHERE cesta = p_cesta)
         OR EXISTS (SELECT 1 FROM stolove_hry_verzie WHERE INSTR(zmeny, p_nazov) > 0), 0, 1) AS volny;
END;