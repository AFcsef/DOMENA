-- 044: vlastný text v pozvánke (Martin: "do pozvanky pridat editovatelne textove pole ... zmenenytext sa nikde neuklada")
-- Úvod e-mailu sa dá pred odoslaním upraviť; časť s odkazom ostáva pevná v email.pozvanka.telo.
SET NAMES utf8mb4;
INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, max_dlzka, popis)
  SELECT id_komponenty, 'email.pozvanka.uvod', 'email_telo', 'Dobrý deň,\n\npozývame vás na web Hráme stolové hry.', 'Dobrý deň,\n\npozývame vás na web Hráme stolové hry.', 1000, 'Úvod pozvánky, dá sa upraviť pred odoslaním'
    FROM texty WHERE kluc = 'email.pozvanka.telo';
INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, max_dlzka, popis)
  SELECT id_komponenty, v.kluc, v.typ, v.text, v.text, 200, v.popis
    FROM texty
    JOIN (
      SELECT 'pozvanky.pole_text' AS kluc, 'text' AS typ, 'Text pozvánky' AS text, 'Nová pozvánka: popis poľa s textom' AS popis
      UNION ALL SELECT 'pozvanky.text_popis', 'text', 'Upravený text sa pošle len v tejto pozvánke a nikde sa neuloží. Odkaz na registráciu sa pridá za neho.', 'Nová pozvánka: vysvetlenie pod textom'
      UNION ALL SELECT 'pozvanky.chyba_text', 'chyba', 'Text pozvánky je pridlhý alebo obsahuje nepovolené znaky.', 'Nová pozvánka: neplatný text'
    ) v
   WHERE texty.kluc = 'email.pozvanka.telo';
UPDATE texty SET text = SUBSTRING(text, LOCATE('Zaregistrujete', text)), predvoleny_text = SUBSTRING(predvoleny_text, LOCATE('Zaregistrujete', predvoleny_text)), popis = 'Pozvánka: pevná časť s odkazom (za úvodom)' WHERE kluc = 'email.pozvanka.telo';