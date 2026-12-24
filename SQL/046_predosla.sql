-- 046: kratší text tlačidla stránkovania podľa schváleného návrhu (telefón)
SET NAMES utf8mb4;
UPDATE texty SET text = 'Predošlá', predvoleny_text = 'Predošlá' WHERE kluc = 'zoznam.predchadzajuca';
