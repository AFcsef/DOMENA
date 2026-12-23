-- HRAME_STOLOVE_HRY – krok 032: ďalšie voľby vzhľadu (pozadie, režim, písmo, tvary, hustota, názov, logo)
-- Aktualizované: 23. 12. 2026 (AFCSEF-PC). Schválené (Martin: "nadefinujeme nastavenie vzhladu ...", "pridaj a tlacitko editovat", "daj").

ALTER TABLE vzhlad
  ADD COLUMN pozadie    CHAR(7) NOT NULL DEFAULT '#f6f7f9' AFTER farba,
  ADD COLUMN rezim      ENUM('svetly','tmavy','system') NOT NULL DEFAULT 'svetly' AFTER pozadie,
  ADD COLUMN pismo      ENUM('system','siroke','patkove') NOT NULL DEFAULT 'system' AFTER rezim,
  ADD COLUMN velkost    ENUM('mala','bezna','velka') NOT NULL DEFAULT 'bezna' AFTER pismo,
  ADD COLUMN zaoblenie  ENUM('ziadne','male','stredne','velke') NOT NULL DEFAULT 'stredne' AFTER velkost,
  ADD COLUMN hustota    ENUM('kompaktna','bezna','vzdusna') NOT NULL DEFAULT 'bezna' AFTER zaoblenie,
  ADD COLUMN logo       MEDIUMTEXT CHARACTER SET ascii COLLATE ascii_bin NULL DEFAULT NULL AFTER hustota,
  ADD CONSTRAINT ck_vzhlad_pozadie CHECK (pozadie REGEXP '^#[0-9a-f]{6}$');

DROP PROCEDURE IF EXISTS sp_vzhlad_nacitaj;

CREATE PROCEDURE sp_vzhlad_nacitaj ()
BEGIN
  SELECT farba, pozadie, rezim, pismo, velkost, zaoblenie, hustota, logo IS NOT NULL AS ma_logo, verzia FROM vzhlad WHERE id = 1;
END;

CREATE PROCEDURE sp_vzhlad_logo ()
BEGIN
  SELECT logo FROM vzhlad WHERE id = 1;
END;

DROP PROCEDURE IF EXISTS sp_vzhlad_zmen;

