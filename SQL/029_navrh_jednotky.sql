-- HRAME_STOLOVE_HRY – krok 029 (NÁVRH, NESPÚŠŤAŤ bez schválenia): skloňovanie jednotiek nastavení
-- Aktualizované: 23. 12. 2026 (AFCSEF-PC)
-- Len texty (15). Údaje v tabuľke nastavenia sa nemenia; tvar vyberá web podľa čísla (src/jadro/Jednotka.php).

INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, parametre, povinne_parametre, max_dlzka, popis)
  SELECT k.id, v.kluc, v.typ, v.text, v.text, v.parametre, v.parametre, v.max_dlzka, v.popis
    FROM komponenty k
    JOIN (
      SELECT 'jednotka.dni.jedna' AS kluc, 'text' AS typ, 'deň' AS text, NULL AS parametre, 30 AS max_dlzka, 'Tvar jednotky pre počet 1' AS popis
      UNION ALL SELECT 'jednotka.dni.malo' AS kluc, 'text' AS typ, 'dni' AS text, NULL AS parametre, 30 AS max_dlzka, 'Tvar jednotky pre počet 2 až 4' AS popis
      UNION ALL SELECT 'jednotka.dni.vela' AS kluc, 'text' AS typ, 'dní' AS text, NULL AS parametre, 30 AS max_dlzka, 'Tvar jednotky pre počet 0 a 5 a viac' AS popis
      UNION ALL SELECT 'jednotka.pokusy.jedna' AS kluc, 'text' AS typ, 'pokus' AS text, NULL AS parametre, 30 AS max_dlzka, 'Tvar jednotky pre počet 1' AS popis
      UNION ALL SELECT 'jednotka.pokusy.malo' AS kluc, 'text' AS typ, 'pokusy' AS text, NULL AS parametre, 30 AS max_dlzka, 'Tvar jednotky pre počet 2 až 4' AS popis
      UNION ALL SELECT 'jednotka.pokusy.vela' AS kluc, 'text' AS typ, 'pokusov' AS text, NULL AS parametre, 30 AS max_dlzka, 'Tvar jednotky pre počet 0 a 5 a viac' AS popis
      UNION ALL SELECT 'jednotka.minuty.jedna' AS kluc, 'text' AS typ, 'minúta' AS text, NULL AS parametre, 30 AS max_dlzka, 'Tvar jednotky pre počet 1' AS popis
      UNION ALL SELECT 'jednotka.minuty.malo' AS kluc, 'text' AS typ, 'minúty' AS text, NULL AS parametre, 30 AS max_dlzka, 'Tvar jednotky pre počet 2 až 4' AS popis
      UNION ALL SELECT 'jednotka.minuty.vela' AS kluc, 'text' AS typ, 'minút' AS text, NULL AS parametre, 30 AS max_dlzka, 'Tvar jednotky pre počet 0 a 5 a viac' AS popis
      UNION ALL SELECT 'jednotka.hodiny.jedna' AS kluc, 'text' AS typ, 'hodina' AS text, NULL AS parametre, 30 AS max_dlzka, 'Tvar jednotky pre počet 1' AS popis
      UNION ALL SELECT 'jednotka.hodiny.malo' AS kluc, 'text' AS typ, 'hodiny' AS text, NULL AS parametre, 30 AS max_dlzka, 'Tvar jednotky pre počet 2 až 4' AS popis
      UNION ALL SELECT 'jednotka.hodiny.vela' AS kluc, 'text' AS typ, 'hodín' AS text, NULL AS parametre, 30 AS max_dlzka, 'Tvar jednotky pre počet 0 a 5 a viac' AS popis
      UNION ALL SELECT 'jednotka.znaky.jedna' AS kluc, 'text' AS typ, 'znak' AS text, NULL AS parametre, 30 AS max_dlzka, 'Tvar jednotky pre počet 1' AS popis
      UNION ALL SELECT 'jednotka.znaky.malo' AS kluc, 'text' AS typ, 'znaky' AS text, NULL AS parametre, 30 AS max_dlzka, 'Tvar jednotky pre počet 2 až 4' AS popis
      UNION ALL SELECT 'jednotka.znaky.vela' AS kluc, 'text' AS typ, 'znakov' AS text, NULL AS parametre, 30 AS max_dlzka, 'Tvar jednotky pre počet 0 a 5 a viac' AS popis
    ) v
   WHERE k.kod = 'nastavenia';
