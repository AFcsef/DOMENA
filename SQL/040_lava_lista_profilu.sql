-- 040: texty položiek ľavej lišty na stránke Môj profil
-- 23. 12. 2026. Schválené (Martin: "pridaj nadpis moj profil a dopln").
SET NAMES utf8mb4;

INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, parametre, povinne_parametre, max_dlzka, popis)
  SELECT k.id, v.kluc, 'text', v.text, v.text, NULL, NULL, 100, v.popis
    FROM komponenty k
    JOIN (
      SELECT 'pouzivatelia' AS komponent, 'profil.menu_udaje' AS kluc, 'Osobné údaje' AS text, 'Ľavá lišta profilu: údaje účtu' AS popis
      UNION ALL SELECT 'pouzivatelia', 'profil.menu_zabezpecenie', 'Heslo a overenie', 'Ľavá lišta profilu: heslo a dvojfaktor'
    ) v ON v.komponent = k.kod;