CREATE PROCEDURE sp_vzhlad_zmen (
  IN p_id_konajuci INT UNSIGNED,
  IN p_farba       VARCHAR(20),
  IN p_pozadie     VARCHAR(20),
  IN p_rezim       VARCHAR(20),
  IN p_pismo       VARCHAR(20),
  IN p_velkost     VARCHAR(20),
  IN p_zaoblenie   VARCHAR(20),
  IN p_hustota     VARCHAR(20),
  IN p_nazov       VARCHAR(200),
  IN p_logo_akcia  TINYINT,
  IN p_logo        MEDIUMTEXT CHARACTER SET ascii,
  IN p_verzia      INT UNSIGNED
)
BEGIN
  DECLARE v_pred VARCHAR(255);
  DECLARE v_po VARCHAR(255);
  DECLARE v_logo MEDIUMTEXT CHARACTER SET ascii;
  DECLARE v_nazov TEXT;
  DECLARE v_verzia INT UNSIGNED;

  IF p_id_konajuci IS NULL OR fn_ma_pravo(p_id_konajuci, 'vzhlad.upravit') = 0 THEN
    CALL sp_audit_zapis(p_id_konajuci, 'vzhlad.zmen', 'vzhlad', 1, NULL, 0);
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRISTUP_ZAMIETNUTY';
  END IF;
  IF p_verzia IS NULL
     OR p_farba IS NULL OR p_farba NOT REGEXP '^#[0-9a-f]{6}$'
     OR p_pozadie IS NULL OR p_pozadie NOT REGEXP '^#[0-9a-f]{6}$'
     OR p_rezim IS NULL OR p_rezim NOT IN ('svetly','tmavy','system')
     OR p_pismo IS NULL OR p_pismo NOT IN ('system','siroke','patkove')
     OR p_velkost IS NULL OR p_velkost NOT IN ('mala','bezna','velka')
     OR p_zaoblenie IS NULL OR p_zaoblenie NOT IN ('ziadne','male','stredne','velke')
     OR p_hustota IS NULL OR p_hustota NOT IN ('kompaktna','bezna','vzdusna')
     OR p_nazov IS NULL OR CHAR_LENGTH(TRIM(p_nazov)) < 2 OR CHAR_LENGTH(p_nazov) > 60 OR p_nazov REGEXP '[<>{}[:cntrl:]]'
     OR p_logo_akcia IS NULL OR p_logo_akcia NOT IN (0, 1, 2)
     OR (p_logo_akcia = 1 AND (p_logo IS NULL OR CHAR_LENGTH(p_logo) > 280000 OR p_logo NOT REGEXP '^iVBORw0KGgo[A-Za-z0-9+/]+={0,2}$'))
  THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;

  SELECT CONCAT_WS(' ', farba, pozadie, rezim, pismo, velkost, zaoblenie, hustota), logo, verzia
    INTO v_pred, v_logo, v_verzia FROM vzhlad WHERE id = 1 FOR UPDATE;
  IF v_verzia <> p_verzia THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'KONFLIKT_ZMENY';
  END IF;
  SELECT text INTO v_nazov FROM texty WHERE kluc = 'jadro.web.nazov' AND jazyk = 'sk' FOR UPDATE;
  SET v_po = CONCAT_WS(' ', p_farba, p_pozadie, p_rezim, p_pismo, p_velkost, p_zaoblenie, p_hustota);

  IF v_po <> v_pred OR BINARY p_nazov <> BINARY v_nazov OR (p_logo_akcia = 1 AND NOT (v_logo <=> p_logo)) OR (p_logo_akcia = 2 AND v_logo IS NOT NULL) THEN
    UPDATE vzhlad
       SET farba = p_farba, pozadie = p_pozadie, rezim = p_rezim, pismo = p_pismo, velkost = p_velkost, zaoblenie = p_zaoblenie, hustota = p_hustota,
           logo = CASE p_logo_akcia WHEN 1 THEN p_logo WHEN 2 THEN NULL ELSE logo END,
           verzia = verzia + 1, zmenene_o = NOW(), id_pouzivatelia_zmenil = p_id_konajuci
     WHERE id = 1;
    IF BINARY p_nazov <> BINARY v_nazov THEN
      UPDATE texty SET text = p_nazov, verzia = verzia + 1 WHERE kluc = 'jadro.web.nazov' AND jazyk = 'sk';
    END IF;
    CALL sp_audit_zapis(p_id_konajuci, 'vzhlad.zmen', 'vzhlad', 1,
      LEFT(CONCAT(v_pred, ' | ', v_po, IF(BINARY p_nazov <> BINARY v_nazov, CONCAT(' | nazov: ', p_nazov), ''), IF(p_logo_akcia = 0, '', IF(p_logo_akcia = 1, ' | nove logo', ' | logo odstranene'))), 500), 1);
  END IF;
END;

UPDATE texty SET text = 'Farby, písmo, tvary, názov a logo pre celý web.', predvoleny_text = 'Farby, písmo, tvary, názov a logo pre celý web.' WHERE kluc = 'vzhlad.popis' AND jazyk = 'sk';

UPDATE texty SET text = 'Obnoviť predvolené', predvoleny_text = 'Obnoviť predvolené' WHERE kluc = 'vzhlad.povodna' AND jazyk = 'sk';

UPDATE texty SET text = 'Skontrolujte vybrané hodnoty.', predvoleny_text = 'Skontrolujte vybrané hodnoty.' WHERE kluc = 'vzhlad.chyba_neplatna' AND jazyk = 'sk';

INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, max_dlzka, popis)
  SELECT k.id, v.kluc, v.typ, v.text, v.text, v.max_dlzka, v.popis
    FROM komponenty k
    JOIN (
      SELECT 'vzhlad.pole_pozadie' AS kluc, 'text' AS typ, 'Pozadie stránky (svetlý režim)' AS text, 60 AS max_dlzka, 'Popis poľa' AS popis
      UNION ALL SELECT 'vzhlad.pole_rezim', 'text', 'Režim', 40, 'Popis poľa'
      UNION ALL SELECT 'vzhlad.rezim.svetly', 'text', 'Svetlý', 40, 'Voľba režimu'
      UNION ALL SELECT 'vzhlad.rezim.tmavy', 'text', 'Tmavý', 40, 'Voľba režimu'
      UNION ALL SELECT 'vzhlad.rezim.system', 'text', 'Podľa zariadenia', 40, 'Voľba režimu'
      UNION ALL SELECT 'vzhlad.pole_pismo', 'text', 'Typ písma', 40, 'Popis poľa'
      UNION ALL SELECT 'vzhlad.pismo.system', 'text', 'Systémové', 40, 'Voľba písma'
      UNION ALL SELECT 'vzhlad.pismo.siroke', 'text', 'Široké', 40, 'Voľba písma'
      UNION ALL SELECT 'vzhlad.pismo.patkove', 'text', 'Pätkové', 40, 'Voľba písma'
      UNION ALL SELECT 'vzhlad.pole_velkost', 'text', 'Veľkosť písma', 40, 'Popis poľa'
      UNION ALL SELECT 'vzhlad.velkost.mala', 'text', 'Menšia', 40, 'Voľba veľkosti'
      UNION ALL SELECT 'vzhlad.bezna', 'text', 'Bežná', 40, 'Bežná veľkosť aj hustota'
      UNION ALL SELECT 'vzhlad.velkost.velka', 'text', 'Väčšia', 40, 'Voľba veľkosti'
      UNION ALL SELECT 'vzhlad.pole_zaoblenie', 'text', 'Zaoblenie rohov', 40, 'Popis poľa'
      UNION ALL SELECT 'vzhlad.zaoblenie.ziadne', 'text', 'Žiadne', 40, 'Voľba zaoblenia'
      UNION ALL SELECT 'vzhlad.zaoblenie.male', 'text', 'Malé', 40, 'Voľba zaoblenia'
      UNION ALL SELECT 'vzhlad.zaoblenie.stredne', 'text', 'Stredné', 40, 'Voľba zaoblenia'
      UNION ALL SELECT 'vzhlad.zaoblenie.velke', 'text', 'Veľké', 40, 'Voľba zaoblenia'
      UNION ALL SELECT 'vzhlad.pole_hustota', 'text', 'Hustota', 40, 'Popis poľa'
      UNION ALL SELECT 'vzhlad.hustota.kompaktna', 'text', 'Kompaktná', 40, 'Voľba hustoty'
      UNION ALL SELECT 'vzhlad.hustota.vzdusna', 'text', 'Vzdušná', 40, 'Voľba hustoty'
      UNION ALL SELECT 'vzhlad.pole_nazov', 'text', 'Názov webu', 40, 'Popis poľa'
      UNION ALL SELECT 'vzhlad.pole_logo', 'text', 'Logo (PNG, najviac 200 kB a 512 × 512 bodov)', 80, 'Popis poľa'
      UNION ALL SELECT 'vzhlad.logo_ziadne', 'text', 'Bez loga', 40, 'Zobrazenie, keď logo nie je'
      UNION ALL SELECT 'vzhlad.logo_odstranit', 'text', 'Odstrániť logo', 40, 'Zaškrtávacie pole'
      UNION ALL SELECT 'vzhlad.chyba_pozadie', 'chyba', 'Pozadie je príliš tmavé, text by sa nedal čítať. Vyberte svetlejšie.', 200, 'Nízky kontrast pozadia'
      UNION ALL SELECT 'vzhlad.chyba_nazov', 'chyba', 'Názov musí mať 2 až 60 znakov a nesmie obsahovať zložené ani špicaté zátvorky.', 200, 'Zlý názov'
      UNION ALL SELECT 'vzhlad.chyba_logo', 'chyba', 'Logo sa nepodarilo prijať. Použite obrázok PNG do 200 kB a 512 × 512 bodov.', 200, 'Zlý súbor'
    ) v ON k.kod = 'vzhlad';
