-- HRAME_STOLOVE_HRY – krok 017 (NÁVRH, NESPÚŠŤAŤ): texty pre stránky číselníka rolí a matice práv (41 textov)
-- Aktualizované: 22. 12. 2026 (AFCSEF-PC)
-- STAV: len návrh na schválenie Martinom. Pred spustením: záloha DB; po spustení test (SQL\testy\test_015_texty_obsah.php sa upraví na nový počet), zápis do MD\HRAME_STOLOVE_HRY_testy.md.
-- ZÁVISÍ OD: 014, 015, 015a, 016. Len INSERT do tabuľky texty, žiadna zmena štruktúry ani procedúr.
-- Pravidlo zjednotenia: texty s rovnakým účelom majú jeden kľúč (jadro.akcia.* slúži aj ako stĺpce matice, aj ako tlačidlá; role.kod/nazov/popis aj ako stĺpce, aj ako polia formulára).
-- Znovu sa používajú existujúce texty: jadro.hodnota.ano/nie, zoznam.stlpec_aktivny (Aktívny), nastavenie_2fa.pole_kod a nastavenie_2fa.chyba_kod (kód 2FA), jadro.chyba.bez_opravnenia_*.
-- Nový kľúč jadro.menu.roly sa použije aj ako nadpis stránky zoznamu rolí.

INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, parametre, povinne_parametre, max_dlzka, popis) VALUES
  ((SELECT id FROM komponenty WHERE kod = 'jadro'), 'jadro.menu.roly', 'text', 'Roly', 'Roly', NULL, NULL, 100, 'Položka menu a nadpis stránky so zoznamom rolí'),
  ((SELECT id FROM komponenty WHERE kod = 'jadro'), 'jadro.akcia.vidi', 'text', 'Vidí', 'Vidí', NULL, NULL, 50, 'Stĺpec matice práv: čítanie'),
  ((SELECT id FROM komponenty WHERE kod = 'jadro'), 'jadro.akcia.pridat', 'text', 'Pridať', 'Pridať', NULL, NULL, 50, 'Stĺpec matice práv a tlačidlo: pridanie'),
  ((SELECT id FROM komponenty WHERE kod = 'jadro'), 'jadro.akcia.upravit', 'text', 'Upraviť', 'Upraviť', NULL, NULL, 50, 'Stĺpec matice práv a tlačidlo: úprava'),
  ((SELECT id FROM komponenty WHERE kod = 'jadro'), 'jadro.akcia.zmazat', 'text', 'Zmazať', 'Zmazať', NULL, NULL, 50, 'Stĺpec matice práv a tlačidlo: zmazanie'),
  ((SELECT id FROM komponenty WHERE kod = 'jadro'), 'jadro.akcia.osobitne', 'text', 'Osobitné', 'Osobitné', NULL, NULL, 50, 'Stĺpec matice práv: osobitné práva'),
  ((SELECT id FROM komponenty WHERE kod = 'jadro'), 'jadro.tlacidlo.ulozit', 'text', 'Uložiť', 'Uložiť', NULL, NULL, 50, 'Tlačidlo uloženia formulára'),
  ((SELECT id FROM komponenty WHERE kod = 'jadro'), 'jadro.tlacidlo.zrusit', 'text', 'Zrušiť', 'Zrušiť', NULL, NULL, 50, 'Tlačidlo zrušenia a návratu'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'role.popis_tabulky', 'text', 'Zoznam rolí', 'Zoznam rolí', NULL, NULL, 100, 'Skrytý popis tabuľky rolí'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'role.kod', 'text', 'Kód roly', 'Kód roly', NULL, NULL, 100, 'Stĺpec a pole formulára roly'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'role.nazov', 'text', 'Názov', 'Názov', NULL, NULL, 100, 'Stĺpec a pole formulára roly'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'role.popis', 'text', 'Popis', 'Popis', NULL, NULL, 100, 'Stĺpec a pole formulára roly'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'role.stlpec_pocet_pouzivatelov', 'text', 'Počet používateľov', 'Počet používateľov', NULL, NULL, 100, 'Stĺpec zoznamu rolí'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'role.stlpec_pocet_prav', 'text', 'Počet práv', 'Počet práv', NULL, NULL, 100, 'Stĺpec zoznamu rolí'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'role.stlpec_systemova', 'text', 'Systémová', 'Systémová', NULL, NULL, 100, 'Stĺpec zoznamu rolí'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'role.pridat', 'text', 'Pridať rolu', 'Pridať rolu', NULL, NULL, 100, 'Tlačidlo nad zoznamom rolí'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'role.prava_odkaz', 'text', 'Práva roly', 'Práva roly', NULL, NULL, 100, 'Odkaz na maticu práv roly'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'role.deaktivovat', 'text', 'Deaktivovať', 'Deaktivovať', NULL, NULL, 100, 'Tlačidlo v zozname rolí'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'role.aktivovat', 'text', 'Aktivovať', 'Aktivovať', NULL, NULL, 100, 'Tlačidlo v zozname rolí'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'role.ziadne', 'text', 'Žiadne roly.', 'Žiadne roly.', NULL, NULL, 100, 'Prázdny zoznam rolí'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'role.formular_nova', 'text', 'Nová rola', 'Nová rola', NULL, NULL, 100, 'Nadpis formulára novej roly'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'role.formular_uprava', 'text', 'Úprava roly', 'Úprava roly', NULL, NULL, 100, 'Nadpis formulára úpravy roly'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'role.kod_napoveda', 'bublina', 'Malé písmená bez diakritiky, číslice a podčiarkovník, 3 až 40 znakov, začína písmenom. Kód sa po uložení už nemení.', 'Malé písmená bez diakritiky, číslice a podčiarkovník, 3 až 40 znakov, začína písmenom. Kód sa po uložení už nemení.', NULL, NULL, 300, 'Bublina pri kóde roly'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'role.potvrdenie_zmazania', 'text', 'Naozaj zmazať rolu {rola}? Zmazanie sa nedá vrátiť.', 'Naozaj zmazať rolu {rola}? Zmazanie sa nedá vrátiť.', 'rola', 'rola', 200, 'Potvrdenie pred zmazaním roly'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'role.pridana', 'hlaska', 'Rola bola pridaná.', 'Rola bola pridaná.', NULL, NULL, 100, 'Hláška po pridaní roly'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'role.ulozene', 'hlaska', 'Zmeny boli uložené.', 'Zmeny boli uložené.', NULL, NULL, 100, 'Hláška po uložení zmien roly alebo práv'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'role.zmazana', 'hlaska', 'Rola bola zmazaná.', 'Rola bola zmazaná.', NULL, NULL, 100, 'Hláška po zmazaní roly'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'role.chyba_neplatne', 'chyba', 'Zadané údaje nie sú platné. Skontrolujte kód, názov a popis.', 'Zadané údaje nie sú platné. Skontrolujte kód, názov a popis.', NULL, NULL, 200, 'Neplatné údaje roly'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'role.chyba_existuje', 'chyba', 'Rola s týmto kódom už existuje.', 'Rola s týmto kódom už existuje.', NULL, NULL, 200, 'Duplicitný kód roly'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'role.chyba_neexistuje', 'chyba', 'Rola neexistuje.', 'Rola neexistuje.', NULL, NULL, 200, 'Rola sa nenašla'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'role.chyba_chranena', 'chyba', 'Túto rolu nemožno zmeniť, deaktivovať ani zmazať.', 'Túto rolu nemožno zmeniť, deaktivovať ani zmazať.', NULL, NULL, 200, 'Chránená rola (administrátor, systémová)'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'role.chyba_pouzita', 'chyba', 'Rola je priradená používateľom, preto ju nemožno zmazať. Môžete ju deaktivovať.', 'Rola je priradená používateľom, preto ju nemožno zmazať. Môžete ju deaktivovať.', NULL, NULL, 300, 'Zmazanie používanej roly'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'role.chyba_konflikt', 'chyba', 'Rolu medzitým zmenil niekto iný. Načítajte stránku znova a zopakujte zmenu.', 'Rolu medzitým zmenil niekto iný. Načítajte stránku znova a zopakujte zmenu.', NULL, NULL, 300, 'Konflikt verzie'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'role.chyba_2fa_potrebne', 'chyba', 'Na túto zmenu potrebujete zapnuté dvojfaktorové overenie.', 'Na túto zmenu potrebujete zapnuté dvojfaktorové overenie.', NULL, NULL, 200, 'Chýba zapnuté 2FA'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'role.chyba_seba_zamknutie', 'chyba', 'Túto zmenu nemožno uložiť, prišli by ste o právo spravovať roly.', 'Túto zmenu nemožno uložiť, prišli by ste o právo spravovať roly.', NULL, NULL, 200, 'Poistka proti sebazamknutiu'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'matica.nadpis', 'text', 'Práva roly {rola}', 'Práva roly {rola}', 'rola', 'rola', 150, 'Nadpis stránky matice práv'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'matica.stlpec_modul', 'text', 'Modul', 'Modul', NULL, NULL, 50, 'Prvý stĺpec matice práv'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'matica.zamknute_admin', 'text', 'Rola Administrátor má vždy všetky práva a nedá sa meniť.', 'Rola Administrátor má vždy všetky práva a nedá sa meniť.', NULL, NULL, 200, 'Vysvetlenie zamknutej matice'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'matica.zamknute_ikona', 'text', 'Zamknuté', 'Zamknuté', NULL, NULL, 50, 'Popis ikony zámku pri zamknutom políčku'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'matica.vyzaduje_2fa', 'text', 'Vyžaduje overovací kód', 'Vyžaduje overovací kód', NULL, NULL, 100, 'Popis práva, ktoré vyžaduje čerstvý kód'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'matica.2fa_napoveda', 'bublina', 'Zmena práv roly vyžaduje čerstvý kód z overovacej aplikácie. Kód platí len raz.', 'Zmena práv roly vyžaduje čerstvý kód z overovacej aplikácie. Kód platí len raz.', NULL, NULL, 300, 'Bublina pri kóde v matici');