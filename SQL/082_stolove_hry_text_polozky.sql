-- 082: rovnaký text nesmie mať dva kľúče
SET NAMES utf8mb4;
UPDATE texty SET text = 'Čo zobraziť', predvoleny_text = 'Čo zobraziť' WHERE kluc = 'stolove_hry.polozky';
