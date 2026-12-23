-- 039b: rozlíšiteľné názvy bublín v zozname textov
SET NAMES utf8mb4;
UPDATE texty SET popis = 'Bublina: Uložiť' WHERE kluc = 'jadro.bublina.ulozit';
UPDATE texty SET popis = 'Bublina: Zrušiť' WHERE kluc = 'jadro.bublina.zrusit';
UPDATE texty SET popis = 'Bublina: Nápoveda' WHERE kluc = 'jadro.bublina.napoveda';
UPDATE texty SET popis = 'Bublina: Ponuka používateľa' WHERE kluc = 'jadro.bublina.menu';
UPDATE texty SET popis = 'Bublina: Zobraziť heslo' WHERE kluc = 'heslo.bublina_zobrazit';
UPDATE texty SET popis = 'Bublina: Skryť heslo' WHERE kluc = 'heslo.bublina_skryt';
UPDATE texty SET popis = 'Bublina: Vygenerovať heslo' WHERE kluc = 'heslo.bublina_generovat';
UPDATE texty SET popis = 'Bublina: Povolené oprávnenie' WHERE kluc = 'profil.bublina_povolene';
