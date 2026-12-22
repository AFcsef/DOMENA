-- HRAME_STOLOVE_HRY – krok 012a (NÁVRH, NESPÚŠŤAŤ): nastavenia webu meniteľné administrátorom
-- Aktualizované: 22. 12. 2026 (AFCSEF-PC)
-- STAV: len návrh na schválenie Martinom. Spúšťa sa PRED 012 (012 číta hodnoty cez fn_nastavenie). Najprv záloha, potom transakčný test.
-- Princíp: pevné čísla sa presúvajú z kódu do tabuľky; každá hodnota má povolené minimum a maximum, takže administrátor
-- nemôže bezpečnosť oslabiť pod rozumnú hranicu (napr. dĺžka hesla pod 12, zamknutie pod 3 pokusy). Čítanie a zmena len cez procedúry.

-- 1) Tabuľka nastavenia (všetky hodnoty sú celé čísla; áno/nie = 0/1)
CREATE TABLE nastavenia (
  id                       INT UNSIGNED NOT NULL AUTO_INCREMENT,
  kod                      VARCHAR(60)  NOT NULL,
  hodnota                  INT          NOT NULL,
  predvolena               INT          NOT NULL,
  min_hodnota              INT          NOT NULL,
  max_hodnota              INT          NOT NULL,
  jednotka                 VARCHAR(20)  NULL DEFAULT NULL,
  nazov                    VARCHAR(100) NOT NULL,
  popis                    VARCHAR(255) NULL DEFAULT NULL,
  citlive                  TINYINT(1)   NOT NULL DEFAULT 1,   -- 1 = zmena vyžaduje čerstvý kód 2FA
  verzia                   INT UNSIGNED NOT NULL DEFAULT 1,   -- optimistické zamykanie (KONFLIKT_ZMENY)
  zmenene_o                DATETIME     NULL DEFAULT NULL,
  id_pouzivatelia_zmenil   INT UNSIGNED NULL DEFAULT NULL,
  PRIMARY KEY (id),
  UNIQUE KEY uq_nastavenia_kod (kod),
  CONSTRAINT ck_nastavenia_rozsah CHECK (min_hodnota <= max_hodnota AND hodnota BETWEEN min_hodnota AND max_hodnota
                                         AND predvolena BETWEEN min_hodnota AND max_hodnota),
  CONSTRAINT fk_nastavenia_zmenil FOREIGN KEY (id_pouzivatelia_zmenil) REFERENCES pouzivatelia (id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 2) Počiatočné hodnoty (zhodujú sa s doterajšími pevnými číslami)
INSERT INTO nastavenia (kod, hodnota, predvolena, min_hodnota, max_hodnota, jednotka, nazov, popis) VALUES
 ('dovercive_dni_bezny',   30, 30, 1,  90,  'dni',     'Zapamätanie zariadenia – bežný používateľ', 'Ako dlho sa po overení kódom nepýta 2FA na tom istom zariadení'),
 ('dovercive_dni_admin',    7,  7, 1,  30,  'dni',     'Zapamätanie zariadenia – administrátor',    'To isté pre administrátora (krátke, lebo ide o citlivý účet)'),
 ('dovercive_max_zariadeni',10, 10, 1,  50,  'ks',      'Najviac zapamätaných zariadení',            'Pri prekročení sa najstaršie zruší'),
 ('prihlasenie_pokusy',     5,  5, 3,  20,  'pokusy',   'Neúspešné pokusy do zamknutia účtu',        'Počet po sebe idúcich zlých hesiel alebo kódov'),
 ('prihlasenie_zamok_min', 15, 15, 5,  1440,'minúty',   'Prvé zamknutie účtu',                       'Pri opakovaní sa dvojnásobí'),
 ('prihlasenie_zamok_max_hod',24,24,1, 168, 'hodiny',   'Najdlhšie zamknutie účtu',                  'Horná hranica zdvojovania'),
 ('prihlasenie_ip_pokusy', 20, 20, 5,  500, 'pokusy',   'Neúspešné pokusy z jednej IP',              'V okne nižšie; IP sa ukladá len ako hash'),
 ('prihlasenie_ip_okno_min',15,15, 5,  240, 'minúty',   'Okno pre limit pokusov z IP',               NULL),
 ('heslo_min_dlzka',       14, 14, 12, 64,  'znaky',    'Minimálna dĺžka hesla',                     'Platí pre nové a zmenené heslá'),
 ('relacia_necinnost_min', 30, 30, 5,  480, 'minúty',   'Odhlásenie po nečinnosti',                  NULL);

-- 3) Právo a komponenta
INSERT INTO komponenty (kod, nazov, popis) VALUES ('nastavenia', 'Nastavenia webu', 'Parametre zabezpečenia a prihlasovania');
INSERT INTO prava (id_komponenty, kod, nazov, popis)
SELECT k.id, v.kod, v.nazov, v.popis
  FROM komponenty k
  JOIN (SELECT 'nastavenia.zobrazit' AS kod, 'Zobraziť nastavenia' AS nazov, 'Čítanie nastavení webu' AS popis
        UNION ALL SELECT 'nastavenia.spravovat', 'Meniť nastavenia', 'Zmena parametrov zabezpečenia a prihlasovania') v
 WHERE k.kod = 'nastavenia';
