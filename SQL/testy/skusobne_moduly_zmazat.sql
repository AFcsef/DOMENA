-- zmaže dočasné skúšobné moduly a vráti modul Hry do pôvodného stavu (vlastná záložka, poradie 40)
UPDATE komponenty SET zobrazenie = 'zalozka', id_komponenty_hostitel = NULL, nazov_zalozky = NULL, poradie = 40 WHERE kod = 'stolove_hry';
UPDATE komponenty SET id_komponenty_hostitel = NULL WHERE kod IN ('t_skusobny_1', 't_skusobny_2');
DELETE FROM komponenty WHERE kod IN ('t_skusobny_1', 't_skusobny_2');
