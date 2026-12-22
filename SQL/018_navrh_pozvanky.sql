-- HRAME_STOLOVE_HRY – krok 018 (NÁVRH, NESPÚŠŤAŤ bez schválenia): vytvorenie, zoznam a zrušenie pozvánok + texty pozvánok, registrácie a overenia e-mailu
-- Aktualizované: 22. 12. 2026 (AFCSEF-PC)
-- ZÁVISÍ OD: 012a (nastavenia), 015–017d. Prijatie pozvánky (sp_pozvanky_prijmi) už existuje a nemení sa.
--
-- A) Dve nové nastavenia (správca ich neskôr zmení cez web): platnosť pozvánky 7 dní, najviac 20 pozvánok za 24 hodín na jedného pozývajúceho.
-- B) sp_pozvanky_over_pravo: spoločná kontrola práva pre všetky tri procedúry (bez opakovaného kódu); zamietnutie ide do auditu.
-- C) sp_pozvanky_vytvor: právo `pouzivatelia.pozyvat`, len v transakcii. V DB je iba hash tokenu, samotný odkaz ide len do e-mailu.
--    Ak na adresu už čaká pozvánka, stará sa zruší a platí nová (vlastnú smie nahradiť každý, cudziu len `pouzivatelia.spravovat`).
--    Existujúci účet aj cudzia čakajúca pozvánka vrátia rovnakú chybu POZVANKA_NEMOZNA, aby sa nedalo zistiť, čo presne je dôvod.
-- D) sp_pozvanky_zoznam: vlastné pozvánky; so `pouzivatelia.spravovat` všetky. Nikdy nevracia hash tokenu. Najviac 100 riadkov na stranu.
-- E) sp_pozvanky_zrus: vlastnú alebo (správca) ktorúkoľvek čakajúcu; cudzia vyzerá ako neexistujúca.
-- F) Audit neobsahuje e-mail ani token.

-- ===== A) nastavenia =====
INSERT INTO nastavenia (kod, hodnota, predvolena, min_hodnota, max_hodnota, jednotka, nazov, popis) VALUES
  ('pozvanky_platnost_dni', 7, 7, 1, 30, 'dni', 'Platnosť pozvánky', 'Ako dlho sa dá z pozvánky zaregistrovať'),
  ('pozvanky_limit_den', 20, 20, 1, 200, 'ks', 'Najviac pozvánok za 24 hodín', 'Limit na jedného pozývajúceho, počítajú sa aj zrušené');

-- ===== B) spoločná kontrola práva =====
DROP PROCEDURE IF EXISTS sp_pozvanky_over_pravo;
CREATE PROCEDURE sp_pozvanky_over_pravo (
  IN p_id_konajuci INT UNSIGNED,
  IN p_akcia       VARCHAR(60),
  IN p_id_pozvanky INT UNSIGNED,
  IN p_aj_spravca  TINYINT
)
BEGIN
  IF p_id_konajuci IS NULL
     OR (fn_ma_pravo(p_id_konajuci, 'pouzivatelia.pozyvat') = 0
         AND NOT (p_aj_spravca = 1 AND fn_ma_pravo(p_id_konajuci, 'pouzivatelia.spravovat') = 1)) THEN
    CALL sp_audit_zapis(p_id_konajuci, p_akcia, 'pozvanky', p_id_pozvanky, NULL, 0);
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRISTUP_ZAMIETNUTY';
  END IF;
END;

