-- 077: tlačidlo Vrátiť zmeny v editore hry (Martin 24. 12.)
SET NAMES utf8mb4;

INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, max_dlzka, popis)
  SELECT k.id, v.kluc, 'text', v.hodnota, v.hodnota, 200, 'Stolové hry: editor'
    FROM komponenty k
    JOIN (SELECT 'stolove_hry.vratit_zmeny' AS kluc, 'Vrátiť zmeny' AS hodnota
          UNION ALL SELECT 'stolove_hry.vratit_potvrdenie', 'Vrátiť formulár do stavu, v akom bol po otvorení stránky?') v
   WHERE k.kod = 'stolove_hry';
