-- HRAME_STOLOVE_HRY – krok 014 (NÁVRH, NESPÚŠŤAŤ): tabuľka textov (texty, hlášky, bubliny, e-mailové texty)
-- Aktualizované: 22. 12. 2026 (AFCSEF-PC)
-- STAV: len návrh na kontrolu Martinom. Pred spustením: záloha tabuliek aj procedúr, potom transakčné testy (SQL\testy\test_014_texty.php, ešte nenapísaný), zápis výsledku do MD\HRAME_STOLOVE_HRY_testy.md.
-- ZÁVISÍ OD: 012b (sp_audit_zapis, sp_totp_krok_over), 013 (nič konkrétne), existujúce komponenty/prava/role_prava, fn_ma_pravo.
--
-- Princíp (Martin, 22. 12. 2026): všetky texty webu sú v tabuľke, nie v kóde. Kľúče vytvára len migrácia (SQL 015 ich naplní z existujúcich
-- textov), správca upravuje iba hodnotu. Texty sú obyčajný text (bez HTML), výstup sa v PHP vždy escapuje. Zástupné symboly {meno} sú povolené
-- len z whitelistu v stĺpci `parametre`. Bubliny (tooltipy) sú typ `bublina` s kľúčom `<prvok>.napoveda`.
--
-- Pozor: stĺpce majú kolácie _ci, preto sú regulárne výrazy s malými písmenami písané s (?-i), inak by prijali aj veľké písmená.
--
-- Odchýlky od štandardov (na vedomie):
--  * sp_texty_nacitaj vracia až 200 riadkov (nie 100): ide o verejné texty jednej stránky podľa predpony kľúčov; ostatné zoznamy majú 100.
--  * sp_texty_nacitaj nevyžaduje prihlásenie (texty potrebuje aj prihlasovacia stránka); nikdy nevracia nič iné než kľúč, text a typ.
--  * Práva: texty.vidi, texty.upravit (stránky, hlášky, bubliny), texty.upravit_email (e-mailové texty; vyžaduje čerstvé 2FA). Kódy
--    ostávajú v súčasnej schéme; stĺpec `akcia` v `prava` pribudne v kroku s maticou rolí (SQL 016) a doplní sa.
--  * Žiadny opakovaný kód: kontrola práva a 2FA je vo `sp_texty_over_upravu`, kontrola zástupných symbolov vo `fn_texty_symboly_ok`.