INSERT INTO role_prava (id_role, id_prava)
SELECT r.id, p.id FROM role r JOIN prava p ON p.kod LIKE 'nastavenia.%' WHERE r.kod = 'admin';

-- 4) Funkcia na čítanie hodnoty v ostatných procedúrach (len na interné použitie v procedúrach; PHP volá len povolené CALL).
--    Neznáma hodnota je chyba, nie ticho zlá predvolená hodnota.
CREATE FUNCTION fn_nastavenie (p_kod VARCHAR(60)) RETURNS INT
READS SQL DATA
BEGIN
  DECLARE v_hodnota INT;
  SELECT hodnota INTO v_hodnota FROM nastavenia WHERE kod = p_kod;
  IF v_hodnota IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NASTAVENIE_NEEXISTUJE';
  END IF;
  RETURN v_hodnota;
END;

-- 5) Zoznam nastavení (právo nastavenia.zobrazit)
CREATE PROCEDURE sp_nastavenia_zoznam (
  IN p_id_konajuci INT UNSIGNED
)
BEGIN
  IF p_id_konajuci IS NULL OR fn_ma_pravo(p_id_konajuci, 'nastavenia.zobrazit') = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRISTUP_ZAMIETNUTY';
  END IF;
  SELECT id, kod, hodnota, predvolena, min_hodnota, max_hodnota, jednotka, nazov, popis, citlive, verzia, zmenene_o
    FROM nastavenia ORDER BY kod LIMIT 100;
END;

