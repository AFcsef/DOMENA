-- HRAME_STOLOVE_HRY – krok 015 (NÁVRH, NESPÚŠŤAŤ): presun existujúcich textov z kódu do tabuľky `texty` + povinné zástupné symboly
-- Aktualizované: 22. 12. 2026 (AFCSEF-PC)
-- STAV: len návrh na kontrolu Martinom (zoznam kľúčov: MD\HRAME_STOLOVE_HRY_texty_kluce.md). Pred spustením: záloha tabuliek aj procedúr, test
-- (SQL\testy\test_015_texty_obsah.php, ešte nenapísaný), zápis do MD\HRAME_STOLOVE_HRY_testy.md.
-- ZÁVISÍ OD: 014 + 014a.
--
-- A) Povinné zástupné symboly: stĺpec `povinne_parametre` (podmnožina `parametre`). Úprava textu bez povinného symbolu sa odmietne
--    (NEPLATNA_HODNOTA). Dôvod: e-mail bez {odkaz} by bol nefunkčný; editor ho nesmie odstrániť.
-- B) 96 existujúcich textov (stránky, hlášky, chyby, 6 e-mailových textov) sa vloží s `text` = `predvoleny_text` (nič sa nemení v správaní,
--    kým sa PHP neprepíše na čítanie z tabuľky; to sa robí po jednom module s testom, samostatne).
-- C) Zámerne SA NEPRESÚVAJÚ: kódy chýb procedúr, logy, názvy práv a modulov (ostávajú v `komponenty`/`prava`), pevná záložná stránka „Služba je dočasne nedostupná".
-- Poznámka k tučnému písmu: {cas} v texte „Naposledy ste sa prihlásili" nahrádza dnešné <strong>; text je obyčajný, tučné písmo sa tu už nepoužije.

ALTER TABLE texty ADD COLUMN povinne_parametre VARCHAR(255) NULL DEFAULT NULL AFTER parametre;

DROP FUNCTION IF EXISTS fn_texty_povinne_ok;
CREATE FUNCTION fn_texty_povinne_ok (p_text TEXT, p_povinne VARCHAR(255)) RETURNS TINYINT
DETERMINISTIC
BEGIN
  DECLARE v_i INT DEFAULT 1;
  DECLARE v_n INT;
  IF p_povinne IS NULL OR p_povinne = '' THEN
    RETURN 1;
  END IF;
  SET v_n = 1 + CHAR_LENGTH(p_povinne) - CHAR_LENGTH(REPLACE(p_povinne, ',', ''));
  WHILE v_i <= v_n DO
    IF LOCATE(CONCAT('{', SUBSTRING_INDEX(SUBSTRING_INDEX(p_povinne, ',', v_i), ',', -1), '}'), p_text) = 0 THEN
      RETURN 0;
    END IF;
    SET v_i = v_i + 1;
  END WHILE;
  RETURN 1;
