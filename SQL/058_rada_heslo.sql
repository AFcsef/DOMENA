-- 058: rada pod poľom nového hesla (registrácia, zmena, obnova)
SET NAMES utf8mb4;
INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, max_dlzka, popis)
  SELECT id_komponenty, 'heslo.rada_iny_ucet', 'text', 'Nepoužívajte heslo, ktoré už máte v inom účte.', 'Nepoužívajte heslo, ktoré už máte v inom účte.', 200, 'Pod poľom nového hesla'
    FROM texty WHERE kluc = 'heslo.napoveda';