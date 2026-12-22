-- 015a: zjednotenie textov s rovnakym ucelom (Martin 22.12.2026: "zjednotenie textov a fraz ak je rovnaky ucel")
-- Rovnake znenie sa uz nedrzi pod dvoma klucmi. Zmazu sa 3 duplicitne riadky, 1 sa premenuje. Tabulka nema ine tabulky, ktore by na kluce odkazovali.
-- Najprv sa overi, ze zmazavane riadky maju rovnaky text ako ponechane (inak sa nic nezmeni).

-- 1) Titulok stranky Uvod a Pouzivatelia = polozka menu (jadro.menu.uvod, jadro.menu.pouzivatelia)
DELETE t FROM texty t
  JOIN texty n ON n.kluc = 'jadro.menu.uvod' AND n.jazyk = t.jazyk AND n.text = t.text
 WHERE t.kluc = 'uvod.titulok';

DELETE t FROM texty t
  JOIN texty n ON n.kluc = 'jadro.menu.pouzivatelia' AND n.jazyk = t.jazyk AND n.text = t.text
 WHERE t.kluc = 'zoznam.titulok';

-- 2) Odkaz "Zapnut dvojfaktorove overenie" na uvode = tlacidlo v nastaveni 2FA (nastavenie_2fa.tlacidlo)
DELETE t FROM texty t
  JOIN texty n ON n.kluc = 'nastavenie_2fa.tlacidlo' AND n.jazyk = t.jazyk AND n.text = t.text
 WHERE t.kluc = 'uvod.odkaz_2fa';

-- 3) Predmet e-mailu na overenie e-mailu je jeden (registracia aj novy odkaz): jeden kluc email.overenie_emailu.predmet
DELETE t FROM texty t
  JOIN texty n ON n.kluc = 'email.registracia.predmet' AND n.jazyk = t.jazyk AND n.text = t.text
 WHERE t.kluc = 'email.novy_odkaz.predmet';

UPDATE texty SET kluc = 'email.overenie_emailu.predmet', verzia = verzia + 1
 WHERE kluc = 'email.registracia.predmet';