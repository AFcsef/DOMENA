-- 039: obrazovka Texty a bubliny (zoznam s hľadaním a filtrom podľa komponentu, počty, texty obrazovky)
-- 23. 12. 2026. Schválené (Martin: "zapracuj a pridaj aj rolu" = povolenia k textom).
-- Práva texty.vidi / texty.upravit / texty.upravit_email už existujú (014); zápis robia sp_texty_uloz a sp_texty_obnov_predvoleny (014, 015).
SET NAMES utf8mb4;

DROP PROCEDURE IF EXISTS sp_texty_zoznam;

CREATE PROCEDURE sp_texty_zoznam (
  IN p_id_konajuci INT UNSIGNED,
  IN p_komponent   VARCHAR(40),
  IN p_typ         VARCHAR(20),
  IN p_hladaj      VARCHAR(100),
  IN p_len_zmenene TINYINT,
  IN p_strana      INT UNSIGNED
)
BEGIN
  DECLARE v_od INT UNSIGNED;
  IF p_id_konajuci IS NULL OR fn_ma_pravo(p_id_konajuci, 'texty.vidi') = 0 THEN
    CALL sp_audit_zapis(p_id_konajuci, 'texty.zoznam', 'texty', NULL, NULL, 0);
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRISTUP_ZAMIETNUTY';
  END IF;
  IF (p_komponent IS NOT NULL AND p_komponent NOT REGEXP '(?-i)^[a-z_]{1,40}$')
     OR (p_typ IS NOT NULL AND p_typ NOT IN ('text','hlaska','chyba','bublina','email','email_predmet','email_telo')) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  SET v_od = (GREATEST(COALESCE(p_strana, 1), 1) - 1) * 100;
  SELECT t.id, k.kod AS komponent, k.nazov AS komponent_nazov, t.kluc, t.typ, t.text, t.predvoleny_text, t.parametre,
         t.povinne_parametre, t.max_dlzka, t.popis, t.verzia, (t.text <> t.predvoleny_text) AS zmeneny, COUNT(*) OVER () AS celkom
    FROM texty t
    JOIN komponenty k ON k.id = t.id_komponenty
   WHERE (p_komponent IS NULL OR k.kod = p_komponent)
     AND (p_typ IS NULL OR t.typ = p_typ OR (p_typ = 'email' AND t.typ IN ('email_predmet','email_telo')))
     AND (p_hladaj IS NULL OR LOCATE(p_hladaj, t.kluc) > 0 OR LOCATE(p_hladaj, t.text) > 0 OR LOCATE(p_hladaj, COALESCE(t.popis, '')) > 0)
     AND (COALESCE(p_len_zmenene, 0) = 0 OR t.text <> t.predvoleny_text)
   ORDER BY t.kluc
   LIMIT 100 OFFSET v_od;
END;

DROP PROCEDURE IF EXISTS sp_texty_pocty;

CREATE PROCEDURE sp_texty_pocty (IN p_id_konajuci INT UNSIGNED)
BEGIN
  IF p_id_konajuci IS NULL OR fn_ma_pravo(p_id_konajuci, 'texty.vidi') = 0 THEN
    CALL sp_audit_zapis(p_id_konajuci, 'texty.zoznam', 'texty', NULL, NULL, 0);
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRISTUP_ZAMIETNUTY';
  END IF;
  SELECT k.kod AS komponent, k.nazov, COUNT(*) AS pocet, SUM(t.typ IN ('email_predmet','email_telo')) AS emaily
    FROM texty t
    JOIN komponenty k ON k.id = t.id_komponenty
   GROUP BY k.id, k.kod, k.nazov
   ORDER BY k.id;
END;

INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, parametre, povinne_parametre, max_dlzka, popis)
  SELECT k.id, v.kluc, 'text', v.text, v.text, v.parametre, v.parametre, 200, v.popis
    FROM komponenty k
    JOIN (
      SELECT 'jadro' AS komponent, 'jadro.menu.texty' AS kluc, 'Texty a bubliny' AS text, NULL AS parametre, 'Položka menu a nadpis obrazovky textov' AS popis
      UNION ALL SELECT 'jadro', 'sprava_textov.prava', 'Máte právo: {prava}', 'prava', 'Obrazovka textov: prehľad práv'
      UNION ALL SELECT 'jadro', 'sprava_textov.pravo_vidi', 'zobraziť', NULL, 'Obrazovka textov: právo zobraziť'
      UNION ALL SELECT 'jadro', 'sprava_textov.pravo_upravit', 'meniť texty', NULL, 'Obrazovka textov: právo upraviť'
      UNION ALL SELECT 'jadro', 'sprava_textov.pravo_email', 'upraviť e-maily (2FA)', NULL, 'Obrazovka textov: právo upraviť e-maily'
      UNION ALL SELECT 'jadro', 'sprava_textov.hladat', 'Hľadať v textoch…', NULL, 'Obrazovka textov: pole hľadania'
      UNION ALL SELECT 'jadro', 'sprava_textov.tlacidlo_hladat', 'Hľadať', NULL, 'Obrazovka textov: tlačidlo hľadania'
      UNION ALL SELECT 'jadro', 'sprava_textov.typ_vsetky', 'Všetky typy', NULL, 'Obrazovka textov: filter typu'
      UNION ALL SELECT 'jadro', 'sprava_textov.typ_text', 'Stránka', NULL, 'Obrazovka textov: typ textu'
      UNION ALL SELECT 'jadro', 'sprava_textov.typ_hlaska', 'Hláška', NULL, 'Obrazovka textov: typ textu'
      UNION ALL SELECT 'jadro', 'sprava_textov.typ_chyba', 'Chyba', NULL, 'Obrazovka textov: typ textu'
      UNION ALL SELECT 'jadro', 'sprava_textov.typ_bublina', 'Bublina', NULL, 'Obrazovka textov: typ textu'
      UNION ALL SELECT 'jadro', 'sprava_textov.typ_email', 'E-mailový text', NULL, 'Obrazovka textov: typ textu'
      UNION ALL SELECT 'jadro', 'sprava_textov.len_zmenene', 'Len zmenené', NULL, 'Obrazovka textov: filter zmenených'
      UNION ALL SELECT 'jadro', 'sprava_textov.vsetko', 'Všetko', NULL, 'Obrazovka textov: všetky komponenty'
      UNION ALL SELECT 'jadro', 'sprava_textov.emaily', 'E-maily', NULL, 'Obrazovka textov: skupina e-mailov'
      UNION ALL SELECT 'jadro', 'sprava_textov.komponenty', 'Komponenty', NULL, 'Obrazovka textov: popis zoznamu komponentov'
      UNION ALL SELECT 'jadro', 'sprava_textov.nic', 'Nič sa nenašlo.', NULL, 'Obrazovka textov: prázdny výsledok'
      UNION ALL SELECT 'jadro', 'sprava_textov.nechat_symboly', 'Premenné v zátvorkách {zatvorky} nemeňte.', 'zatvorky', 'Obrazovka textov: pomoc pri úprave'
      UNION ALL SELECT 'jadro', 'sprava_textov.povodny', 'Pôvodný text: {text}', 'text', 'Obrazovka textov: pôvodný text'
      UNION ALL SELECT 'jadro', 'sprava_textov.obnovit', 'Vrátiť pôvodný text', NULL, 'Obrazovka textov: tlačidlo obnovenia'
      UNION ALL SELECT 'jadro', 'sprava_textov.znakov', 'Najviac {pocet} znakov', 'pocet', 'Obrazovka textov: limit dĺžky'
      UNION ALL SELECT 'jadro', 'sprava_textov.zamok', 'Pred uložením sa vyžaduje kód 2FA', NULL, 'Obrazovka textov: e-mailový text'
      UNION ALL SELECT 'jadro', 'sprava_textov.chyba_neplatne', 'Text sa nepodarilo uložiť: je prázdny, pridlhý, obsahuje nepovolené znaky alebo v ňom chýba premenná.', NULL, 'Obrazovka textov: chyba hodnoty'
      UNION ALL SELECT 'jadro', 'sprava_textov.chyba_konflikt', 'Text medzitým zmenil niekto iný. Skontrolujte aktuálnu hodnotu a uložte znova.', NULL, 'Obrazovka textov: súbežná zmena'
      UNION ALL SELECT 'jadro', 'sprava_textov.dalsia', 'Ďalšia strana', NULL, 'Obrazovka textov: stránkovanie'
      UNION ALL SELECT 'jadro', 'sprava_textov.predosla', 'Predošlá strana', NULL, 'Obrazovka textov: stránkovanie'
    ) v ON v.komponent = k.kod;