-- 1) Tabuľka texty
CREATE TABLE texty (
  id                     INT UNSIGNED  NOT NULL AUTO_INCREMENT,                       -- PK
  id_komponenty          INT UNSIGNED  NOT NULL,                                      -- modul, kam text patrí (FK komponenty)
  kluc                   VARCHAR(100)  NOT NULL,                                      -- modul.stranka.prvok; UNIQUE spolu s jazyk; malé písmená, číslice, _ a .
  jazyk                  CHAR(2)       NOT NULL DEFAULT 'sk',                         -- zatiaľ len sk
  typ                    ENUM('text','hlaska','chyba','bublina','email_predmet','email_telo') NOT NULL,
  text                   TEXT          NOT NULL,                                      -- aktuálna hodnota (obyčajný text)
  predvoleny_text        TEXT          NOT NULL,                                      -- pôvodná hodnota z migrácie (návrat jedným klikom)
  parametre              VARCHAR(255)  NULL DEFAULT NULL,                             -- povolené zástupné symboly oddelené čiarkou bez medzier, napr. meno,rola
  max_dlzka              SMALLINT UNSIGNED NOT NULL DEFAULT 500,                      -- najviac znakov (bublina odporúčane 300, e-mailové telo viac)
  popis                  VARCHAR(255)  NULL DEFAULT NULL,                             -- kde sa text používa (pre správcu)
  aktivny                TINYINT(1)    NOT NULL DEFAULT 1,
  verzia                 INT UNSIGNED  NOT NULL DEFAULT 1,                            -- optimistické zamykanie (KONFLIKT_ZMENY)
  zmenene_o              DATETIME      NULL DEFAULT NULL,
  id_pouzivatelia_zmenil INT UNSIGNED  NULL DEFAULT NULL,
  PRIMARY KEY (id),
  UNIQUE KEY uq_texty_kluc_jazyk (kluc, jazyk),
  KEY ix_texty_komponent (id_komponenty),
  CONSTRAINT ck_texty_kluc     CHECK (kluc REGEXP '(?-i)^[a-z0-9_.]{3,100}$'),
  CONSTRAINT ck_texty_jazyk    CHECK (jazyk REGEXP '(?-i)^[a-z]{2}$'),
  CONSTRAINT ck_texty_dlzka    CHECK (max_dlzka BETWEEN 1 AND 5000 AND CHAR_LENGTH(text) BETWEEN 1 AND max_dlzka AND CHAR_LENGTH(predvoleny_text) BETWEEN 1 AND max_dlzka),
  CONSTRAINT fk_texty_komponent FOREIGN KEY (id_komponenty) REFERENCES komponenty (id),
  CONSTRAINT fk_texty_zmenil    FOREIGN KEY (id_pouzivatelia_zmenil) REFERENCES pouzivatelia (id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 2) Komponent a práva; správca (admin) dostane všetky tri
-- Číselník modulov pre texty = existujúca tabuľka `komponenty` (žiadna duplicita): texty.id_komponenty -> komponenty.id.
-- Pribúda komponent `jadro` pre spoločné texty (päta, všeobecné chyby, tlačidlá), ktoré nepatria žiadnemu modulu, a komponent `texty` pre správu textov.
-- Texty sa načítavajú aj pri vypnutom komponente (prihlasovacia stránka nesmie zmiznúť); vypnutie komponentu vypína len práva modulu.
INSERT INTO komponenty (kod, nazov, popis) VALUES ('jadro', 'Spoločné', 'Spoločné texty webu: päta, všeobecné chyby, tlačidlá');
INSERT INTO komponenty (kod, nazov, popis) VALUES ('texty', 'Texty a bubliny', 'Texty stránok, hlášky, bubliny a e-mailové texty uložené v databáze');
INSERT INTO prava (id_komponenty, kod, nazov, popis)
SELECT k.id, v.kod, v.nazov, v.popis
  FROM komponenty k
  JOIN (SELECT 'texty.vidi' AS kod, 'Zobraziť texty' AS nazov, 'Zoznam a detail textov, hlášok a bublín' AS popis
        UNION ALL SELECT 'texty.upravit', 'Upraviť texty', 'Zmena textov stránok, hlášok a bublín a obnovenie predvoleného textu'
        UNION ALL SELECT 'texty.upravit_email', 'Upraviť e-mailové texty', 'Zmena textov e-mailových správ (vyžaduje čerstvý kód 2FA)') v
 WHERE k.kod = 'texty';
INSERT INTO role_prava (id_role, id_prava)
SELECT r.id, p.id FROM role r JOIN prava p ON p.kod LIKE 'texty.%' WHERE r.kod = 'admin';

-- 3) Kontrola zástupných symbolov: každý {symbol} musí byť v zozname `parametre`, iné zložené zátvorky sú zakázané.
DROP FUNCTION IF EXISTS fn_texty_symboly_ok;
CREATE FUNCTION fn_texty_symboly_ok (p_text TEXT, p_parametre VARCHAR(255)) RETURNS TINYINT
DETERMINISTIC
BEGIN
  DECLARE v_zvysok TEXT;
  DECLARE v_symbol VARCHAR(40);
  DECLARE v_pocet  TINYINT UNSIGNED DEFAULT 0;
  SET v_zvysok = p_text;
  SET v_symbol = COALESCE(REGEXP_SUBSTR(v_zvysok, '(?-i)\\{[a-z_]{1,30}\\}'), '');
  WHILE v_symbol <> '' DO
    SET v_pocet = v_pocet + 1;
    IF v_pocet > 40 OR p_parametre IS NULL
       OR FIND_IN_SET(SUBSTRING(v_symbol, 2, CHAR_LENGTH(v_symbol) - 2), p_parametre) = 0 THEN
      RETURN 0;
    END IF;
    SET v_zvysok = REPLACE(v_zvysok, v_symbol, '');
    SET v_symbol = COALESCE(REGEXP_SUBSTR(v_zvysok, '(?-i)\\{[a-z_]{1,30}\\}'), '');
  END WHILE;
  -- po odstránení povolených symbolov nesmie ostať žiadna zložená zátvorka
  IF LOCATE('{', v_zvysok) > 0 OR LOCATE('}', v_zvysok) > 0 THEN
    RETURN 0;
  END IF;
  RETURN 1;