-- ===== C) nová pozvánka =====
DROP PROCEDURE IF EXISTS sp_pozvanky_vytvor;
CREATE PROCEDURE sp_pozvanky_vytvor (
  IN  p_id_konajuci INT UNSIGNED,
  IN  p_email       VARCHAR(190),
  IN  p_meno        VARCHAR(80),
  IN  p_token_hash  CHAR(64),
  OUT p_id          INT UNSIGNED
)
BEGIN
  DECLARE v_email VARCHAR(190) DEFAULT LOWER(TRIM(p_email));
  DECLARE v_meno  VARCHAR(80)  DEFAULT NULLIF(TRIM(p_meno), '');
  DECLARE v_zamok INT UNSIGNED;
  DECLARE v_pocet INT DEFAULT 0;

  CALL sp_pozvanky_over_pravo(p_id_konajuci, 'pozvanky.vytvor', NULL, 0);
  IF @@in_transaction = 0 OR fn_je_hash(p_token_hash) = 0
     OR (v_meno IS NOT NULL AND v_meno REGEXP '[[:cntrl:]]') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  IF v_email IS NULL OR v_email NOT LIKE '_%@_%._%' OR v_email REGEXP '[[:space:][:cntrl:]]' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNY_EMAIL';
  END IF;

  -- zámok pozývajúceho: dve súčasné požiadavky neobídu denný limit
  SELECT id INTO v_zamok FROM pouzivatelia WHERE id = p_id_konajuci FOR UPDATE;
  SELECT COUNT(*) INTO v_pocet FROM pozvanky
   WHERE id_pouzivatelia_pozval = p_id_konajuci AND vytvorene > NOW() - INTERVAL 24 HOUR;
  IF v_pocet >= fn_nastavenie('pozvanky_limit_den') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'LIMIT_POZVANOK';
  END IF;

  IF EXISTS (SELECT 1 FROM pouzivatelia WHERE email = v_email)
     OR (fn_ma_pravo(p_id_konajuci, 'pouzivatelia.spravovat') = 0
         AND EXISTS (SELECT 1 FROM pozvanky WHERE email = v_email AND stav = 'odoslana' AND platne_do > NOW()
                                              AND id_pouzivatelia_pozval <> p_id_konajuci)) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'POZVANKA_NEMOZNA';
  END IF;

  UPDATE pozvanky SET stav = 'zrusena' WHERE email = v_email AND stav = 'odoslana';
  INSERT INTO pozvanky (email, meno_pozvaneho, id_pouzivatelia_pozval, token_hash, platne_do)
  VALUES (v_email, v_meno, p_id_konajuci, p_token_hash, NOW() + INTERVAL fn_nastavenie('pozvanky_platnost_dni') DAY);
  SET p_id = LAST_INSERT_ID();
  CALL sp_audit_zapis(p_id_konajuci, 'pozvanky.vytvor', 'pozvanky', p_id, 'nova pozvanka', 1);
END;

-- ===== D) zoznam pozvánok =====
DROP PROCEDURE IF EXISTS sp_pozvanky_zoznam;
CREATE PROCEDURE sp_pozvanky_zoznam (
  IN p_id_konajuci INT UNSIGNED,
  IN p_strana      INT UNSIGNED,
  IN p_na_stranu   SMALLINT UNSIGNED
)
BEGIN
  DECLARE v_na_stranu SMALLINT UNSIGNED DEFAULT LEAST(GREATEST(IFNULL(p_na_stranu, 20), 1), 100);
  DECLARE v_posun     INT UNSIGNED DEFAULT (LEAST(GREATEST(IFNULL(p_strana, 1), 1), 100000) - 1) * v_na_stranu;
  DECLARE v_spravca   TINYINT DEFAULT 0;

  CALL sp_pozvanky_over_pravo(p_id_konajuci, 'pozvanky.zoznam', NULL, 1);
  SET v_spravca = fn_ma_pravo(p_id_konajuci, 'pouzivatelia.spravovat');
  SELECT z.id, z.email, z.meno_pozvaneho, u.prihlasovacie_meno AS pozval, z.platne_do, z.vytvorene,
         IF(z.stav = 'odoslana' AND z.platne_do <= NOW(), 'vyprsana', z.stav) AS stav,
         COUNT(*) OVER () AS celkom
    FROM pozvanky z
    JOIN pouzivatelia u ON u.id = z.id_pouzivatelia_pozval
   WHERE v_spravca = 1 OR z.id_pouzivatelia_pozval = p_id_konajuci
   ORDER BY z.id DESC
   LIMIT v_na_stranu OFFSET v_posun;
END;