END;
DROP PROCEDURE IF EXISTS sp_texty_uloz;
CREATE PROCEDURE sp_texty_uloz (
  IN p_id_konajuci INT UNSIGNED,
  IN p_id          INT UNSIGNED,
  IN p_hodnota     TEXT,
  IN p_verzia      INT UNSIGNED,
  IN p_totp_krok   BIGINT UNSIGNED
)
BEGIN
  DECLARE v_id INT UNSIGNED;
  DECLARE v_kluc VARCHAR(100);
  DECLARE v_typ VARCHAR(20);
  DECLARE v_text TEXT;
  DECLARE v_max SMALLINT UNSIGNED;
  DECLARE v_parametre VARCHAR(255);
  DECLARE v_povinne VARCHAR(255);
  DECLARE v_verzia INT UNSIGNED;
  DECLARE v_kontrola TEXT;

  CALL sp_texty_over_upravu(p_id_konajuci, NULL, 'texty.uloz', p_id, NULL, 0);
  IF p_id IS NULL OR p_hodnota IS NULL OR p_verzia IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  SELECT id, kluc, typ, text, max_dlzka, parametre, verzia
    INTO v_id, v_kluc, v_typ, v_text, v_max, v_parametre, v_verzia
    FROM texty WHERE id = p_id FOR UPDATE;
  SELECT povinne_parametre INTO v_povinne FROM texty WHERE id = v_id;
  IF v_id IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'TEXT_NEEXISTUJE';
  END IF;
  CALL sp_texty_over_upravu(p_id_konajuci, v_typ, 'texty.uloz', v_id, NULL, 0);
  IF v_verzia <> p_verzia THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'KONFLIKT_ZMENY';
  END IF;
  -- obyčajný text: bez HTML značiek, bez riadiacich znakov (nový riadok len v tele e-mailu), v limite dĺžky, len povolené symboly
  SET v_kontrola = IF(v_typ = 'email_telo', REPLACE(p_hodnota, CHAR(10), ''), p_hodnota);
  IF CHAR_LENGTH(p_hodnota) < 1 OR CHAR_LENGTH(p_hodnota) > v_max
     OR p_hodnota <> TRIM(p_hodnota)
     OR LOCATE('<', p_hodnota) > 0 OR LOCATE('>', p_hodnota) > 0
     OR v_kontrola REGEXP '[[:cntrl:]]'
     OR fn_texty_symboly_ok(p_hodnota, v_parametre) = 0
     OR fn_texty_povinne_ok(p_hodnota, v_povinne) = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  IF p_hodnota <> v_text THEN
    CALL sp_texty_over_upravu(p_id_konajuci, v_typ, 'texty.uloz', v_id, p_totp_krok, 1);
    UPDATE texty
       SET text = p_hodnota, verzia = verzia + 1, zmenene_o = NOW(), id_pouzivatelia_zmenil = p_id_konajuci
     WHERE id = v_id;
    CALL sp_audit_zapis(p_id_konajuci, 'texty.uloz', 'texty', v_id, CONCAT(v_kluc, ': verzia ', v_verzia, ' -> ', v_verzia + 1), 1);
  END IF;
END;

DROP PROCEDURE IF EXISTS sp_texty_zoznam;
CREATE PROCEDURE sp_texty_zoznam (
  IN p_id_konajuci  INT UNSIGNED,
  IN p_predpona     VARCHAR(60),
  IN p_typ          VARCHAR(20),
  IN p_len_zmenene  TINYINT,
  IN p_strana       INT UNSIGNED
)
BEGIN
  DECLARE v_od INT UNSIGNED;
  IF p_id_konajuci IS NULL OR fn_ma_pravo(p_id_konajuci, 'texty.vidi') = 0 THEN
    CALL sp_audit_zapis(p_id_konajuci, 'texty.zoznam', 'texty', NULL, NULL, 0);
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRISTUP_ZAMIETNUTY';
  END IF;
  IF (p_predpona IS NOT NULL AND p_predpona NOT REGEXP '(?-i)^[a-z0-9_.]{1,60}$')
     OR (p_typ IS NOT NULL AND p_typ NOT IN ('text','hlaska','chyba','bublina','email_predmet','email_telo')) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  SET v_od = (GREATEST(COALESCE(p_strana, 1), 1) - 1) * 100;
  SELECT t.id, k.kod AS komponent, t.kluc, t.jazyk, t.typ, t.text, t.predvoleny_text, t.parametre, t.povinne_parametre, t.max_dlzka, t.popis,
         t.aktivny, t.verzia, t.zmenene_o, (t.text <> t.predvoleny_text) AS zmeneny,
         (SELECT COUNT(*) FROM texty x
           WHERE (p_predpona IS NULL OR LEFT(x.kluc, CHAR_LENGTH(p_predpona)) = p_predpona)
             AND (p_typ IS NULL OR x.typ = p_typ)
             AND (COALESCE(p_len_zmenene, 0) = 0 OR x.text <> x.predvoleny_text)) AS celkom
    FROM texty t
    JOIN komponenty k ON k.id = t.id_komponenty
   WHERE (p_predpona IS NULL OR LEFT(t.kluc, CHAR_LENGTH(p_predpona)) = p_predpona)
     AND (p_typ IS NULL OR t.typ = p_typ)
     AND (COALESCE(p_len_zmenene, 0) = 0 OR t.text <> t.predvoleny_text)
   ORDER BY t.kluc
   LIMIT 100 OFFSET v_od;
