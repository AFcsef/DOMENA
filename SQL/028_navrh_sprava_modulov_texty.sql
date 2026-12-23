-- HRAME_STOLOVE_HRY – krok 028 (NÁVRH, NESPÚŠŤAŤ bez schválenia): texty k sekcii Správa modulov
-- Aktualizované: 23. 12. 2026 (AFCSEF-PC)
-- Len texty (12). Tabuľky ani procedúry sa nemenia (používajú sa sp_nastavenia_zoznam a sp_nastavenia_zmen).

INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, parametre, povinne_parametre, max_dlzka, popis)
  SELECT k.id, v.kluc, v.typ, v.text, v.text, v.parametre, v.parametre, v.max_dlzka, v.popis
    FROM komponenty k
    JOIN (
      SELECT 'jadro' AS modul, 'jadro.menu.moduly' AS kluc, 'text' AS typ, 'Správa modulov' AS text, NULL AS parametre, 60 AS max_dlzka, 'Položka ponuky a nadpis' AS popis
      UNION ALL SELECT 'nastavenia', 'moduly.hlavny', 'text', 'Hlavný modul', NULL, 80, 'Nadpis hlavného modulu'
      UNION ALL SELECT 'nastavenia', 'moduly.hlavny_popis', 'text', 'Používatelia, roly, prihlásenie, texty a nastavenia webu. Ostatné moduly na ňom stoja, preto sa nedá vypnúť.', NULL, 300, 'Popis hlavného modulu'
      UNION ALL SELECT 'nastavenia', 'nastavenia.popis_tabulky', 'text', 'Nastavenia modulu', NULL, 80, 'Popis tabuľky pre čítačky obrazovky'
      UNION ALL SELECT 'nastavenia', 'nastavenia.stlpec_nazov', 'text', 'Nastavenie', NULL, 40, 'Hlavička stĺpca'
      UNION ALL SELECT 'nastavenia', 'nastavenia.stlpec_hodnota', 'text', 'Hodnota', NULL, 40, 'Hlavička stĺpca'
      UNION ALL SELECT 'nastavenia', 'nastavenia.nova_hodnota', 'text', 'Nová hodnota', NULL, 60, 'Pole formulára'
      UNION ALL SELECT 'nastavenia', 'nastavenia.rozsah', 'text', 'Povolený rozsah je {min} až {max}, predvolená hodnota {predvolena}.', 'min,max,predvolena', 200, 'Nápoveda pod poľom'
      UNION ALL SELECT 'nastavenia', 'nastavenia.2fa_napoveda', 'bublina', 'Zmena nastavenia vyžaduje čerstvý kód z overovacej aplikácie. Kód platí len raz.', NULL, 200, 'Nápoveda pri kóde'
      UNION ALL SELECT 'nastavenia', 'nastavenia.chyba_neplatne', 'chyba', 'Zadajte celé číslo v povolenom rozsahu.', NULL, 200, 'Neplatná hodnota'
      UNION ALL SELECT 'nastavenia', 'nastavenia.chyba_neexistuje', 'chyba', 'Toto nastavenie neexistuje.', NULL, 200, 'Neznáme nastavenie'
      UNION ALL SELECT 'nastavenia', 'nastavenia.chyba_konflikt', 'chyba', 'Nastavenie medzitým zmenil niekto iný. Skontrolujte hodnotu a zopakujte zmenu.', NULL, 200, 'Súbežná zmena'
    ) v ON v.modul = k.kod;