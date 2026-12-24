-- 050: v profile ostane pri e-maile vidieť, že bola odoslaná žiadosť o overenie (Martin: "treba pridat informaciu ze bola odoslana kontrola")
SET NAMES utf8mb4;
INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, parametre, max_dlzka, popis)
  SELECT texty.id_komponenty, 'profil.caka_overenie', 'text', v.text, v.text, 'adresa', 300, 'Môj profil: pod e-mailom po odoslaní žiadosti o overenie'
    FROM texty
    JOIN (SELECT 'Žiadosť o overenie adresy {adresa} je odoslaná. Čaká na potvrdenie odkazom z e-mailu.' AS text) v
   WHERE texty.kluc = 'profil.zalozny_hotovo';