-- HRAME_STOLOVE_HRY – krok 023 (NÁVRH, NESPÚŠŤAŤ bez schválenia): texty sprievodcu pridaním 2FA
-- Aktualizované: 22. 12. 2026 (AFCSEF-PC)
-- Len texty. Sprievodca: 1. aplikácia v telefóne, 2. pridanie účtu kľúčom, 3. overenie kódu, 4. záložné kódy.
-- Obsah krokov sa berie z už existujúcich textov nastavenie_2fa.* a zalozne_kody.*.
-- Texty sprievodca.* sú spoločné pre všetky druhy druhého overenia (aj budúci kód e-mailom).

INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, parametre, povinne_parametre, max_dlzka, popis)
  SELECT k.id, v.kluc, v.typ, v.text, v.text, v.parametre, v.parametre, v.max_dlzka, v.popis
    FROM komponenty k
    JOIN (
      SELECT 'sprievodca.krok' AS kluc, 'text' AS typ, 'Krok {krok} z {spolu}' AS text, 'krok,spolu' AS parametre, 100 AS max_dlzka, 'Ukazovateľ postupu' AS popis
      UNION ALL SELECT 'sprievodca.dalej', 'text', 'Ďalej', NULL, 100, 'Tlačidlo'
      UNION ALL SELECT 'sprievodca.spat', 'text', 'Späť', NULL, 100, 'Tlačidlo'
      UNION ALL SELECT 'nastavenie_2fa.krok_aplikacia', 'text', 'Pripravte si aplikáciu v telefóne', NULL, 100, 'Nadpis 1. kroku'
      UNION ALL SELECT 'nastavenie_2fa.krok_ucet', 'text', 'Pridajte účet do aplikácie', NULL, 100, 'Nadpis 2. kroku'
      UNION ALL SELECT 'nastavenie_2fa.krok_overenie', 'text', 'Overte, že kód funguje', NULL, 100, 'Nadpis 3. kroku'
      UNION ALL SELECT 'zalozne_kody.krok', 'text', 'Odložte si záložné kódy', NULL, 100, 'Nadpis 4. kroku'
      UNION ALL SELECT 'zalozne_kody.potvrdenie', 'text', 'Záložné kódy mám bezpečne uložené', NULL, 100, 'Zaškrtnutie pred pokračovaním'
    ) v
   WHERE k.kod = 'pouzivatelia';
