-- 038: vysvetlenia do bublín pri ikonkách (variant 2: názov a vysvetlenie)
-- 23. 12. 2026. Schválené (Martin: "varianta 2 ale treba prisposobyt theme", "zapracuj").
SET NAMES utf8mb4;

INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, parametre, povinne_parametre, max_dlzka, popis)
  SELECT k.id, v.kluc, 'bublina', v.text, v.text, NULL, NULL, 150, 'Vysvetlenie v bubline pri ikonke'
    FROM komponenty k
    JOIN (
      SELECT 'jadro' AS komponent, 'jadro.bublina.ulozit' AS kluc, 'Uloží zmenu.' AS text
      UNION ALL SELECT 'jadro', 'jadro.bublina.zrusit', 'Vráti pôvodnú hodnotu, nič sa neuloží (aj klávesa Esc).'
      UNION ALL SELECT 'jadro', 'jadro.bublina.napoveda', 'Kliknutím zobrazíte vysvetlenie.'
      UNION ALL SELECT 'jadro', 'jadro.bublina.menu', 'Profil, vzhľad a odhlásenie.'
      UNION ALL SELECT 'pouzivatelia', 'heslo.bublina_zobrazit', 'Ukáže, čo ste napísali.'
      UNION ALL SELECT 'pouzivatelia', 'heslo.bublina_skryt', 'Heslo sa zakryje bodkami.'
      UNION ALL SELECT 'pouzivatelia', 'heslo.bublina_generovat', 'Vyplní obe polia a heslo zobrazí.'
      UNION ALL SELECT 'pouzivatelia', 'profil.bublina_povolene', 'Toto oprávnenie máte.'
    ) v ON v.komponent = k.kod;