END;

-- 4) Spoločná kontrola práva (a podľa potreby čerstvého 2FA) pri úprave textu.
--    p_typ NULL = len predkontrola (musí mať aspoň jedno z práv upravit/upravit_email), inak právo podľa typu;
--    p_overit_2fa = 1 a e-mailový typ = vyžaduje zapnuté 2FA a čerstvý kód.
DROP PROCEDURE IF EXISTS sp_texty_over_upravu;
CREATE PROCEDURE sp_texty_over_upravu (
  IN p_id_konajuci INT UNSIGNED,
  IN p_typ         VARCHAR(20),
  IN p_akcia       VARCHAR(60),
  IN p_id          INT UNSIGNED,
  IN p_totp_krok   BIGINT UNSIGNED,
  IN p_overit_2fa  TINYINT
)
BEGIN
  DECLARE v_email TINYINT DEFAULT 0;
  DECLARE v_smie  TINYINT DEFAULT 0;
  IF p_typ IN ('email_predmet', 'email_telo') THEN
    SET v_email = 1;
  END IF;
  IF p_id_konajuci IS NOT NULL THEN
    IF p_typ IS NULL THEN
      SET v_smie = fn_ma_pravo(p_id_konajuci, 'texty.upravit') OR fn_ma_pravo(p_id_konajuci, 'texty.upravit_email');
    ELSEIF v_email = 1 THEN
      SET v_smie = fn_ma_pravo(p_id_konajuci, 'texty.upravit_email');
    ELSE
      SET v_smie = fn_ma_pravo(p_id_konajuci, 'texty.upravit');
    END IF;
  END IF;
  IF v_smie = 0 THEN
    CALL sp_audit_zapis(p_id_konajuci, p_akcia, 'texty', p_id, NULL, 0);
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRISTUP_ZAMIETNUTY';
  END IF;
  IF p_overit_2fa = 1 AND v_email = 1 THEN
    IF NOT EXISTS (SELECT 1 FROM pouzivatelia WHERE id = p_id_konajuci AND dvojfaktor_zapnuty = 1) THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'DVOJFAKTOR_POTREBNY';
    END IF;
    CALL sp_totp_krok_over(p_id_konajuci, p_totp_krok, p_akcia, 'texty', p_id);
  END IF;
END;

-- 5) Načítanie textov stránky (verejné; len kľúč, text, typ). Prázdny text sa nahradí predvoleným. Predpona kľúčov napr. 'prihlasenie.'.
DROP PROCEDURE IF EXISTS sp_texty_nacitaj;
CREATE PROCEDURE sp_texty_nacitaj (
  IN p_jazyk   CHAR(2),
  IN p_predpona VARCHAR(60)
)
BEGIN
  IF p_jazyk IS NULL OR p_jazyk NOT REGEXP '(?-i)^[a-z]{2}$'
     OR p_predpona IS NULL OR p_predpona NOT REGEXP '(?-i)^[a-z0-9_.]{1,60}$' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  SELECT kluc, IF(text = '', predvoleny_text, text) AS text, typ
    FROM texty
   WHERE jazyk = p_jazyk AND aktivny = 1
     AND LEFT(kluc, CHAR_LENGTH(p_predpona)) = p_predpona
   ORDER BY kluc
   LIMIT 200;
END;

-- 6) Zoznam pre správcu (právo texty.vidi), 100 riadkov na stranu; filter podľa predpony, typu a „zmenené oproti predvolenému".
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
  SELECT t.id, k.kod AS komponent, t.kluc, t.jazyk, t.typ, t.text, t.predvoleny_text, t.parametre, t.max_dlzka, t.popis,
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