END;

-- ===== Presun existujúcich textov =====
INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, parametre, povinne_parametre, max_dlzka, popis) VALUES
  ((SELECT id FROM komponenty WHERE kod = 'jadro'), 'jadro.web.nazov', 'text', 'Hráme stolové hry', 'Hráme stolové hry', NULL, NULL, 100, 'Názov webu v hlavičke a v titulku stránky'),
  ((SELECT id FROM komponenty WHERE kod = 'jadro'), 'jadro.zaklad.preskocit', 'text', 'Preskočiť na obsah', 'Preskočiť na obsah', NULL, NULL, 100, 'Odkaz pre čítačky obrazovky v hlavičke'),
  ((SELECT id FROM komponenty WHERE kod = 'jadro'), 'jadro.zaklad.menu_popis', 'text', 'Hlavná ponuka', 'Hlavná ponuka', NULL, NULL, 100, 'Popis hlavného menu pre čítačky obrazovky'),
  ((SELECT id FROM komponenty WHERE kod = 'jadro'), 'jadro.menu.uvod', 'text', 'Úvod', 'Úvod', NULL, NULL, 100, 'Položka menu'),
  ((SELECT id FROM komponenty WHERE kod = 'jadro'), 'jadro.menu.pouzivatelia', 'text', 'Používatelia', 'Používatelia', NULL, NULL, 100, 'Položka menu (len s právom)'),
  ((SELECT id FROM komponenty WHERE kod = 'jadro'), 'jadro.menu.odhlasit', 'text', 'Odhlásiť', 'Odhlásiť', NULL, NULL, 100, 'Tlačidlo odhlásenia v menu'),
  ((SELECT id FROM komponenty WHERE kod = 'jadro'), 'jadro.zaklad.pata', 'text', 'Interná vývojová verzia.', 'Interná vývojová verzia.', NULL, NULL, 200, 'Päta stránky'),
  ((SELECT id FROM komponenty WHERE kod = 'jadro'), 'jadro.chyba.server_nadpis', 'chyba', 'Nastala chyba', 'Nastala chyba', NULL, NULL, 100, 'Nadpis všeobecnej chyby servera'),
  ((SELECT id FROM komponenty WHERE kod = 'jadro'), 'jadro.chyba.server_sprava', 'chyba', 'Požiadavku sa nepodarilo spracovať. Skúste to neskôr.', 'Požiadavku sa nepodarilo spracovať. Skúste to neskôr.', NULL, NULL, 300, 'Správa všeobecnej chyby servera'),
  ((SELECT id FROM komponenty WHERE kod = 'jadro'), 'jadro.chyba.csrf', 'chyba', 'Požiadavku sa nepodarilo overiť. Skúste to znova.', 'Požiadavku sa nepodarilo overiť. Skúste to znova.', NULL, NULL, 300, 'Neplatný alebo chýbajúci formulárový token'),
  ((SELECT id FROM komponenty WHERE kod = 'jadro'), 'jadro.chyba.prilis_pokusov', 'chyba', 'Príliš veľa pokusov. Skúste to neskôr.', 'Príliš veľa pokusov. Skúste to neskôr.', NULL, NULL, 300, 'Zamknutie po neúspešných pokusoch (prihlásenie aj kód 2FA)'),
  ((SELECT id FROM komponenty WHERE kod = 'jadro'), 'jadro.chyba.bez_opravnenia_nadpis', 'chyba', 'Nemáte oprávnenie', 'Nemáte oprávnenie', NULL, NULL, 100, 'Nadpis zamietnutého prístupu'),
  ((SELECT id FROM komponenty WHERE kod = 'jadro'), 'jadro.chyba.bez_opravnenia_sprava', 'chyba', 'K tejto stránke nemáte prístup.', 'K tejto stránke nemáte prístup.', NULL, NULL, 300, 'Správa zamietnutého prístupu'),
  ((SELECT id FROM komponenty WHERE kod = 'jadro'), 'jadro.hodnota.ano', 'text', 'áno', 'áno', NULL, NULL, 50, 'Hodnota áno v tabuľkách'),
  ((SELECT id FROM komponenty WHERE kod = 'jadro'), 'jadro.hodnota.nie', 'text', 'nie', 'nie', NULL, NULL, 50, 'Hodnota nie v tabuľkách'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'prihlasenie.nadpis', 'text', 'Prihlásenie', 'Prihlásenie', NULL, NULL, 100, 'Nadpis a titulok stránky prihlásenia'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'prihlasenie.pole_meno', 'text', 'Prihlasovacie meno alebo email', 'Prihlasovacie meno alebo email', NULL, NULL, 100, 'Popis poľa mena'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'prihlasenie.pole_heslo', 'text', 'Heslo', 'Heslo', NULL, NULL, 100, 'Popis poľa hesla'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'prihlasenie.tlacidlo', 'text', 'Prihlásiť', 'Prihlásiť', NULL, NULL, 100, 'Tlačidlo prihlásenia'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'prihlasenie.chyba_vseobecna', 'chyba', 'Prihlásenie sa nepodarilo. Skontrolujte údaje a skúste to znova.', 'Prihlásenie sa nepodarilo. Skontrolujte údaje a skúste to znova.', NULL, NULL, 300, 'JEDINÁ chyba pri zlom mene/hesle/neoverenom e-maile/zamknutí (nesmie prezradiť dôvod)'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'dvojfaktor.nadpis', 'text', 'Overenie kódom', 'Overenie kódom', NULL, NULL, 100, 'Nadpis a titulok stránky overenia kódu'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'dvojfaktor.popis', 'text', 'Zadajte šesťmiestny kód z overovacej aplikácie alebo jeden zo záložných kódov.', 'Zadajte šesťmiestny kód z overovacej aplikácie alebo jeden zo záložných kódov.', NULL, NULL, 300, 'Úvodný text overenia kódu'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'dvojfaktor.pole_kod', 'text', 'Kód z aplikácie alebo záložný kód', 'Kód z aplikácie alebo záložný kód', NULL, NULL, 100, 'Popis poľa kódu'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'dvojfaktor.zapamataj', 'text', 'Zapamätať toto zariadenie (kód sa na ňom nebude pýtať niekoľko dní)', 'Zapamätať toto zariadenie (kód sa na ňom nebude pýtať niekoľko dní)', NULL, NULL, 300, 'Zaškrtávacie políčko zapamätania zariadenia'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'dvojfaktor.tlacidlo', 'text', 'Overiť', 'Overiť', NULL, NULL, 100, 'Tlačidlo overenia kódu'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'dvojfaktor.chyba_kod', 'chyba', 'Kód nie je správny.', 'Kód nie je správny.', NULL, NULL, 300, 'Nesprávny kód 2FA pri prihlásení'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'nastavenie_2fa.nadpis', 'text', 'Zapnutie dvojfaktorového overenia', 'Zapnutie dvojfaktorového overenia', NULL, NULL, 100, 'Nadpis a titulok nastavenia 2FA'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'nastavenie_2fa.uvod', 'text', 'Dvojfaktorové overenie chráni účet aj vtedy, keď niekto zistí vaše heslo. Potrebujete overovaciu aplikáciu v telefóne (napríklad Google Authenticator, Microsoft Authenticator, Aegis alebo FreeOTP).', 'Dvojfaktorové overenie chráni účet aj vtedy, keď niekto zistí vaše heslo. Potrebujete overovaciu aplikáciu v telefóne (napríklad Google Authenticator, Microsoft Authenticator, Aegis alebo FreeOTP).', NULL, NULL, 500, 'Úvod nastavenia 2FA'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'nastavenie_2fa.krok1', 'text', 'V aplikácii pridajte nový účet a zvoľte ručné zadanie kľúča (QR kód pribudne neskôr).', 'V aplikácii pridajte nový účet a zvoľte ručné zadanie kľúča (QR kód pribudne neskôr).', NULL, NULL, 300, 'Krok 1'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'nastavenie_2fa.krok2', 'text', 'Zadajte tento kľúč (typ: časový, 6 číslic, 30 sekúnd):', 'Zadajte tento kľúč (typ: časový, 6 číslic, 30 sekúnd):', NULL, NULL, 300, 'Krok 2 (nasleduje kľúč)'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'nastavenie_2fa.kluc_upozornenie', 'text', 'Kľúč nikomu nehovorte a nikam ho neposielajte. Ak aplikácia chce adresu, použite:', 'Kľúč nikomu nehovorte a nikam ho neposielajte. Ak aplikácia chce adresu, použite:', NULL, NULL, 300, 'Upozornenie pri kľúči (nasleduje adresa)'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'nastavenie_2fa.krok3', 'text', 'Prepíšte sem šesťmiestny kód, ktorý aplikácia ukazuje. Dvojfaktor sa zapne až po správnom kóde.', 'Prepíšte sem šesťmiestny kód, ktorý aplikácia ukazuje. Dvojfaktor sa zapne až po správnom kóde.', NULL, NULL, 300, 'Krok 3'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'nastavenie_2fa.pole_kod', 'text', 'Kód z aplikácie', 'Kód z aplikácie', NULL, NULL, 100, 'Popis poľa kódu'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'nastavenie_2fa.tlacidlo', 'text', 'Zapnúť dvojfaktorové overenie', 'Zapnúť dvojfaktorové overenie', NULL, NULL, 100, 'Tlačidlo zapnutia'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'nastavenie_2fa.chyba_vyprsalo', 'chyba', 'Nastavenie vypršalo. Začnite znova.', 'Nastavenie vypršalo. Začnite znova.', NULL, NULL, 300, 'Relácia nastavenia vypršala'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'nastavenie_2fa.chyba_limit', 'chyba', 'Príliš veľa nesprávnych kódov. Začnite znova (vygeneruje sa nové tajomstvo).', 'Príliš veľa nesprávnych kódov. Začnite znova (vygeneruje sa nové tajomstvo).', NULL, NULL, 300, 'Po 5 nesprávnych kódoch'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'nastavenie_2fa.chyba_kod', 'chyba', 'Kód nie je správny. Skontrolujte čas v telefóne a skúste nový kód.', 'Kód nie je správny. Skontrolujte čas v telefóne a skúste nový kód.', NULL, NULL, 300, 'Nesprávny kód pri nastavení'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'nastavenie_2fa.chyba_uz_zapnute', 'chyba', 'Dvojfaktorové overenie je už zapnuté.', 'Dvojfaktorové overenie je už zapnuté.', NULL, NULL, 300, '2FA už zapnuté (aj nadpis stránky pri návšteve)'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'nastavenie_2fa.chyba_kod_neplatny', 'chyba', 'Kód už nie je platný. Zadajte nový kód z aplikácie.', 'Kód už nie je platný. Zadajte nový kód z aplikácie.', NULL, NULL, 300, 'Kód už bol použitý alebo vypršal'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'nastavenie_2fa.chyba_zlyhalo', 'chyba', 'Zapnutie sa nepodarilo. Skúste to znova.', 'Zapnutie sa nepodarilo. Skúste to znova.', NULL, NULL, 300, 'Všeobecné zlyhanie zapnutia'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'nastavenie_2fa.nadpis_uz_zapnute', 'text', 'Dvojfaktorové overenie', 'Dvojfaktorové overenie', NULL, NULL, 100, 'Titulok stránky pri už zapnutom 2FA'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'zalozne_kody.titulok', 'text', 'Záložné kódy', 'Záložné kódy', NULL, NULL, 100, 'Titulok stránky záložných kódov'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'zalozne_kody.nadpis', 'text', 'Dvojfaktorové overenie je zapnuté', 'Dvojfaktorové overenie je zapnuté', NULL, NULL, 100, 'Nadpis po zapnutí 2FA'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'zalozne_kody.dolezite', 'text', 'Uložte si tieto záložné kódy na bezpečné miesto.', 'Uložte si tieto záložné kódy na bezpečné miesto.', NULL, NULL, 200, 'Zvýraznená veta nad kódmi'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'zalozne_kody.popis', 'text', 'Každý sa dá použiť raz, keď nemáte telefón. Zobrazia sa len teraz a potom ich už nikto nevie zistiť (v databáze je len ich odtlačok).', 'Každý sa dá použiť raz, keď nemáte telefón. Zobrazia sa len teraz a potom ich už nikto nevie zistiť (v databáze je len ich odtlačok).', NULL, NULL, 400, 'Vysvetlenie záložných kódov'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'zalozne_kody.pokracovat', 'text', 'Pokračovať na úvod', 'Pokračovať na úvod', NULL, NULL, 100, 'Odkaz po zobrazení kódov'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'uvod.titulok', 'text', 'Úvod', 'Úvod', NULL, NULL, 100, 'Titulok úvodnej stránky'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'uvod.nadpis', 'text', 'Vitajte', 'Vitajte', NULL, NULL, 100, 'Nadpis úvodnej stránky'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'uvod.text', 'text', 'Ste prihlásený. Toto je úvodná stránka internej vývojovej verzie.', 'Ste prihlásený. Toto je úvodná stránka internej vývojovej verzie.', NULL, NULL, 300, 'Úvodný text'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'uvod.naposledy', 'text', 'Naposledy ste sa prihlásili: {cas} (čas servera). Ak to nebolo vaše prihlásenie, ihneď zmeňte heslo a upovedomte správcu.', 'Naposledy ste sa prihlásili: {cas} (čas servera). Ak to nebolo vaše prihlásenie, ihneď zmeňte heslo a upovedomte správcu.', 'cas', 'cas', 400, 'Posledné prihlásenie (bez tučného písma)'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'uvod.prve_prihlasenie', 'text', 'Toto je vaše prvé prihlásenie.', 'Toto je vaše prvé prihlásenie.', NULL, NULL, 200, 'Pri prvom prihlásení'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'uvod.upozornenie_2fa', 'text', 'Váš účet zatiaľ nemá zapnuté dvojfaktorové overenie.', 'Váš účet zatiaľ nemá zapnuté dvojfaktorové overenie.', NULL, NULL, 300, 'Upozornenie, keď je 2FA vypnuté'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'uvod.odkaz_2fa', 'text', 'Zapnúť dvojfaktorové overenie', 'Zapnúť dvojfaktorové overenie', NULL, NULL, 100, 'Odkaz za upozornením'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'uvod.prava_nadpis', 'text', 'Vaše oprávnenia', 'Vaše oprávnenia', NULL, NULL, 100, 'Nadpis zoznamu práv'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'zoznam.titulok', 'text', 'Používatelia', 'Používatelia', NULL, NULL, 100, 'Titulok a nadpis zoznamu'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'zoznam.hladat', 'text', 'Hľadať (meno, email)', 'Hľadať (meno, email)', NULL, NULL, 100, 'Popis poľa hľadania'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'zoznam.stav', 'text', 'Stav', 'Stav', NULL, NULL, 100, 'Popis filtra stavu'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'zoznam.stav_vsetci', 'text', 'Všetci', 'Všetci', NULL, NULL, 100, 'Voľba filtra'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'zoznam.stav_aktivni', 'text', 'Aktívni', 'Aktívni', NULL, NULL, 100, 'Voľba filtra'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'zoznam.stav_neaktivni', 'text', 'Neaktívni', 'Neaktívni', NULL, NULL, 100, 'Voľba filtra'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'zoznam.filtrovat', 'text', 'Filtrovať', 'Filtrovať', NULL, NULL, 100, 'Tlačidlo filtra'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'zoznam.najdenych', 'text', 'Nájdených: {pocet}', 'Nájdených: {pocet}', 'pocet', 'pocet', 100, 'Počet nájdených'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'zoznam.ziadni', 'text', 'Žiadni používatelia.', 'Žiadni používatelia.', NULL, NULL, 100, 'Prázdny zoznam'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'zoznam.popis_tabulky', 'text', 'Zoznam používateľov', 'Zoznam používateľov', NULL, NULL, 100, 'Skrytý popis tabuľky pre čítačky'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'zoznam.stlpec_meno', 'text', 'Meno', 'Meno', NULL, NULL, 50, 'Hlavička stĺpca'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'zoznam.stlpec_email', 'text', 'Email', 'Email', NULL, NULL, 50, 'Hlavička stĺpca'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'zoznam.stlpec_zobrazene', 'text', 'Zobrazené meno', 'Zobrazené meno', NULL, NULL, 50, 'Hlavička stĺpca'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'zoznam.stlpec_aktivny', 'text', 'Aktívny', 'Aktívny', NULL, NULL, 50, 'Hlavička stĺpca'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'zoznam.stlpec_2fa', 'text', '2FA', '2FA', NULL, NULL, 50, 'Hlavička stĺpca'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'zoznam.stlpec_posledne', 'text', 'Posledné prihlásenie', 'Posledné prihlásenie', NULL, NULL, 50, 'Hlavička stĺpca'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'zoznam.strankovanie', 'text', 'Stránkovanie', 'Stránkovanie', NULL, NULL, 100, 'Popis stránkovania pre čítačky'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'zoznam.predchadzajuca', 'text', 'Predchádzajúca', 'Predchádzajúca', NULL, NULL, 50, 'Odkaz'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'zoznam.dalsia', 'text', 'Ďalšia', 'Ďalšia', NULL, NULL, 50, 'Odkaz'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'zoznam.strana', 'text', 'Strana {strana} z {spolu}', 'Strana {strana} z {spolu}', 'strana,spolu', 'strana,spolu', 100, 'Údaj o strane'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'heslo.chyba_kratke', 'chyba', 'Heslo má mať aspoň {min} znakov. Najlepšie je dlhá veta.', 'Heslo má mať aspoň {min} znakov. Najlepšie je dlhá veta.', 'min', 'min', 300, 'Minimálna dĺžka berie hodnotu z nastavení (heslo_min_dlzka)'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'heslo.chyba_dlhe', 'chyba', 'Heslo môže mať najviac 200 znakov.', 'Heslo môže mať najviac 200 znakov.', NULL, NULL, 300, 'Horný limit dĺžky'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'heslo.chyba_medzery', 'chyba', 'Heslo nesmie obsahovať len medzery.', 'Heslo nesmie obsahovať len medzery.', NULL, NULL, 300, NULL),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'heslo.chyba_rovnake_s_menom', 'chyba', 'Heslo nesmie byť rovnaké ako prihlasovacie meno alebo e-mail.', 'Heslo nesmie byť rovnaké ako prihlasovacie meno alebo e-mail.', NULL, NULL, 300, NULL),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'heslo.chyba_jednoduche', 'chyba', 'Heslo je príliš jednoduché.', 'Heslo je príliš jednoduché.', NULL, NULL, 300, NULL),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'heslo.chyba_ciste', 'chyba', 'Toto heslo je príliš časté. Zvoľte iné.', 'Toto heslo je príliš časté. Zvoľte iné.', NULL, NULL, 300, 'Heslo zo zoznamu bežných hesiel'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'registracia.chyba_pozvanka', 'chyba', 'Pozvánka je neplatná alebo už bola použitá.', 'Pozvánka je neplatná alebo už bola použitá.', NULL, NULL, 300, 'Aj pri neznámej chybe procedúry'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'registracia.chyba_meno_format', 'chyba', 'Prihlasovacie meno má mať 3 až 50 znakov: písmená bez diakritiky, číslice, bodku, podčiarkovník alebo pomlčku.', 'Prihlasovacie meno má mať 3 až 50 znakov: písmená bez diakritiky, číslice, bodku, podčiarkovník alebo pomlčku.', NULL, NULL, 300, NULL),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'registracia.chyba_pouzivatel_existuje', 'chyba', 'Toto prihlasovacie meno alebo e-mail už existuje. Zvoľte iné meno.', 'Toto prihlasovacie meno alebo e-mail už existuje. Zvoľte iné meno.', NULL, NULL, 300, NULL),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'registracia.chyba_meno_neplatne', 'chyba', 'Prihlasovacie meno nie je platné.', 'Prihlasovacie meno nie je platné.', NULL, NULL, 300, NULL),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'heslo.chyba_nezhoduju', 'chyba', 'Heslá sa nezhodujú.', 'Heslá sa nezhodujú.', NULL, NULL, 300, 'Registrácia aj reset hesla'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'heslo.chyba_nove_nezhoduju', 'chyba', 'Nové heslá sa nezhodujú.', 'Nové heslá sa nezhodujú.', NULL, NULL, 300, 'Zmena hesla prihláseným'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'heslo.chyba_sucasne', 'chyba', 'Súčasné heslo nie je správne.', 'Súčasné heslo nie je správne.', NULL, NULL, 300, NULL),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'heslo.chyba_nove_ine', 'chyba', 'Nové heslo musí byť iné ako súčasné.', 'Nové heslo musí byť iné ako súčasné.', NULL, NULL, 300, NULL),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'heslo.chyba_zmena_zlyhala', 'chyba', 'Zmenu sa nepodarilo vykonať.', 'Zmenu sa nepodarilo vykonať.', NULL, NULL, 300, NULL),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'overenie.chyba_odkaz', 'chyba', 'Odkaz je neplatný alebo už vypršal.', 'Odkaz je neplatný alebo už vypršal.', NULL, NULL, 300, 'Reset hesla a overenie'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'email.registracia.predmet', 'email_predmet', 'Overte svoj e-mail', 'Overte svoj e-mail', NULL, NULL, 150, 'Predmet po registrácii z pozvánky'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'email.registracia.telo', 'email_telo', 'Dobrý deň,\n\nvaša registrácia bola prijatá. Svoj e-mail overíte na tomto odkaze (platí 24 hodín):\n{odkaz}\n\nAk ste sa neregistrovali, tento e-mail ignorujte.', 'Dobrý deň,\n\nvaša registrácia bola prijatá. Svoj e-mail overíte na tomto odkaze (platí 24 hodín):\n{odkaz}\n\nAk ste sa neregistrovali, tento e-mail ignorujte.', 'odkaz', 'odkaz', 2000, 'Telo po registrácii; {odkaz} = overovací odkaz s tokenom'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'email.novy_odkaz.predmet', 'email_predmet', 'Overte svoj e-mail', 'Overte svoj e-mail', NULL, NULL, 150, 'Predmet nového odkazu na overenie'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'email.novy_odkaz.telo', 'email_telo', 'Dobrý deň,\n\nnový odkaz na overenie e-mailu (platí 24 hodín):\n{odkaz}\n\nAk ste o odkaz nežiadali, e-mail ignorujte.', 'Dobrý deň,\n\nnový odkaz na overenie e-mailu (platí 24 hodín):\n{odkaz}\n\nAk ste o odkaz nežiadali, e-mail ignorujte.', 'odkaz', 'odkaz', 2000, 'Telo nového odkazu'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'email.reset_hesla.predmet', 'email_predmet', 'Obnovenie hesla', 'Obnovenie hesla', NULL, NULL, 150, 'Predmet resetu hesla'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'email.reset_hesla.telo', 'email_telo', 'Dobrý deň,\n\nheslo obnovíte na tomto odkaze (platí 30 minút, použiť ho možno raz):\n{odkaz}\n\nAk ste o obnovenie nežiadali, e-mail ignorujte, vaše heslo sa nezmenilo.', 'Dobrý deň,\n\nheslo obnovíte na tomto odkaze (platí 30 minút, použiť ho možno raz):\n{odkaz}\n\nAk ste o obnovenie nežiadali, e-mail ignorujte, vaše heslo sa nezmenilo.', 'odkaz', 'odkaz', 2000, 'Telo resetu hesla');
