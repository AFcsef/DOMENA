-- 103: rozloženie hlavnej stránky presúvaním modulov (nahrádza úpravu zobrazenia ceruzkou v karte)
SET NAMES utf8mb4;
INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, parametre, max_dlzka, popis)
  SELECT t.id_komponenty, v.kluc, t.typ, v.text, v.text, v.parametre, 200, 'Správa modulov'
    FROM texty t JOIN (
          SELECT 'moduly.rozlozenie' AS kluc, 'Rozloženie hlavnej stránky' AS text, NULL AS parametre
    UNION SELECT 'moduly.rozlozenie_popis', 'Každý stĺpec je jedna záložka. Moduly pod sebou sú na jednej stránke. Záložky sa zobrazia, keď sú aspoň dve.', NULL
    UNION SELECT 'moduly.rozlozenie_navod', 'Modul presuňte myšou alebo prstom za bodky, prípadne použite šípky.', NULL
    UNION SELECT 'moduly.zalozka_nadpis', 'Záložka „{nazov}“', 'nazov'
    UNION SELECT 'moduly.nova_zalozka', 'Nová záložka', NULL
    UNION SELECT 'moduly.vlozit_pred', 'vložiť pred {modul}', 'modul'
    UNION SELECT 'moduly.vlozit_za', 'vložiť za {modul}', 'modul'
    UNION SELECT 'moduly.sem_sucast', '= súčasť modulu {modul}', 'modul'
    UNION SELECT 'moduly.stitok_pred', 'pred: {modul}', 'modul'
    UNION SELECT 'moduly.stitok_za', 'za: {modul}', 'modul'
    UNION SELECT 'moduly.stitok_sucast', 'súčasť: {modul}', 'modul'
    ) v
   WHERE t.kluc = 'moduly.zapnuty' AND t.jazyk = 'sk';
UPDATE texty SET aktivny = 0 WHERE kluc IN ('moduly.zobrazenie', 'moduly.zalozka', 'moduly.sucast', 'moduly.pred', 'moduly.za', 'moduly.zalozka_volba', 'moduly.sucast_volba',
  'moduly.pred_volba', 'moduly.za_volba', 'moduly.treba_dalsi', 'moduly.hostitel', 'moduly.nazov_zalozky', 'moduly.poradie', 'moduly.poradie_cislo', 'moduly.bez_zalozky', 'moduly.zalozky_popis');
