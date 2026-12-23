-- 037: bubliny s popisom k ikonkám po n sekundách; čas sa nastavuje v správe
-- 23. 12. 2026. Schválené (Martin: "k vsetkym ikonkam bublinu po n sekundach dat do spravy nastavenie casu").
SET NAMES utf8mb4;

INSERT INTO nastavenia (id_komponenty, kod, hodnota, predvolena, min_hodnota, max_hodnota, jednotka, nazov, popis, citlive)
  SELECT k.id, 'bublina_oneskorenie_ms', 700, 700, 0, 3000, 'ms', 'Bublina pri ikonke sa ukáže po', 'Čas po nabehnutí myšou v tisícinách sekundy (700 = 0,7 s, 0 = hneď)', 0
    FROM komponenty k WHERE k.kod = 'nastavenia';

INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, parametre, povinne_parametre, max_dlzka, popis)
  SELECT k.id, v.kluc, 'text', v.text, v.text, NULL, NULL, 100, v.popis
    FROM komponenty k
    JOIN (
      SELECT 'pouzivatelia' AS komponent, 'heslo.skryt' AS kluc, 'Skryť heslo' AS text, 'Bublina ikonky oka, keď je heslo zobrazené' AS popis
      UNION ALL SELECT 'jadro', 'jadro.napoveda', 'Nápoveda', 'Bublina ikonky s otáznikom'
      UNION ALL SELECT 'pouzivatelia', 'profil.prava_povolene', 'Povolené', 'Bublina fajky pri oprávnení'
    ) v ON v.komponent = k.kod;

DROP PROCEDURE IF EXISTS sp_bublina_nacitaj;

CREATE PROCEDURE sp_bublina_nacitaj ()
BEGIN
  SELECT fn_nastavenie('bublina_oneskorenie_ms') AS oneskorenie_ms;
END;
