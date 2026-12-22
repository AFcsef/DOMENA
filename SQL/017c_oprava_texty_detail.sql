-- HRAME_STOLOVE_HRY – krok 017c (NÁVRH OPRAVY, NESPÚŠŤAŤ bez schválenia): oprava po 017b
-- Aktualizované: 22. 12. 2026 (AFCSEF-PC)
-- DÔVOD: test zjednotenia textov našiel, že `detail.rola_nova` („Nová rola“) má rovnaké znenie ako existujúci `role.formular_nova` – porušuje pravidlo zjednotenia.
-- OPRAVA: zmazať `detail.rola_nova` (kód použije `role.formular_nova`) a doplniť 2 texty, ktoré detail používateľa potrebuje a ešte nie sú v tabuľke.
-- Zmazaný riadok je nový z 017b (verzia 1, nikto ho neupravil), takže sa nestratí žiadna úprava.

DELETE FROM texty WHERE kluc = 'detail.rola_nova' AND verzia = 1;

INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, parametre, povinne_parametre, max_dlzka, popis) VALUES
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'detail.rola_povodna', 'text', 'Vymeniť rolu', 'Vymeniť rolu', NULL, NULL, 100, 'Pole výberu roly, ktorá sa nahradí'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'detail.opravnenia_nadpis', 'text', 'Platné oprávnenia', 'Platné oprávnenia', NULL, NULL, 100, 'Nadpis zoznamu práv v detaile používateľa');
