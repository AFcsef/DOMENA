-- 051: pripomienka má vysvetliť aj to, prečo e-mail nemusí prísť (bez prezradenia, či adresu niekto používa)
SET NAMES utf8mb4;
UPDATE texty SET
  text = 'Žiadosť o overenie adresy {adresa} je prijatá. Ak e-mail nepríde, adresu nemožno použiť (napríklad ju už má iný účet) alebo ste poslali priveľa žiadostí.',
  predvoleny_text = 'Žiadosť o overenie adresy {adresa} je prijatá. Ak e-mail nepríde, adresu nemožno použiť (napríklad ju už má iný účet) alebo ste poslali priveľa žiadostí.'
 WHERE kluc = 'profil.caka_overenie' AND verzia = 1;