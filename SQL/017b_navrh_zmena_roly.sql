-- HRAME_STOLOVE_HRY – krok 017b (NÁVRH, NESPÚŠŤAŤ): zmena roly používateľovi jedným krokom + podklady pre oznámenie e-mailom + texty
-- Aktualizované: 22. 12. 2026 (AFCSEF-PC)
-- STAV: len návrh na schválenie Martinom. Pred spustením: záloha DB, test (SQL\testy\test_017b_zmena_roly.php, ešte nenapísaný), zápis do MD\HRAME_STOLOVE_HRY_testy.md.
-- ZÁVISÍ OD: 016, 017.
--
-- A) sp_pouzivatelia_role_vymen: správca vymení jednu rolu používateľa za inú (jedna transakcia, platí hneď – práva sa čítajú z DB pri každej požiadavke).
--    Právo `pouzivatelia.spravovat`, vždy čerstvý kód 2FA (zadáva sa až po všetkých ostatných kontrolách, takže pri neplatnej hodnote sa nespotrebuje).
--    Poistky: nie vlastnej roly (VLASTNA_ZMENA), stará rola musí byť priradená (PRIRADENIE_NEEXISTUJE), nová nesmie byť už priradená (UZ_PRIRADENA),
--    nová musí byť aktívna (ROLA_NEAKTIVNA), nikdy nie posledný aktívny správca (POSLEDNY_SPRAVCA). Zámky v pevnom poradí: používateľ, potom roly podľa id.
--    Audit: kód starej -> kód novej roly (bez hodnôt a tajomstiev).
-- B) sp_pouzivatelia_role_zoznam: role používateľa (na detail a pre dialóg zmeny); vlastné role vidí každý, cudzie len `pouzivatelia.zobrazit`.
-- C) sp_pouzivatelia_efektivne_prava: DOPLNENÉ o stĺpce komponent_nazov, nazov, akcia a zoradenie podľa matice – z toho PHP zloží e-mail
--    „aká rola a aké oprávnenia platia“ (názvy zo stĺpcov komponenty/prava, nie z kódu). Stĺpec `kod` ostáva, takže Prava::moje funguje bez zmeny.
-- D) Oznámenie e-mailom: pošle PHP až PO COMMIT-e a len po odpovedi „Áno“ v dialógu (dialóg Áno/Nie bez predvolenej voľby pri každej zmene používateľa).
--    Neúspešné odoslanie zmenu nevracia späť. Odoslanie z webu je zatiaľ VYPNUTÉ (do produkcie), lokálne sa e-mail zapíše do logy/posta_lokalna.log.
--    E-mail neobsahuje žiadne tajomstvá; posiela sa len na overený e-mail (email_overeny_o).
-- E) Texty (jedna rola = jeden text, zjednotené podľa pravidla): e-mail zmeny roly, dialóg a chyby detailu používateľa.

-- ===== C) efektívne práva s čitateľnými názvami =====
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
  SELECT p.kod, k.nazov AS komponent_nazov, p.nazov, p.akcia
    FROM prava p
    JOIN komponenty k ON k.id = p.id_komponenty AND k.aktivny = 1
   WHERE p.aktivne = 1 AND fn_ma_pravo(p_id, p.kod) = 1
   ORDER BY k.poradie, k.nazov, p.poradie, p.kod
   LIMIT 100;
END;

-- ===== B) role používateľa =====
DROP PROCEDURE IF EXISTS sp_pouzivatelia_role_zoznam;
CREATE PROCEDURE sp_pouzivatelia_role_zoznam (
  IN p_id_konajuci INT UNSIGNED,
  IN p_id          INT UNSIGNED
)
BEGIN
  IF p_id_konajuci IS NULL OR p_id IS NULL
     OR (p_id_konajuci <> p_id AND fn_ma_pravo(p_id_konajuci, 'pouzivatelia.zobrazit') = 0)
     OR NOT EXISTS (SELECT 1 FROM pouzivatelia WHERE id = p_id_konajuci AND aktivny = 1) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRISTUP_ZAMIETNUTY';
  END IF;
  SELECT r.id, r.kod, r.nazov, r.aktivna, ur.platne_od, ur.platne_do
    FROM pouzivatelia_role ur
    JOIN role r ON r.id = ur.id_role
   WHERE ur.id_pouzivatelia = p_id
   ORDER BY r.nazov
   LIMIT 100;
