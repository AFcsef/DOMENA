-- HRAME_STOLOVE_HRY – krok 012 (NÁVRH, NESPÚŠŤAŤ): zapnutie 2FA a záložné kódy
-- Aktualizované: 22. 12. 2026 (AFCSEF-PC)
-- ZÁVISÍ OD: 012a_navrh_nastavenia.sql (fn_nastavenie) – spúšťa sa až po ňom.
-- STAV: len návrh na schválenie Martinom. Spustiť až po jeho výslovnom „spusti" a po zálohe.
-- Zapnutie 2FA je jedna atomická procedúra: tajomstvo sa do DB zapíše až po správnom kóde z aplikácie, nikdy nevznikne
-- polovičatý stav „tajomstvo uložené, 2FA vypnuté". Záložné kódy sa ukladajú len ako HMAC hash (kódy sú náhodné, 50 bitov).

-- 1) Tabuľka zalozne_kody
CREATE TABLE zalozne_kody (
  id              INT UNSIGNED NOT NULL AUTO_INCREMENT,
  id_pouzivatelia INT UNSIGNED NOT NULL,
  kod_hash        CHAR(64)     NOT NULL,
  pouzity_o       DATETIME     NULL DEFAULT NULL,
  vytvorene       DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_zalozne_kody_kod_hash (kod_hash),
  KEY ix_zalozne_kody_pouzivatel (id_pouzivatelia, pouzity_o),
  CONSTRAINT fk_zalozne_kody_pouzivatel FOREIGN KEY (id_pouzivatelia) REFERENCES pouzivatelia (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 1b) Tabuľka dovercive_zariadenia: „zapamätať toto zariadenie na 30 dní". V DB je len HMAC hash náhodného tokenu z cookie.
CREATE TABLE dovercive_zariadenia (
  id               INT UNSIGNED NOT NULL AUTO_INCREMENT,
  id_pouzivatelia  INT UNSIGNED NOT NULL,
  token_hash       CHAR(64)     NOT NULL,
  platne_do        DATETIME     NOT NULL,
  vytvorene        DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  posledne_pouzitie DATETIME    NULL DEFAULT NULL,
  popis            VARCHAR(80)  NULL DEFAULT NULL,
  zrusene_o        DATETIME     NULL DEFAULT NULL,
  PRIMARY KEY (id),
  UNIQUE KEY uq_dovercive_zariadenia_token_hash (token_hash),
  KEY ix_dovercive_zariadenia_pouzivatel (id_pouzivatelia, zrusene_o, platne_do),
  CONSTRAINT fk_dovercive_zariadenia_pouzivatel FOREIGN KEY (id_pouzivatelia) REFERENCES pouzivatelia (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
-- 2) Zapnutie 2FA (len sám za seba, len s overeným e-mailom, len ak ešte nie je zapnuté)
--    p_tajomstvo = zašifrované tajomstvo (base64), p_krok = krok TOTP kódu, ktorý PHP overil,
--    p_kody_hash = JSON pole presne 10 reťazcov po 64 hex znakov (HMAC hashe záložných kódov)
CREATE PROCEDURE sp_dvojfaktor_zapni (
  IN p_id         INT UNSIGNED,
  IN p_tajomstvo  VARCHAR(255),
  IN p_krok       BIGINT UNSIGNED,
  IN p_kody_hash  LONGTEXT
)
BEGIN
  DECLARE v_spravnych INT DEFAULT 0;

  IF p_id IS NULL OR p_tajomstvo IS NULL OR p_krok IS NULL OR p_kody_hash IS NULL
     OR NOT (p_tajomstvo REGEXP '^[A-Za-z0-9+/=]{40,255}$') OR p_krok < 1 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  IF NOT JSON_VALID(p_kody_hash) OR JSON_TYPE(p_kody_hash) <> 'ARRAY' OR JSON_LENGTH(p_kody_hash) <> 10 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  SELECT COUNT(*) INTO v_spravnych
    FROM JSON_TABLE(p_kody_hash, '$[*]' COLUMNS (h VARCHAR(100) PATH '$')) AS t
   WHERE t.h REGEXP '^[0-9a-f]{64}$';
  IF v_spravnych <> 10 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;

  IF NOT EXISTS (SELECT 1 FROM pouzivatelia WHERE id = p_id AND aktivny = 1 AND email_overeny_o IS NOT NULL) THEN
    INSERT INTO audit_zmien (id_pouzivatelia_konajuci, akcia, objekt, id_objektu, uspesne)
    VALUES (NULL, 'dvojfaktor.zapni', 'pouzivatelia', p_id, 0);
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRISTUP_ZAMIETNUTY';
  END IF;
  IF EXISTS (SELECT 1 FROM pouzivatelia WHERE id = p_id AND dvojfaktor_zapnuty = 1) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'DVOJFAKTOR_UZ_ZAPNUTY';
  END IF;
  -- čerstvosť kroku (±1 krok = ±30 s) a jednorazovosť
  IF ABS(CAST(p_krok AS SIGNED) - CAST(FLOOR(UNIX_TIMESTAMP() / 30) AS SIGNED)) > 1 THEN
    INSERT INTO audit_zmien (id_pouzivatelia_konajuci, akcia, objekt, id_objektu, uspesne)
    VALUES (p_id, 'dvojfaktor.zapni', 'pouzivatelia', p_id, 0);
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'OVERENIE_2FA';
  END IF;

  DELETE FROM dovercive_zariadenia WHERE id_pouzivatelia = p_id;
  DELETE FROM zalozne_kody WHERE id_pouzivatelia = p_id;
  INSERT INTO zalozne_kody (id_pouzivatelia, kod_hash)
  SELECT p_id, t.h FROM JSON_TABLE(p_kody_hash, '$[*]' COLUMNS (h CHAR(64) PATH '$')) AS t;
  UPDATE pouzivatelia
     SET dvojfaktor_tajomstvo = p_tajomstvo, dvojfaktor_zapnuty = 1, dvojfaktor_posledny_krok = p_krok
   WHERE id = p_id;
  INSERT INTO audit_zmien (id_pouzivatelia_konajuci, akcia, objekt, id_objektu, zmeny, uspesne)
  VALUES (p_id, 'dvojfaktor.zapni', 'pouzivatelia', p_id, 'dvojfaktor_tajomstvo, zalozne_kody', 1);
END;

-- 3) Použitie záložného kódu pri prihlásení (jednorazové, atomicky). p_ok = 1 ak kód platil.
CREATE PROCEDURE sp_dvojfaktor_zalozny_kod_pouzi (
  IN  p_id       INT UNSIGNED,
  IN  p_kod_hash CHAR(64),
  OUT p_ok       TINYINT
)
BEGIN
  SET p_ok = 0;
  IF p_id IS NULL OR p_kod_hash IS NULL OR NOT (p_kod_hash REGEXP '^[0-9a-f]{64}$') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  UPDATE zalozne_kody z
    JOIN pouzivatelia p ON p.id = z.id_pouzivatelia AND p.aktivny = 1 AND p.dvojfaktor_zapnuty = 1
     SET z.pouzity_o = NOW()
   WHERE z.id_pouzivatelia = p_id AND z.kod_hash = p_kod_hash AND z.pouzity_o IS NULL;
  IF ROW_COUNT() = 1 THEN
    SET p_ok = 1;
  END IF;
  INSERT INTO audit_zmien (id_pouzivatelia_konajuci, akcia, objekt, id_objektu, uspesne)
  VALUES (NULL, 'dvojfaktor.zalozny_kod', 'pouzivatelia', p_id, p_ok);
END;

-- 4) Počet nepoužitých záložných kódov (na upozornenie, že dochádzajú). Len sám za seba.
CREATE PROCEDURE sp_dvojfaktor_zalozne_kody_pocet (
  IN p_id INT UNSIGNED
)
BEGIN
  IF p_id IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  SELECT COUNT(*) AS zostava FROM zalozne_kody WHERE id_pouzivatelia = p_id AND pouzity_o IS NULL;
