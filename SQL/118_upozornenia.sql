-- 118: upozornenia pri mene: hry na schválenie (schvaľovateľ) a vrátené na dopracovanie (autor)
SET NAMES utf8mb4;

CREATE OR REPLACE PROCEDURE sp_stolove_hry_upozornenia(IN p_id_konajuci INT UNSIGNED)
BEGIN
  SELECT 'schvalit' AS druh, h.id, h.nazov, h.upravene AS kedy,
         IFNULL(NULLIF(u.zobrazene_meno, ''), u.prihlasovacie_meno) AS autor, COUNT(*) OVER () AS spolu
    FROM stolove_hry h LEFT JOIN pouzivatelia u ON u.id = h.id_pouzivatelia_vytvoril
   WHERE h.stav = 1 AND fn_ma_pravo(p_id_konajuci, 'stolove_hry.schvalit') = 1 AND fn_ma_pravo(p_id_konajuci, 'stolove_hry.zobrazit') = 1
   ORDER BY h.upravene DESC, h.id DESC LIMIT 3;
END;

CREATE OR REPLACE PROCEDURE sp_stolove_hry_vratene(IN p_id_konajuci INT UNSIGNED)
BEGIN
  SELECT 'vratene' AS druh, id, nazov, upravene AS kedy, '' AS autor, COUNT(*) OVER () AS spolu
    FROM stolove_hry
   WHERE id_pouzivatelia_vytvoril = p_id_konajuci AND stav = 0 AND (oznamenie = 2 OR schvalenie_poznamka IS NOT NULL)
     AND fn_ma_pravo(p_id_konajuci, 'stolove_hry.zobrazit') = 1
   ORDER BY upravene DESC, id DESC LIMIT 3;
END;

INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, max_dlzka, popis)
  SELECT k.id, v.kluc, 'text', v.text, v.text, 80, 'Stolové hry: upozornenia pri mene'
    FROM komponenty k
    JOIN (
          SELECT 'stolove_hry.upozornenie_vsetky' AS kluc, 'Zobraziť všetky' AS text
UNION ALL SELECT 'stolove_hry.upozornenie_vratene', 'Vrátené na dopracovanie'
UNION ALL SELECT 'stolove_hry.upozornenie_pocet', 'Čakajúce upozornenia'
    ) v
   WHERE k.kod = 'stolove_hry' AND NOT EXISTS (SELECT 1 FROM texty t WHERE t.kluc = v.kluc);