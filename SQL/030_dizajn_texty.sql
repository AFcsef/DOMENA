-- HRAME_STOLOVE_HRY – krok 030: texty nového dizajnu (hlavná stránka, skupina v menu)
-- Aktualizované: 23. 12. 2026 (AFCSEF-PC). Schválený dizajn (Martin: "aplikuj dizain").

UPDATE texty SET text = 'Vitajte medzi stolovými hrami', predvoleny_text = 'Vitajte medzi stolovými hrami' WHERE kluc = 'uvod.nadpis' AND jazyk = 'sk';

UPDATE texty SET text = 'Obsah hlavnej stránky pribudne neskôr.', predvoleny_text = 'Obsah hlavnej stránky pribudne neskôr.' WHERE kluc = 'uvod.text' AND jazyk = 'sk';

INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, max_dlzka, popis)
  SELECT id, 'jadro.menu.sprava', 'text', 'Správa', 'Správa', 40, 'Nadpis skupiny odkazov správy v menu' FROM komponenty WHERE kod = 'jadro';