END;

-- 5) Zapamätanie zariadenia po SPRÁVNOM kóde 2FA (PHP volá len po úspešnom overení). Len sám za seba, len pri zapnutom 2FA.
--    Max. 10 zariadení na používateľa (najstaršie sa zruší). Platnosť 30 dní, pre administrátora 7 dní.
CREATE PROCEDURE sp_dovercive_zariadenie_pridaj (
  IN p_id         INT UNSIGNED,
  IN p_token_hash CHAR(64),
  IN p_popis      VARCHAR(80)
)
BEGIN
  -- hodnoty z tabuľky nastavenia (SQL 012a), meniteľné administrátorom
  DECLARE v_dni INT DEFAULT fn_nastavenie('dovercive_dni_bezny');
  DECLARE v_max INT DEFAULT fn_nastavenie('dovercive_max_zariadeni') - 1;
  IF p_id IS NULL OR p_token_hash IS NULL OR NOT (p_token_hash REGEXP '^[0-9a-f]{64}$') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pouzivatelia WHERE id = p_id AND aktivny = 1 AND dvojfaktor_zapnuty = 1) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRISTUP_ZAMIETNUTY';
  END IF;
  -- administrátor (role s kódom 'admin') má skrátenú platnosť na 7 dní (rozhodnutie Martina 22. 12. 2026)
  IF EXISTS (SELECT 1 FROM pouzivatelia_role pr JOIN role r ON r.id = pr.id_role AND r.kod = 'admin' AND r.aktivna = 1
              WHERE pr.id_pouzivatelia = p_id AND (pr.platne_od IS NULL OR pr.platne_od <= NOW()) AND (pr.platne_do IS NULL OR pr.platne_do > NOW())) THEN
    SET v_dni = fn_nastavenie('dovercive_dni_admin');
  END IF;
  UPDATE dovercive_zariadenia SET zrusene_o = NOW()
   WHERE id_pouzivatelia = p_id AND zrusene_o IS NULL
     AND id NOT IN (SELECT id FROM (SELECT id FROM dovercive_zariadenia
                                     WHERE id_pouzivatelia = p_id AND zrusene_o IS NULL AND platne_do > NOW()
                                     ORDER BY vytvorene DESC LIMIT v_max) AS nove);
  INSERT INTO dovercive_zariadenia (id_pouzivatelia, token_hash, platne_do, popis)
  VALUES (p_id, p_token_hash, DATE_ADD(NOW(), INTERVAL v_dni DAY), LEFT(p_popis, 80));
  INSERT INTO audit_zmien (id_pouzivatelia_konajuci, akcia, objekt, id_objektu, uspesne)
  VALUES (p_id, 'dvojfaktor.zapamataj_zariadenie', 'pouzivatelia', p_id, 1);
