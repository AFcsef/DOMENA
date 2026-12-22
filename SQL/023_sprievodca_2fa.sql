-- HRAME_STOLOVE_HRY – krok 023 (NÁVRH, NESPÚŠŤAŤ bez schválenia): texty sprievodcu pridaním 2FA
-- Aktualizované: 22. 12. 2026 (AFCSEF-PC), doplnený návod na inštaláciu
-- Len texty (17). Sprievodca: 1. aplikácia v telefóne (návod na inštaláciu a odkazy do obchodov, overené 22. 12. 2026), 2. pridanie účtu kľúčom, 3. overenie kódu, 4. záložné kódy.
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
      UNION ALL SELECT 'nastavenie_2fa.instalacia', 'text', 'Ak aplikáciu ešte nemáte, stačí jedna z týchto dvoch, obe sú zadarmo. Na telefóne otvorte odkaz pre svoj systém alebo ju vyhľadajte v obchode podľa názvu, skontrolujte vydavateľa, nainštalujte ju a otvorte.', NULL, 500, 'Návod v 1. kroku'
      UNION ALL SELECT 'nastavenie_2fa.app_google', 'text', 'Google Authenticator (vydavateľ Google LLC)', NULL, 100, 'Názov a vydavateľ'
      UNION ALL SELECT 'nastavenie_2fa.app_microsoft', 'text', 'Microsoft Authenticator (vydavateľ Microsoft Corporation)', NULL, 100, 'Názov a vydavateľ'
      UNION ALL SELECT 'nastavenie_2fa.obchod_android', 'text', 'Stiahnuť pre Android (Google Play)', NULL, 100, 'Text odkazu'
      UNION ALL SELECT 'nastavenie_2fa.obchod_iphone', 'text', 'Stiahnuť pre iPhone (App Store)', NULL, 100, 'Text odkazu'
      UNION ALL SELECT 'nastavenie_2fa.url_google_android', 'text', 'https://play.google.com/store/apps/details?id=com.google.android.apps.authenticator2', NULL, 200, 'Odkaz; stránka zobrazí len adresy play.google.com a apps.apple.com'
      UNION ALL SELECT 'nastavenie_2fa.url_google_iphone', 'text', 'https://apps.apple.com/app/google-authenticator/id388497605', NULL, 200, 'Odkaz do App Store'
      UNION ALL SELECT 'nastavenie_2fa.url_microsoft_android', 'text', 'https://play.google.com/store/apps/details?id=com.azure.authenticator', NULL, 200, 'Odkaz do Google Play'
      UNION ALL SELECT 'nastavenie_2fa.url_microsoft_iphone', 'text', 'https://apps.apple.com/app/microsoft-authenticator/id983156458', NULL, 200, 'Odkaz do App Store'
    ) v
   WHERE k.kod = 'pouzivatelia';
