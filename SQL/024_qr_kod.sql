-- HRAME_STOLOVE_HRY – krok 024 (NÁVRH, NESPÚŠŤAŤ bez schválenia): texty k QR kódu v sprievodcovi 2FA
-- Aktualizované: 22. 12. 2026 (AFCSEF-PC)
-- Len texty (3). QR kód vzniká na serveri webu (src/jadro/QrKod.php), tajný kľúč nikam neodchádza. Ručné zadanie kľúča ostáva.

INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, parametre, povinne_parametre, max_dlzka, popis)
  SELECT k.id, v.kluc, v.typ, v.text, v.text, v.parametre, v.parametre, v.max_dlzka, v.popis
    FROM komponenty k
    JOIN (
      SELECT 'nastavenie_2fa.qr' AS kluc, 'text' AS typ, 'V aplikácii zvoľte pridanie účtu, potom naskenovanie QR kódu, a namierte fotoaparát na tento obrázok.' AS text, NULL AS parametre, 300 AS max_dlzka, 'Návod nad QR kódom' AS popis
      UNION ALL SELECT 'nastavenie_2fa.qr_popis', 'text', 'QR kód na pridanie účtu do overovacej aplikácie', NULL, 100, 'Popis obrázka pre čítačky obrazovky'
      UNION ALL SELECT 'nastavenie_2fa.qr_rucne', 'text', 'Ak sa QR kód nedá naskenovať, pridajte účet ručne:', NULL, 200, 'Nadpis ručného postupu'
    ) v
   WHERE k.kod = 'pouzivatelia';
