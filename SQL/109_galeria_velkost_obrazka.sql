-- 109: kratšia informácia o veľkosti obrázka v správe obrázkov
SET NAMES utf8mb4;
INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, parametre, max_dlzka, popis)
  SELECT id_komponenty, 'stolove_hry.obrazky_velkost', typ, 'Jeden obrázok najviac {velkost}.', 'Jeden obrázok najviac {velkost}.', 'velkost', 200, popis
    FROM texty WHERE kluc = 'stolove_hry.obrazky_popis' AND jazyk = 'sk';