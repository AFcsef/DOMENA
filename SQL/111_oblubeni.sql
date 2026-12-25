-- 111: obľúbení používatelia vo filtri vlastníkov (hviezdička pri mene)
SET NAMES utf8mb4;

CREATE TABLE IF NOT EXISTS stolove_hry_oblubeni (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
  id_pouzivatelia INT UNSIGNED NOT NULL,
  id_pouzivatelia_oblubeny INT UNSIGNED NOT NULL,
  vytvorene DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  upravene DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  UNIQUE KEY uq_stolove_hry_oblubeni (id_pouzivatelia, id_pouzivatelia_oblubeny),
  CONSTRAINT fk_stolove_hry_oblubeni_kto FOREIGN KEY (id_pouzivatelia) REFERENCES pouzivatelia (id) ON DELETE CASCADE,
  CONSTRAINT fk_stolove_hry_oblubeni_koho FOREIGN KEY (id_pouzivatelia_oblubeny) REFERENCES pouzivatelia (id) ON DELETE CASCADE
);

CREATE OR REPLACE PROCEDURE sp_stolove_hry_oblubeny_uloz(IN p_id_konajuci INT UNSIGNED, IN p_id_oblubeny INT UNSIGNED, IN p_zapnute TINYINT)
BEGIN
  IF p_id_konajuci IS NULL OR fn_ma_pravo(p_id_konajuci, 'stolove_hry.filter_vlastnikov') = 0 THEN
    CALL sp_stolove_hry_zakaz(p_id_konajuci, 'stolove_hry.oblubeny', NULL);
  END IF;
  IF p_zapnute = 1 THEN
    INSERT IGNORE INTO stolove_hry_oblubeni (id_pouzivatelia, id_pouzivatelia_oblubeny)
      SELECT p_id_konajuci, u.id FROM pouzivatelia u WHERE u.id = p_id_oblubeny AND u.aktivny = 1 AND u.id <> p_id_konajuci;
  ELSE
    DELETE FROM stolove_hry_oblubeni WHERE id_pouzivatelia = p_id_konajuci AND id_pouzivatelia_oblubeny = p_id_oblubeny;
  END IF;
END;

CREATE OR REPLACE PROCEDURE sp_stolove_hry_vlastnici(IN p_id_konajuci INT UNSIGNED)
BEGIN
  IF p_id_konajuci IS NULL OR fn_ma_pravo(p_id_konajuci, 'stolove_hry.filter_vlastnikov') = 0 THEN
    CALL sp_stolove_hry_zakaz(p_id_konajuci, 'stolove_hry.vlastnici', NULL);
  END IF;
  SELECT u.id, IFNULL(NULLIF(u.zobrazene_meno, ''), u.prihlasovacie_meno) AS meno, CAST(SUM(o.mam = 1) AS UNSIGNED) AS pocet,
         EXISTS (SELECT 1 FROM stolove_hry_oblubeni f WHERE f.id_pouzivatelia = p_id_konajuci AND f.id_pouzivatelia_oblubeny = u.id) AS oblubeny
    FROM stolove_hry_pouzivatelia o
    JOIN pouzivatelia u ON u.id = o.id_pouzivatelia AND u.aktivny = 1
    JOIN stolove_hry h ON h.id = o.id_stolove_hry
   WHERE (o.mam = 1 OR o.chcem = 1) AND fn_stolove_hry_vidi(p_id_konajuci, h.stav, h.id_pouzivatelia_vytvoril) = 1
     AND (u.id = p_id_konajuci OR fn_stolove_hry_zbierka_verejna(u.id) = 1)
   GROUP BY u.id
   ORDER BY oblubeny DESC, meno
   LIMIT 500;
END;

INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, parametre, max_dlzka, popis)
  SELECT k.id, v.kluc, 'text', v.text, v.text, NULL, 200, 'Stolové hry: obľúbení vo filtri'
    FROM komponenty k
    JOIN (
          SELECT 'stolove_hry.oblubeni' AS kluc, 'Obľúbení' AS text
UNION ALL SELECT 'stolove_hry.oblubeny_pridat', 'Pridať k obľúbeným'
UNION ALL SELECT 'stolove_hry.oblubeny_odobrat', 'Odobrať z obľúbených'
    ) v
   WHERE k.kod = 'stolove_hry' AND NOT EXISTS (SELECT 1 FROM texty t WHERE t.kluc = v.kluc);