END;

-- ===== A) zmena roly =====
DROP PROCEDURE IF EXISTS sp_pouzivatelia_role_vymen;
CREATE PROCEDURE sp_pouzivatelia_role_vymen (
  IN p_id_konajuci INT UNSIGNED,
  IN p_id          INT UNSIGNED,
  IN p_id_stara    INT UNSIGNED,
  IN p_id_nova     INT UNSIGNED,
  IN p_totp_krok   BIGINT UNSIGNED
)
BEGIN
  DECLARE v_kod_stara VARCHAR(40);
  DECLARE v_kod_nova  VARCHAR(40);
  DECLARE v_aktivna_nova TINYINT;
  DECLARE v_inych_adminov INT DEFAULT 0;
  DECLARE v_zamok INT;

  CALL sp_role_over_upravu(p_id_konajuci, 'spravovat', 'pouzivatelia.role_vymen', p_id_nova, NULL, 0);
  IF p_id IS NULL OR p_id_stara IS NULL OR p_id_nova IS NULL OR p_id_stara = p_id_nova THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  IF p_id = p_id_konajuci THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'VLASTNA_ZMENA';
  END IF;
  -- pevné poradie zámkov: používateľ, potom roly podľa id (obe naraz, zoradené)
  SELECT id INTO v_zamok FROM pouzivatelia WHERE id = p_id FOR UPDATE;
  IF v_zamok IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'POUZIVATEL_NEEXISTUJE';
  END IF;
  SELECT COUNT(*) INTO v_zamok FROM (SELECT id FROM role WHERE id IN (p_id_stara, p_id_nova) ORDER BY id FOR UPDATE) z;
  SELECT kod INTO v_kod_stara FROM role WHERE id = p_id_stara;
  SELECT kod, aktivna INTO v_kod_nova, v_aktivna_nova FROM role WHERE id = p_id_nova;
  IF v_kod_stara IS NULL OR v_kod_nova IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'ROLA_NEEXISTUJE';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pouzivatelia_role WHERE id_pouzivatelia = p_id AND id_role = p_id_stara) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRIRADENIE_NEEXISTUJE';
  END IF;
  IF EXISTS (SELECT 1 FROM pouzivatelia_role WHERE id_pouzivatelia = p_id AND id_role = p_id_nova) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'UZ_PRIRADENA';
  END IF;
  IF v_aktivna_nova = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'ROLA_NEAKTIVNA';
  END IF;
  IF v_kod_stara = 'admin' THEN
    SELECT COUNT(DISTINCT u.id) INTO v_inych_adminov
      FROM pouzivatelia u
      JOIN pouzivatelia_role ur ON ur.id_pouzivatelia = u.id
      JOIN role r ON r.id = ur.id_role AND r.kod = 'admin' AND r.aktivna = 1
     WHERE u.aktivny = 1 AND u.id <> p_id
       AND (ur.platne_od IS NULL OR ur.platne_od <= NOW())
       AND (ur.platne_do IS NULL OR ur.platne_do >  NOW());
    IF v_inych_adminov = 0 THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'POSLEDNY_SPRAVCA';
    END IF;
  END IF;
  -- čerstvý kód 2FA sa spotrebuje až po všetkých kontrolách
  CALL sp_role_over_upravu(p_id_konajuci, 'spravovat', 'pouzivatelia.role_vymen', p_id_nova, p_totp_krok, 1);
  DELETE FROM pouzivatelia_role WHERE id_pouzivatelia = p_id AND id_role = p_id_stara;
  INSERT INTO pouzivatelia_role (id_pouzivatelia, id_role) VALUES (p_id, p_id_nova);
  CALL sp_audit_zapis(p_id_konajuci, 'pouzivatelia.role_vymen', 'pouzivatelia', p_id, CONCAT(v_kod_stara, ' -> ', v_kod_nova), 1);
END;

