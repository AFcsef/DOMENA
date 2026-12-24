-- 067: ponuka komponentov: najprv z tej istej hry, jej základnej hry a rozšírení, potom ostatné (Martin 24. 12.)
SET NAMES utf8mb4;

DROP PROCEDURE IF EXISTS sp_stolove_hry_komponenty_ponuka;

CREATE PROCEDURE sp_stolove_hry_komponenty_ponuka(IN p_id_konajuci INT UNSIGNED, IN p_id_hry INT UNSIGNED)
BEGIN
  CALL sp_stolove_hry_over_citat(p_id_konajuci, p_id_hry);
  WITH rodina AS (
    SELECT p_id_hry AS id
    UNION SELECT id_stolove_hry FROM stolove_hry_vazby WHERE id_stolove_hry_rozsirenie = p_id_hry
    UNION SELECT id_stolove_hry_rozsirenie FROM stolove_hry_vazby WHERE id_stolove_hry = p_id_hry
    UNION SELECT s.id_stolove_hry_rozsirenie FROM stolove_hry_vazby z JOIN stolove_hry_vazby s ON s.id_stolove_hry = z.id_stolove_hry WHERE z.id_stolove_hry_rozsirenie = p_id_hry
  )
  SELECT k.nazov, MAX(IF(r.id IS NULL, 0, 1)) AS z_rodiny
    FROM stolove_hry_komponenty k
    JOIN stolove_hry h ON h.id = k.id_stolove_hry
    LEFT JOIN rodina r ON r.id = k.id_stolove_hry
   WHERE k.druh = 'polozka' AND fn_stolove_hry_vidi(p_id_konajuci, h.stav, h.id_pouzivatelia_vytvoril) = 1
   GROUP BY k.nazov
   ORDER BY z_rodiny DESC, k.nazov
   LIMIT 1000;
END;

INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, max_dlzka, popis)
  SELECT k.id, v.kluc, 'text', v.text, v.text, 200, 'Stolové hry: ponuka komponentov'
    FROM komponenty k
    JOIN (
      SELECT 'stolove_hry.ponuka.existujuci' AS kluc, 'vybrať existujúci komponent' AS text
      UNION ALL SELECT 'stolove_hry.ponuka.tato', 'Z tejto hry a jej rozšírení'
      UNION ALL SELECT 'stolove_hry.ponuka.ostatne', 'Ostatné komponenty'
    ) v
   WHERE k.kod = 'stolove_hry';

UPDATE texty SET text = 'Patrí k základnej hre', predvoleny_text = 'Patrí k základnej hre' WHERE kluc = 'stolove_hry.pole.zakladna';
