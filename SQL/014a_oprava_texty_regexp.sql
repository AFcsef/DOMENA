-- HRAME_STOLOVE_HRY – krok 014a (oprava SQL 014): regulárne výrazy s malými písmenami rozlišujú veľkosť písma
-- Aktualizované: 22. 12. 2026 (AFCSEF-PC)
-- Chyba z testu: kolácia utf8mb4_unicode_ci robí REGEXP necitlivé na veľkosť písma, takže kľúč ZLY.KLUC, jazyk SK a symbol {Meno} prešli.
-- Oprava: predpona (?-i) vo všetkých regulárnych výrazoch SQL 014 (CHECK na tabuľke, fn_texty_symboly_ok, sp_texty_nacitaj, sp_texty_zoznam).
-- Tabuľka texty je v čase opravy prázdna, takže zmena CHECK nič nezneplatní.

ALTER TABLE texty DROP CONSTRAINT ck_texty_kluc;
ALTER TABLE texty DROP CONSTRAINT ck_texty_jazyk;
ALTER TABLE texty ADD CONSTRAINT ck_texty_kluc  CHECK (kluc REGEXP '(?-i)^[a-z0-9_.]{3,100}$');
ALTER TABLE texty ADD CONSTRAINT ck_texty_jazyk CHECK (jazyk REGEXP '(?-i)^[a-z]{2}$');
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