-- ===== E) texty =====
INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, parametre, povinne_parametre, max_dlzka, popis) VALUES
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'email.zmena_roly.predmet', 'email_predmet', 'Zmena vašej roly', 'Zmena vašej roly', NULL, NULL, 150, 'Predmet e-mailu o zmene roly'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'email.zmena_roly.telo', 'email_telo',
   'Dobrý deň {meno},\n\nvaša rola sa zmenila. Nová rola: {rola}.\n\nVaše platné oprávnenia:\n{opravnenia}\n\nAk so zmenou nesúhlasíte, obráťte sa na správcu.',
   'Dobrý deň {meno},\n\nvaša rola sa zmenila. Nová rola: {rola}.\n\nVaše platné oprávnenia:\n{opravnenia}\n\nAk so zmenou nesúhlasíte, obráťte sa na správcu.',
   'meno,rola,opravnenia', 'rola,opravnenia', 2000, 'Telo e-mailu o zmene roly: nová rola a platné oprávnenia po moduloch'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'detail.roly_nadpis', 'text', 'Roly používateľa', 'Roly používateľa', NULL, NULL, 100, 'Nadpis časti s rolami v detaile používateľa'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'detail.rola_nova', 'text', 'Nová rola', 'Nová rola', NULL, NULL, 100, 'Pole výberu novej roly'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'detail.vymenit', 'text', 'Zmeniť rolu', 'Zmeniť rolu', NULL, NULL, 100, 'Tlačidlo zmeny roly'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'detail.oznamit_otazka', 'text', 'Poslať používateľovi oznámenie o zmene e-mailom?', 'Poslať používateľovi oznámenie o zmene e-mailom?', NULL, NULL, 200, 'Dialóg po potvrdení zmeny (Áno/Nie bez predvolenej voľby)'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'detail.oznamit_ano', 'text', 'Áno, poslať e-mail', 'Áno, poslať e-mail', NULL, NULL, 100, 'Odpoveď Áno v dialógu o oznámení'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'detail.oznamit_nie', 'text', 'Nie, neposielať', 'Nie, neposielať', NULL, NULL, 100, 'Odpoveď Nie v dialógu o oznámení'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'detail.rola_zmenena', 'hlaska', 'Rola bola zmenená.', 'Rola bola zmenená.', NULL, NULL, 100, 'Hláška po zmene roly bez oznámenia'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'detail.oznamenie_odoslane', 'hlaska', 'Rola bola zmenená a oznámenie bolo odoslané.', 'Rola bola zmenená a oznámenie bolo odoslané.', NULL, NULL, 150, 'Hláška po zmene roly s oznámením'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'detail.oznamenie_zlyhalo', 'chyba', 'Rola bola zmenená, ale oznámenie sa nepodarilo odoslať.', 'Rola bola zmenená, ale oznámenie sa nepodarilo odoslať.', NULL, NULL, 150, 'Zmena prebehla, e-mail nie'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'detail.chyba_vlastna', 'chyba', 'Vlastnú rolu si zmeniť nemôžete.', 'Vlastnú rolu si zmeniť nemôžete.', NULL, NULL, 200, 'Poistka: nie vlastná rola'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'detail.chyba_posledny_spravca', 'chyba', 'Nemožno odobrať rolu poslednému správcovi.', 'Nemožno odobrať rolu poslednému správcovi.', NULL, NULL, 200, 'Poistka: posledný správca'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'detail.chyba_priradenie', 'chyba', 'Používateľ túto rolu nemá alebo už má vybranú novú rolu.', 'Používateľ túto rolu nemá alebo už má vybranú novú rolu.', NULL, NULL, 200, 'Stará rola nie je priradená alebo je nová už priradená'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'detail.chyba_rola_neaktivna', 'chyba', 'Vybraná rola je neaktívna.', 'Vybraná rola je neaktívna.', NULL, NULL, 200, 'Nová rola je neaktívna'),
  ((SELECT id FROM komponenty WHERE kod = 'pouzivatelia'), 'detail.chyba_pouzivatel', 'chyba', 'Používateľ neexistuje.', 'Používateľ neexistuje.', NULL, NULL, 200, 'Používateľ sa nenašiel');