-- HRAME_STOLOVE_HRY – krok 017d (NÁVRH, NESPÚŠŤAŤ bez schválenia): text pre rolu bez oprávnení
-- Aktualizované: 22. 12. 2026 (AFCSEF-PC)
-- Jeden nový text; použije sa v e-maile o zmene roly aj v detaile používateľa, keď rola nemá žiadne právo.
-- Rovnaké znenie v tabuľke zatiaľ nie je (overené), pravidlo zjednotenia je splnené.

INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, parametre, povinne_parametre, max_dlzka, popis) VALUES
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'detail.ziadne_opravnenia', 'text', 'Žiadne oprávnenia.', 'Žiadne oprávnenia.', NULL, NULL, 100, 'Zoznam práv používateľa je prázdny (e-mail o zmene roly aj detail používateľa)');