-- ===== E) zrušenie pozvánky =====
DROP PROCEDURE IF EXISTS sp_pozvanky_zrus;
CREATE PROCEDURE sp_pozvanky_zrus (
  IN p_id_konajuci INT UNSIGNED,
  IN p_id          INT UNSIGNED
)
BEGIN
  DECLARE v_pozval INT UNSIGNED;
  DECLARE v_stav   VARCHAR(20);

  CALL sp_pozvanky_over_pravo(p_id_konajuci, 'pozvanky.zrus', p_id, 1);
  SELECT id_pouzivatelia_pozval, stav INTO v_pozval, v_stav FROM pozvanky WHERE id = p_id FOR UPDATE;
  IF v_pozval IS NULL
     OR (v_pozval <> p_id_konajuci AND fn_ma_pravo(p_id_konajuci, 'pouzivatelia.spravovat') = 0)
     OR v_stav <> 'odoslana' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'POZVANKA_NEAKTIVNA';
  END IF;
  UPDATE pozvanky SET stav = 'zrusena' WHERE id = p_id;
  CALL sp_audit_zapis(p_id_konajuci, 'pozvanky.zrus', 'pozvanky', p_id, 'odoslana -> zrusena', 1);
END;

-- ===== F) texty: pozvánky, registrácia, overenie e-mailu =====
-- predvoleny_text = text; spoločné veci sa znova nevkladajú (Email, Stav, pravidlá mena a hesla, „Pozvánka je neplatná…“ už v tabuľke sú)
INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, parametre, povinne_parametre, max_dlzka, popis)
  SELECT k.id, v.kluc, v.typ, v.text, v.text, v.parametre, v.povinne, v.max_dlzka, v.popis
    FROM komponenty k
    JOIN (
      SELECT 'jadro' AS komponent, 'jadro.menu.pozvanky' AS kluc, 'text' AS typ, 'Pozvánky' AS text, NULL AS parametre, NULL AS povinne, 100 AS max_dlzka, 'Položka menu a nadpis stránky' AS popis
      UNION ALL SELECT 'pouzivatelia', 'pozvanky.nova_nadpis', 'text', 'Nová pozvánka', NULL, NULL, 100, 'Nadpis formulára'
      UNION ALL SELECT 'pouzivatelia', 'pozvanky.pole_meno', 'text', 'Meno pozvaného (nepovinné)', NULL, NULL, 100, 'Pole formulára'
      UNION ALL SELECT 'pouzivatelia', 'pozvanky.odoslat', 'text', 'Odoslať pozvánku', NULL, NULL, 100, 'Tlačidlo'
      UNION ALL SELECT 'pouzivatelia', 'pozvanky.zrusit', 'text', 'Zrušiť pozvánku', NULL, NULL, 100, 'Tlačidlo v zozname'
      UNION ALL SELECT 'pouzivatelia', 'pozvanky.ziadne', 'text', 'Žiadne pozvánky.', NULL, NULL, 100, 'Prázdny zoznam'
      UNION ALL SELECT 'pouzivatelia', 'pozvanky.stlpec_platne', 'text', 'Platná do', NULL, NULL, 100, 'Stĺpec zoznamu'
      UNION ALL SELECT 'pouzivatelia', 'pozvanky.stlpec_pozval', 'text', 'Kto pozval', NULL, NULL, 100, 'Stĺpec zoznamu'
      UNION ALL SELECT 'pouzivatelia', 'pozvanky.stav_odoslana', 'text', 'Čaká na prijatie', NULL, NULL, 100, 'Stav pozvánky'
      UNION ALL SELECT 'pouzivatelia', 'pozvanky.stav_prijata', 'text', 'Prijatá', NULL, NULL, 100, 'Stav pozvánky'
      UNION ALL SELECT 'pouzivatelia', 'pozvanky.stav_zrusena', 'text', 'Zrušená', NULL, NULL, 100, 'Stav pozvánky'
      UNION ALL SELECT 'pouzivatelia', 'pozvanky.stav_vyprsana', 'text', 'Vypršala', NULL, NULL, 100, 'Stav pozvánky'
      UNION ALL SELECT 'pouzivatelia', 'pozvanky.odoslana', 'text', 'Pozvánka bola odoslaná.', NULL, NULL, 300, 'Hláška po vytvorení'
      UNION ALL SELECT 'pouzivatelia', 'pozvanky.zrusena', 'text', 'Pozvánka bola zrušená.', NULL, NULL, 300, 'Hláška po zrušení'
      UNION ALL SELECT 'pouzivatelia', 'pozvanky.chyba_email', 'chyba', 'E-mailová adresa nie je platná.', NULL, NULL, 300, 'Neplatný e-mail'
      UNION ALL SELECT 'pouzivatelia', 'pozvanky.chyba_nemozna', 'chyba', 'Na túto adresu sa pozvánka nedá poslať.', NULL, NULL, 300, 'Účet existuje alebo čaká cudzia pozvánka (dôvod sa neprezrádza)'
      UNION ALL SELECT 'pouzivatelia', 'pozvanky.chyba_limit', 'chyba', 'Dosiahli ste denný limit pozvánok. Skúste to neskôr.', NULL, NULL, 300, 'Prekročený limit pozvánok za 24 hodín'
      UNION ALL SELECT 'pouzivatelia', 'pozvanky.chyba_neaktivna', 'chyba', 'Túto pozvánku už nie je možné zrušiť.', NULL, NULL, 300, 'Neexistuje, je prijatá alebo zrušená'
      UNION ALL SELECT 'pouzivatelia', 'email.pozvanka.predmet', 'email_predmet', 'Pozvánka na web Hráme stolové hry', NULL, NULL, 150, 'Predmet e-mailu s pozvánkou'
      UNION ALL SELECT 'pouzivatelia', 'email.pozvanka.telo', 'email_telo', 'Dobrý deň,\n\npozývame vás na web Hráme stolové hry. Zaregistrujete sa na tomto odkaze (počet dní platnosti: {dni}, použiť ho možno raz):\n{odkaz}\n\nAk pozvánku nečakáte, tento e-mail ignorujte.', 'odkaz,dni', 'odkaz', 2000, 'Telo e-mailu s pozvánkou; {odkaz} = registračný odkaz s tokenom'
      UNION ALL SELECT 'pouzivatelia', 'registracia.nadpis', 'text', 'Registrácia', NULL, NULL, 100, 'Nadpis stránky'
      UNION ALL SELECT 'pouzivatelia', 'registracia.pole_meno', 'text', 'Prihlasovacie meno', NULL, NULL, 100, 'Pole formulára'
      UNION ALL SELECT 'pouzivatelia', 'registracia.pole_heslo_znova', 'text', 'Heslo ešte raz', NULL, NULL, 100, 'Pole formulára, aj pri zmene a obnove hesla'
      UNION ALL SELECT 'pouzivatelia', 'registracia.tlacidlo', 'text', 'Zaregistrovať sa', NULL, NULL, 100, 'Tlačidlo'
      UNION ALL SELECT 'pouzivatelia', 'registracia.hotovo', 'text', 'Registrácia bola prijatá. Na váš e-mail sme poslali odkaz na jeho overenie.', NULL, NULL, 300, 'Po úspešnej registrácii'
      UNION ALL SELECT 'pouzivatelia', 'overenie.nadpis', 'text', 'Overenie e-mailu', NULL, NULL, 100, 'Nadpis stránky'
      UNION ALL SELECT 'pouzivatelia', 'overenie.tlacidlo', 'text', 'Overiť e-mail', NULL, NULL, 100, 'Overí sa až kliknutím, nie otvorením odkazu (odkazy otvárajú aj antivírusy)'
      UNION ALL SELECT 'pouzivatelia', 'overenie.hotovo', 'text', 'E-mail je overený. Môžete sa prihlásiť.', NULL, NULL, 300, 'Po úspešnom overení'
      UNION ALL SELECT 'pouzivatelia', 'overenie.novy_odkaz', 'text', 'Poslať nový odkaz', NULL, NULL, 100, 'Tlačidlo'
      UNION ALL SELECT 'pouzivatelia', 'overenie.novy_odkaz_hotovo', 'text', 'Ak adresa čaká na overenie, poslali sme na ňu nový odkaz.', NULL, NULL, 300, 'Odpoveď je vždy rovnaká, či účet existuje alebo nie'
    ) v ON v.komponent = k.kod;
