-- Odstránenie modulu Stolové hry (MAŽE všetky údaje hier; spustiť len na Martinov pokyn a po zálohe)
SET NAMES utf8mb4;
DROP PROCEDURE IF EXISTS sp_stolove_hry_over_zaklad;
DROP PROCEDURE IF EXISTS sp_stolove_hry_zaklad_pridaj;
DROP PROCEDURE IF EXISTS sp_stolove_hry_nazvy;
DROP PROCEDURE IF EXISTS sp_stolove_hry_podla_nazvu;
DROP PROCEDURE IF EXISTS sp_stolove_hry_komponenty_ponuka;
DROP PROCEDURE IF EXISTS sp_stolove_hry_vlastnici;
DROP PROCEDURE IF EXISTS sp_stolove_hry_subor;
DROP PROCEDURE IF EXISTS sp_stolove_hry_rozsahy;
DROP PROCEDURE IF EXISTS sp_stolove_hry_rozsah_uloz;
DROP PROCEDURE IF EXISTS sp_stolove_hry_oznamenia;
DROP PROCEDURE IF EXISTS sp_stolove_hry_precitane;
DROP PROCEDURE IF EXISTS sp_stolove_hry_vazba_pridaj;
DROP PROCEDURE IF EXISTS sp_stolove_hry_posun;
DROP PROCEDURE IF EXISTS sp_stolove_hry_cast_zmaz;
DROP PROCEDURE IF EXISTS sp_stolove_hry_priloha_uloz;
DROP PROCEDURE IF EXISTS sp_stolove_hry_polozka_uloz;
DROP PROCEDURE IF EXISTS sp_stolove_hry_sekcia_uloz;
DROP PROCEDURE IF EXISTS sp_stolove_hry_komponenty_vloz;
DROP PROCEDURE IF EXISTS sp_stolove_hry_komponent_uloz;
DROP PROCEDURE IF EXISTS sp_stolove_hry_zmaz;
DROP PROCEDURE IF EXISTS sp_stolove_hry_stav;
DROP PROCEDURE IF EXISTS sp_stolove_hry_mam_chcem;
DROP PROCEDURE IF EXISTS sp_stolove_hry_uloz;
DROP PROCEDURE IF EXISTS sp_stolove_hry_mena_uloz;
DROP PROCEDURE IF EXISTS sp_stolove_hry_druhy;
DROP PROCEDURE IF EXISTS sp_stolove_hry_casti;
DROP PROCEDURE IF EXISTS sp_stolove_hry_nacitaj;
DROP PROCEDURE IF EXISTS sp_stolove_hry_zoznam;
DROP PROCEDURE IF EXISTS sp_stolove_hry_zaznam;
DROP PROCEDURE IF EXISTS sp_stolove_hry_over_upravu;
DROP PROCEDURE IF EXISTS sp_stolove_hry_over_citat;
DROP PROCEDURE IF EXISTS sp_stolove_hry_zakaz;
DROP FUNCTION IF EXISTS fn_stolove_hry_smie_upravit;
DROP FUNCTION IF EXISTS fn_stolove_hry_vidi;
DROP PROCEDURE IF EXISTS sp_stolove_hry_zobrazenie;
DROP PROCEDURE IF EXISTS sp_stolove_hry_zobrazenie_uloz;
DROP TABLE IF EXISTS stolove_hry_zobrazenie, stolove_hry_rozsahy, stolove_hry_sekcie_polozky, stolove_hry_sekcie, stolove_hry_komponenty, stolove_hry_prilohy,
  stolove_hry_hry_druhy, stolove_hry_druhy, stolove_hry_hry_autori, stolove_hry_autori,
  stolove_hry_hry_vydavatelia, stolove_hry_vydavatelia, stolove_hry_pouzivatelia, stolove_hry_vazby, stolove_hry;
UPDATE komponenty SET aktivny = 0 WHERE kod = 'stolove_hry';
-- texty a práva modulu ostávajú (komponent je vypnutý, práva neplatia)

DROP PROCEDURE IF EXISTS sp_stolove_hry_pocty;
DROP FUNCTION IF EXISTS fn_stolove_hry_verejne;