-- 6) Zmena jednej hodnoty (právo nastavenia.spravovat).
--    * hodnota musí byť v rozsahu min až max (inak NEPLATNA_HODNOTA),
--    * optimistické zamykanie: p_verzia musí zodpovedať aktuálnej (inak KONFLIKT_ZMENY),
--    * citlivé nastavenie vyžaduje zapnuté 2FA u konajúceho a čerstvý krok TOTP (PHP kód overí, DB stráži čerstvosť a opakovanie),
--    * rovnaká hodnota = bez zmeny (idempotentné), audit s hodnotami (sú to len čísla, nie tajomstvá).
CREATE PROCEDURE sp_nastavenia_zmen (
  IN p_id_konajuci INT UNSIGNED,
  IN p_kod         VARCHAR(60),
  IN p_hodnota     INT,
  IN p_verzia      INT UNSIGNED,
  IN p_totp_krok   BIGINT UNSIGNED
)
BEGIN
  DECLARE v_id INT UNSIGNED;
  DECLARE v_stara INT;
  DECLARE v_min INT;
  DECLARE v_max INT;
  DECLARE v_citlive TINYINT;
  DECLARE v_verzia INT UNSIGNED;
  DECLARE v_2fa TINYINT;
  DECLARE v_posledny BIGINT UNSIGNED;

  IF p_id_konajuci IS NULL OR fn_ma_pravo(p_id_konajuci, 'nastavenia.spravovat') = 0 THEN
    INSERT INTO audit_zmien (id_pouzivatelia_konajuci, akcia, objekt, id_objektu, uspesne)
    VALUES (p_id_konajuci, 'nastavenia.zmen', 'nastavenia', NULL, 0);
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRISTUP_ZAMIETNUTY';
  END IF;
  IF p_kod IS NULL OR p_hodnota IS NULL OR p_verzia IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;

  -- riadok sa zamkne (poradie zámkov: najprv nastavenia, potom pouzivatelia)
  SELECT id, hodnota, min_hodnota, max_hodnota, citlive, verzia
    INTO v_id, v_stara, v_min, v_max, v_citlive, v_verzia
    FROM nastavenia WHERE kod = p_kod FOR UPDATE;
  IF v_id IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NASTAVENIE_NEEXISTUJE';
  END IF;
  IF p_hodnota < v_min OR p_hodnota > v_max THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  IF v_verzia <> p_verzia THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'KONFLIKT_ZMENY';
  END IF;
  -- rovnaká hodnota = bez zmeny, nič sa nezapisuje
  IF p_hodnota <> v_stara THEN
    IF v_citlive = 1 THEN
      SELECT dvojfaktor_zapnuty, dvojfaktor_posledny_krok INTO v_2fa, v_posledny
        FROM pouzivatelia WHERE id = p_id_konajuci FOR UPDATE;
      IF v_2fa <> 1 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'DVOJFAKTOR_POTREBNY';
      END IF;
      IF p_totp_krok IS NULL
         OR ABS(CAST(p_totp_krok AS SIGNED) - CAST(FLOOR(UNIX_TIMESTAMP() / 30) AS SIGNED)) > 1
         OR (v_posledny IS NOT NULL AND p_totp_krok <= v_posledny) THEN
        INSERT INTO audit_zmien (id_pouzivatelia_konajuci, akcia, objekt, id_objektu, uspesne)
        VALUES (p_id_konajuci, 'nastavenia.zmen', 'nastavenia', v_id, 0);
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'OVERENIE_2FA';
      END IF;
      UPDATE pouzivatelia SET dvojfaktor_posledny_krok = p_totp_krok WHERE id = p_id_konajuci;
    END IF;
    UPDATE nastavenia
       SET hodnota = p_hodnota, verzia = verzia + 1, zmenene_o = NOW(), id_pouzivatelia_zmenil = p_id_konajuci
     WHERE id = v_id;
    INSERT INTO audit_zmien (id_pouzivatelia_konajuci, akcia, objekt, id_objektu, zmeny, uspesne)
    VALUES (p_id_konajuci, 'nastavenia.zmen', 'nastavenia', v_id, CONCAT(p_kod, ': ', v_stara, ' -> ', p_hodnota), 1);
  END IF;
END;

-- 7) Obnovenie predvolenej hodnoty rieši aplikácia zavolaním sp_nastavenia_zmen s hodnotou `predvolena` zo zoznamu.
-- Poznámky:
--  * Existujúce pevné čísla v procedúrach prihlasovania (limity pokusov, zamknutie, IP limit) a v PHP (dĺžka hesla,
--    nečinnosť relácie) sa na čítanie z nastavení prepíšu v samostatnom kroku, každá procedúra zvlášť so zálohou a testom.
--  * Zmena sa prejaví hneď pri ďalšom volaní (žiadna cache). Zmena dĺžky hesla neplatí spätne pre existujúce heslá.
--  * Admin nemôže zísť pod bezpečné minimum (min_hodnota v CHECK a v procedúre); zmeniť minimá môže len správca DB (nový SQL krok).