END;

-- 6) Kontrola cookie pri prihlásení (po správnom hesle). p_ok = 1 ak zariadenie platí.
--    Neplatí, ak: zrušené, po platnosti, vytvorené PRED poslednou zmenou hesla, alebo 2FA už nie je zapnuté / účet neaktívny.
CREATE PROCEDURE sp_dovercive_zariadenie_over (
  IN  p_id         INT UNSIGNED,
  IN  p_token_hash CHAR(64),
  OUT p_ok         TINYINT
)
BEGIN
  SET p_ok = 0;
  IF p_id IS NULL OR p_token_hash IS NULL OR NOT (p_token_hash REGEXP '^[0-9a-f]{64}$') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  UPDATE dovercive_zariadenia d
    JOIN pouzivatelia p ON p.id = d.id_pouzivatelia AND p.aktivny = 1 AND p.dvojfaktor_zapnuty = 1
     SET d.posledne_pouzitie = NOW()
   WHERE d.id_pouzivatelia = p_id AND d.token_hash = p_token_hash
     AND d.zrusene_o IS NULL AND d.platne_do > NOW()
     AND (p.heslo_zmenene_o IS NULL OR d.vytvorene >= p.heslo_zmenene_o);
  IF ROW_COUNT() = 1 THEN
    SET p_ok = 1;
  END IF;
END;

-- 7) Zrušenie všetkých zapamätaných zariadení (tlačidlo „odhlásiť zo všetkých zariadení"; aj po zmene hesla a vypnutí 2FA).
CREATE PROCEDURE sp_dovercive_zariadenia_zrus (
  IN p_id INT UNSIGNED
)
BEGIN
  IF p_id IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  UPDATE dovercive_zariadenia SET zrusene_o = NOW() WHERE id_pouzivatelia = p_id AND zrusene_o IS NULL;
  INSERT INTO audit_zmien (id_pouzivatelia_konajuci, akcia, objekt, id_objektu, uspesne)
  VALUES (p_id, 'dvojfaktor.zrus_zariadenia', 'pouzivatelia', p_id, 1);
END;

-- Zapamätané zariadenie (cookie __Host-hsh_2fa: HttpOnly, Secure, SameSite=Lax, 30 dní, 32 náhodných bajtov):
--  * zmena aj reset hesla ho zneplatnia automaticky (podmienka vytvorene >= heslo_zmenene_o), vypnutie a opätovné zapnutie 2FA
--    ich maže (DELETE v sp_dvojfaktor_zapni); deaktivácia účtu ich robí neplatnými (aktivny = 1).
--  * Citlivé akcie (fyzické mazanie, zmena/vypnutie 2FA, zmena hesla) vyžadujú ČERSTVÝ kód aj na zapamätanom zariadení.
--  * Kompromis: ukradnutá cookie + heslo obíde 2FA do konca platnosti. Preto: HttpOnly, hash v DB, zrušenie jedným tlačidlom,
--    a pre administrátora je platnosť skrátená na 7 dní (schválil Martin).
-- Poznámky k návrhu:
--  * Vypnutie 2FA a vygenerovanie nových záložných kódov (vyžaduje čerstvý kód 2FA alebo záložný kód) sa navrhne zvlášť.
--  * Záložný kód 2FA nezaznamenáva krok TOTP, preto použitie záložného kódu neovplyvňuje ochranu proti opakovaniu TOTP.
--  * Šifrovací kľúč tajomstva je v konfigurácii mimo DB: lokálny a serverový kľúč musia byť rovnaké, inak sa po nasadení
--    tajomstvo nedá dešifrovať (preto 2FA zapnúť až po ustálení produkčných kľúčov, alebo kľúč preniesť).
