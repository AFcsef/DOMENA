-- 036: odporúčané znaky hesla (neblokujú) a prehľad „Vaše oprávnenia“ po komponentoch
-- 23. 12. 2026. Schválené (Martin: "daj ako odporucanie nie povinne ale zarad do kontroly", "zapracuj").
SET NAMES utf8mb4;

INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, parametre, povinne_parametre, max_dlzka, popis)
  SELECT k.id, v.kluc, 'text', v.text, v.text, v.parametre, v.parametre, v.max_dlzka, v.popis
    FROM komponenty k
    JOIN (
      SELECT 'pouzivatelia' AS komponent, 'heslo.pravidla_povinne' AS kluc, 'Povinné' AS text, NULL AS parametre, 100 AS max_dlzka, 'Nadpis skupiny pravidiel hesla' AS popis
      UNION ALL SELECT 'pouzivatelia', 'heslo.pravidla_odporucane', 'Odporúčané, uloženie neblokujú', NULL, 100, 'Nadpis skupiny pravidiel hesla'
      UNION ALL SELECT 'pouzivatelia', 'heslo.pravidlo_uniknute', 'Nie je bežné ani uniknuté (overí sa pri uložení)', NULL, 100, 'Pravidlo, ktoré overuje len server'
      UNION ALL SELECT 'pouzivatelia', 'heslo.pravidlo_male', 'Malé písmeno (a–z)', NULL, 100, 'Odporúčané pravidlo hesla'
      UNION ALL SELECT 'pouzivatelia', 'heslo.pravidlo_velke', 'Veľké písmeno (A–Z)', NULL, 100, 'Odporúčané pravidlo hesla'
      UNION ALL SELECT 'pouzivatelia', 'heslo.pravidlo_cislica', 'Číslica (0–9)', NULL, 100, 'Odporúčané pravidlo hesla'
      UNION ALL SELECT 'pouzivatelia', 'heslo.pravidlo_znak', 'Špeciálny znak (! ? # …)', NULL, 100, 'Odporúčané pravidlo hesla'
      UNION ALL SELECT 'jadro', 'jadro.pripravujeme', 'Pripravujeme', NULL, 50, 'Značka pri funkcii, ktorá ešte nemá obrazovku'
      UNION ALL SELECT 'pouzivatelia', 'profil.prava_suhrn', 'Počet oprávnení: {pocet}, počet komponentov: {komponenty}.', 'pocet,komponenty', 200, 'Súhrn nad kartami oprávnení'
      UNION ALL SELECT 'pouzivatelia', 'profil.prava_popis', 'Zobrazujú sa len komponenty, v ktorých máte právo. Pri značke Pripravujeme obrazovka pribudne neskôr.', NULL, 200, 'Vysvetlenie nad kartami oprávnení'
      UNION ALL SELECT 'pouzivatelia', 'profil.prava_komponent', 'Komponent: {komponent}', 'komponent', 100, 'Podnadpis karty oprávnení'
      UNION ALL SELECT 'pouzivatelia', 'profil.prava_rola', 'Rola: {rola}', 'rola', 200, 'Značka s názvom roly'
    ) v ON v.komponent = k.kod;

UPDATE prava SET popis = 'Zoznam používateľov a detail každého z nich.' WHERE kod = 'pouzivatelia.zobrazit';

UPDATE prava SET nazov = 'Pozývať nových používateľov', popis = 'Pošlete pozvánku e-mailom, aby sa človek mohol zaregistrovať.' WHERE kod = 'pouzivatelia.pozyvat';

UPDATE prava SET popis = 'Upravíte používateľov, roly, práva a pozvánky.' WHERE kod = 'pouzivatelia.spravovat';

UPDATE prava SET nazov = 'Deaktivovať účty', popis = 'Zablokovanie účtu používateľa.' WHERE kod = 'pouzivatelia.deaktivovat';

