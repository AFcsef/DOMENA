-- HRAME_STOLOVE_HRY – krok 3: triggery pozvanky -> pozvanky_historia
-- Aktualizované: 21. 12. 2026 (AFCSEF-PC)
-- STAV: NÁVRH, NESCHVÁLENÉ, NESPUSTENÉ. Spúšťať až po tabuľkách 001 a 002.
-- Každý CREATE TRIGGER sa spúšťa ako samostatný príkaz (cez PDO bez DELIMITER).
-- id_pouzivatelia ostáva NULL (DB nevie, kto akciu urobil); aplikácia môže doplniť vlastný záznam.

CREATE TRIGGER tr_pozvanky_po_vlozeni
AFTER INSERT ON pozvanky
FOR EACH ROW
INSERT INTO pozvanky_historia (id_pozvanky, udalost, poznamka)
VALUES (NEW.id, 'vytvorena', CONCAT('stav: ', NEW.stav));

CREATE TRIGGER tr_pozvanky_po_zmene
AFTER UPDATE ON pozvanky
FOR EACH ROW
INSERT INTO pozvanky_historia (id_pozvanky, udalost, poznamka)
SELECT NEW.id, NEW.stav, CONCAT('stav z ', OLD.stav, ' na ', NEW.stav)
FROM DUAL WHERE NOT (OLD.stav <=> NEW.stav);