-- 7) Zmena hodnoty textu. Chyby: PRISTUP_ZAMIETNUTY, TEXT_NEEXISTUJE, KONFLIKT_ZMENY, NEPLATNA_HODNOTA (dĺžka, HTML, riadiace znaky,
--    nepovolený zástupný symbol), pri e-mailových textoch DVOJFAKTOR_POTREBNY / OVERENIE_2FA. Rovnaká hodnota = bez zmeny.
--    Audit: kľúč a čísla verzií, nikdy nie obsah textu.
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
  DECLARE v_verzia INT UNSIGNED;
  DECLARE v_kontrola TEXT;

  CALL sp_texty_over_upravu(p_id_konajuci, NULL, 'texty.uloz', p_id, NULL, 0);
  IF p_id IS NULL OR p_hodnota IS NULL OR p_verzia IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  SELECT id, kluc, typ, text, max_dlzka, parametre, verzia
    INTO v_id, v_kluc, v_typ, v_text, v_max, v_parametre, v_verzia
    FROM texty WHERE id = p_id FOR UPDATE;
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
     OR fn_texty_symboly_ok(p_hodnota, v_parametre) = 0 THEN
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

-- 8) Návrat na predvolený text (rovnaké práva a pravidlá ako pri zmene).
DROP PROCEDURE IF EXISTS sp_texty_obnov_predvoleny;
CREATE PROCEDURE sp_texty_obnov_predvoleny (
  IN p_id_konajuci INT UNSIGNED,
  IN p_id          INT UNSIGNED,
  IN p_verzia      INT UNSIGNED,
  IN p_totp_krok   BIGINT UNSIGNED
)
BEGIN
  DECLARE v_id INT UNSIGNED;
  DECLARE v_kluc VARCHAR(100);
  DECLARE v_typ VARCHAR(20);
  DECLARE v_text TEXT;
  DECLARE v_predvoleny TEXT;
  DECLARE v_verzia INT UNSIGNED;

  CALL sp_texty_over_upravu(p_id_konajuci, NULL, 'texty.obnov', p_id, NULL, 0);
  IF p_id IS NULL OR p_verzia IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  SELECT id, kluc, typ, text, predvoleny_text, verzia
    INTO v_id, v_kluc, v_typ, v_text, v_predvoleny, v_verzia
    FROM texty WHERE id = p_id FOR UPDATE;
  IF v_id IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'TEXT_NEEXISTUJE';
  END IF;
  CALL sp_texty_over_upravu(p_id_konajuci, v_typ, 'texty.obnov', v_id, NULL, 0);
  IF v_verzia <> p_verzia THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'KONFLIKT_ZMENY';
  END IF;
  IF v_text <> v_predvoleny THEN
    CALL sp_texty_over_upravu(p_id_konajuci, v_typ, 'texty.obnov', v_id, p_totp_krok, 1);
    UPDATE texty
       SET text = v_predvoleny, verzia = verzia + 1, zmenene_o = NOW(), id_pouzivatelia_zmenil = p_id_konajuci
     WHERE id = v_id;
    CALL sp_audit_zapis(p_id_konajuci, 'texty.obnov', 'texty', v_id, CONCAT(v_kluc, ': verzia ', v_verzia, ' -> ', v_verzia + 1), 1);
  END IF;
END;

-- Poznámky:
--  * Do PHP (Db::POVOLENE) pribudnú: sp_texty_nacitaj, sp_texty_zoznam, sp_texty_uloz, sp_texty_obnov_predvoleny (sp_texty_over_upravu a
--    fn_texty_symboly_ok sú interné, PHP ich nevolá).
--  * Tabuľka je po spustení prázdna; SQL 015 ju naplní existujúcimi textami (kľúč, text = predvoleny_text, parametre, typ).
--  * Testy (transakcia + ROLLBACK): zoznam/načítanie bez práva, zmena s právom a bez, konflikt verzie, HTML/riadiace znaky/dĺžka/nepovolený
--    symbol/neuzavretá zátvorka odmietnuté, rovnaká hodnota bez zmeny a bez auditu, e-mailový text bez 2FA odmietnutý a s kódom prejde,
--    obnovenie predvoleného, audit bez obsahu, prázdny text sa pri načítaní nahradí predvoleným, neplatná predpona/jazyk.