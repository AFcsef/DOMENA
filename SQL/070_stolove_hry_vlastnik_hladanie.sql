-- 070: filter Vlastník s hľadaním (Martin 24. 12. "Spust"); ponuka až 500 mien
SET NAMES utf8mb4;

DROP PROCEDURE IF EXISTS sp_stolove_hry_vlastnici;

CREATE PROCEDURE sp_stolove_hry_vlastnici(IN p_id_konajuci INT UNSIGNED)
BEGIN
  IF p_id_konajuci IS NULL OR fn_ma_pravo(p_id_konajuci, 'stolove_hry.zobrazit') = 0 THEN
    CALL sp_stolove_hry_zakaz(p_id_konajuci, 'stolove_hry.vlastnici', NULL);
  END IF;
  SELECT u.id, IFNULL(NULLIF(u.zobrazene_meno, ''), u.prihlasovacie_meno) AS meno, COUNT(*) AS pocet
    FROM stolove_hry_pouzivatelia o
    JOIN pouzivatelia u ON u.id = o.id_pouzivatelia AND u.aktivny = 1
    JOIN stolove_hry h ON h.id = o.id_stolove_hry
   WHERE o.mam = 1 AND fn_stolove_hry_vidi(p_id_konajuci, h.stav, h.id_pouzivatelia_vytvoril) = 1
   GROUP BY u.id
   ORDER BY meno
   LIMIT 500;
END;

UPDATE texty SET text = 'Vlastník', predvoleny_text = 'Vlastník' WHERE kluc = 'stolove_hry.vlastnici';

INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, max_dlzka, popis)
  SELECT k.id, v.kluc, 'text', v.text, v.text, 200, 'Stolové hry: filter vlastníkov'
    FROM komponenty k
    JOIN (
      SELECT 'stolove_hry.vlastnici_hladat' AS kluc, 'Hľadať meno' AS text
      UNION ALL SELECT 'stolove_hry.vlastnici_nikto', 'Žiadne meno nevyhovuje'
    ) v
   WHERE k.kod = 'stolove_hry';
