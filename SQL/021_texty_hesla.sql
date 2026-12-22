-- HRAME_STOLOVE_HRY – krok 021 (NÁVRH, NESPÚŠŤAŤ bez schválenia): texty pre zabudnuté heslo a zmenu hesla
-- Aktualizované: 22. 12. 2026 (AFCSEF-PC)
-- Len texty, žiadna zmena tabuliek ani procedúr (procedúry na obnovu a zmenu hesla už existujú).
-- Po zmene aj obnove hesla dostane používateľ e-mail s upozornením (odporúčanie OWASP), aby vedel o cudzej zmene.

INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, parametre, povinne_parametre, max_dlzka, popis)
  SELECT k.id, v.kluc, v.typ, v.text, v.text, NULL, NULL, v.max_dlzka, v.popis
    FROM komponenty k
    JOIN (
      SELECT 'heslo.zabudnute' AS kluc, 'text' AS typ, 'Zabudnuté heslo' AS text, 100 AS max_dlzka, 'Odkaz na prihlásení a nadpis stránky' AS popis
      UNION ALL SELECT 'heslo.zabudnute_poslat', 'text', 'Poslať odkaz na obnovu hesla', 100, 'Tlačidlo'
      UNION ALL SELECT 'heslo.zabudnute_hotovo', 'text', 'Ak účet s touto adresou existuje, poslali sme naň odkaz na obnovu hesla.', 300, 'Odpoveď je vždy rovnaká, či účet existuje alebo nie'
      UNION ALL SELECT 'heslo.nove_nastavit', 'text', 'Nastaviť nové heslo', 100, 'Nadpis a tlačidlo po otvorení odkazu z e-mailu'
      UNION ALL SELECT 'heslo.obnova_hotova', 'text', 'Heslo je zmenené. Prihláste sa novým heslom.', 300, 'Po obnove hesla'
      UNION ALL SELECT 'heslo.zmenit', 'text', 'Zmeniť heslo', 100, 'Položka menu, nadpis a tlačidlo'
      UNION ALL SELECT 'heslo.pole_sucasne', 'text', 'Súčasné heslo', 100, 'Pole formulára'
      UNION ALL SELECT 'heslo.zmena_hotova', 'text', 'Heslo je zmenené. Na ostatných zariadeniach sa treba prihlásiť znova.', 300, 'Po zmene hesla'
      UNION ALL SELECT 'email.heslo_zmenene.predmet', 'email_predmet', 'Vaše heslo bolo zmenené', 150, 'Upozornenie po zmene alebo obnove hesla'
      UNION ALL SELECT 'email.heslo_zmenene.telo', 'email_telo', 'Dobrý deň,\n\nheslo k vášmu účtu bolo práve zmenené.\n\nAk ste to neboli vy, hneď si heslo obnovte cez Zabudnuté heslo na prihlasovacej stránke a dajte vedieť správcovi.', 2000, 'Telo upozornenia; zámerne bez odkazu'
    ) v
   WHERE k.kod = 'pouzivatelia';