UPDATE prava SET nazov = 'Osobné údaje (GDPR)', popis = 'Export údajov a nevratná anonymizácia používateľa.' WHERE kod = 'pouzivatelia.gdpr';

UPDATE prava SET nazov = 'Meniť e-mail inému používateľovi', popis = 'Nový e-mail začne platiť po potvrdení z odkazu; na zadanie treba kód 2FA.' WHERE kod = 'pouzivatelia.email_zmenit';

UPDATE prava SET nazov = 'Meniť vlastný záložný e-mail', popis = 'Záložný e-mail slúži na obnovu vášho hesla.' WHERE kod = 'pouzivatelia.zalozny_email';

UPDATE prava SET popis = 'Pozriete si nastavenia a moduly webu.' WHERE kod = 'nastavenia.zobrazit';

UPDATE prava SET nazov = 'Spravovať nastavenia', popis = 'Zmeníte nastavenia webu a správu modulov.' WHERE kod = 'nastavenia.spravovat';

UPDATE prava SET nazov = 'Upraviť vzhľad webu', popis = 'Farby, písmo, názov a logo pre celý web. Osobný vzhľad si môže meniť každý.' WHERE kod = 'vzhlad.upravit';

UPDATE prava SET popis = 'Prehľad textov stránok, hlášok a bublín.' WHERE kod = 'texty.vidi';

UPDATE prava SET popis = 'Zmena textov stránok, hlášok a bublín.' WHERE kod = 'texty.upravit';

UPDATE prava SET nazov = 'Upraviť texty e-mailov', popis = 'Zmena predmetu a znenia e-mailov (nie adries); treba kód 2FA.' WHERE kod = 'texty.upravit_email';

UPDATE prava SET popis = 'Pridanie návrhu novej hry do katalógu.' WHERE kod = 'hry.navrhnut';

UPDATE prava SET popis = 'Schválenie alebo zamietnutie návrhu hry.' WHERE kod = 'hry.schvalit';

DROP PROCEDURE IF EXISTS sp_pouzivatelia_efektivne_prava;

CREATE PROCEDURE sp_pouzivatelia_efektivne_prava (
  IN p_id_konajuci INT UNSIGNED,
  IN p_id          INT UNSIGNED
)
BEGIN
  IF p_id_konajuci IS NULL OR p_id IS NULL
     OR (p_id_konajuci <> p_id AND fn_ma_pravo(p_id_konajuci, 'pouzivatelia.zobrazit') = 0)
     OR NOT EXISTS (SELECT 1 FROM pouzivatelia WHERE id = p_id_konajuci AND aktivny = 1) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRISTUP_ZAMIETNUTY';
  END IF;
  SELECT p.kod, k.nazov AS komponent_nazov, p.nazov, p.akcia, k.kod AS komponent_kod, p.popis
    FROM prava p
    JOIN komponenty k ON k.id = p.id_komponenty AND k.aktivny = 1
   WHERE p.aktivne = 1 AND fn_ma_pravo(p_id, p.kod) = 1
   ORDER BY k.poradie, k.nazov, p.poradie, p.kod
   LIMIT 100;
END;

-- jednotný pravopis „e-mail“ v textoch (symboly {email} ostávajú)
UPDATE texty SET text = REPLACE(REPLACE(text, 'Email', 'E-mail'), ' email', ' e-mail'),
       predvoleny_text = REPLACE(REPLACE(predvoleny_text, 'Email', 'E-mail'), ' email', ' e-mail')
 WHERE BINARY text LIKE '%Email%' OR BINARY text LIKE '% email%' OR BINARY predvoleny_text LIKE '%Email%' OR BINARY predvoleny_text LIKE '% email%';

UPDATE prava SET popis = REPLACE(popis, ' email', ' e-mail'), nazov = REPLACE(nazov, ' email', ' e-mail')
 WHERE BINARY popis LIKE '% email%' OR BINARY nazov LIKE '% email%';
