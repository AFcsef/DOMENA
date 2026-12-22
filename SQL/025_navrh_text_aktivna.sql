-- HRAME_STOLOVE_HRY – krok 025 (NÁVRH, NESPÚŠŤAŤ bez schválenia): stĺpec „Aktívna“ v zozname rolí
-- Aktualizované: 22. 12. 2026 (AFCSEF-PC)
-- 1 nový text. Zoznam používateľov a detail používateľa ostávajú pri „Aktívny“.

INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, parametre, povinne_parametre, max_dlzka, popis)
  SELECT id, 'role.stlpec_aktivna', 'text', 'Aktívna', 'Aktívna', NULL, NULL, 100, 'Stĺpec v zozname rolí (ženský rod)'
    FROM komponenty
   WHERE kod = 'pouzivatelia';
