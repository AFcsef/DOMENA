-- 045: stránkovanie zoznamov (Martin: "variant 1", "volitelny pocet strankovania max 200"),
-- ikonky v zozname rolí ("zapracuj odporucania") a názov modulu pri textoch ďalších modulov.
SET NAMES utf8mb4;

CREATE TABLE IF NOT EXISTS pouzivatelia_zoznamy (
  id_pouzivatelia INT UNSIGNED NOT NULL,
  na_stranu       SMALLINT UNSIGNED NOT NULL,
  zmenene_o       DATETIME NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (id_pouzivatelia),
  CONSTRAINT fk_pouzivatelia_zoznamy FOREIGN KEY (id_pouzivatelia) REFERENCES pouzivatelia (id) ON DELETE CASCADE,
  CONSTRAINT ck_pouzivatelia_zoznamy CHECK (na_stranu BETWEEN 1 AND 200)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

DROP PROCEDURE IF EXISTS sp_strankovanie_nacitaj;

CREATE PROCEDURE sp_strankovanie_nacitaj(IN p_id_konajuci INT UNSIGNED)
BEGIN
  SELECT na_stranu FROM pouzivatelia_zoznamy WHERE id_pouzivatelia = p_id_konajuci;
END;

DROP PROCEDURE IF EXISTS sp_strankovanie_uloz;

CREATE PROCEDURE sp_strankovanie_uloz(IN p_id_konajuci INT UNSIGNED, IN p_na_stranu INT)
BEGIN
  IF p_id_konajuci IS NULL OR NOT EXISTS (SELECT 1 FROM pouzivatelia WHERE id = p_id_konajuci AND aktivny = 1) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRISTUP_ZAMIETNUTY';
  END IF;
  IF p_na_stranu IS NULL OR p_na_stranu < 1 OR p_na_stranu > 200 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  INSERT INTO pouzivatelia_zoznamy (id_pouzivatelia, na_stranu)
    VALUES (p_id_konajuci, p_na_stranu)
    ON DUPLICATE KEY UPDATE na_stranu = p_na_stranu, zmenene_o = NOW();
END;

DROP PROCEDURE IF EXISTS sp_pouzivatelia_zoznam;

CREATE PROCEDURE sp_pouzivatelia_zoznam(
  IN p_id_konajuci INT UNSIGNED,
  IN p_hladaj      VARCHAR(100),
  IN p_aktivny     TINYINT,
  IN p_strana      INT UNSIGNED,
  IN p_na_stranu   SMALLINT UNSIGNED
)
BEGIN
  DECLARE v_na_stranu SMALLINT UNSIGNED DEFAULT LEAST(GREATEST(IFNULL(p_na_stranu, 20), 1), 200);
  DECLARE v_posun     INT UNSIGNED DEFAULT (LEAST(GREATEST(IFNULL(p_strana, 1), 1), 100000) - 1) * v_na_stranu;
  DECLARE v_vzor      VARCHAR(210) DEFAULT NULL;

  IF fn_ma_pravo(p_id_konajuci, 'pouzivatelia.zobrazit') = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRISTUP_ZAMIETNUTY';
  END IF;

  IF p_hladaj IS NOT NULL AND TRIM(p_hladaj) <> '' THEN
    SET v_vzor = CONCAT('%',
      REPLACE(REPLACE(REPLACE(TRIM(p_hladaj), '\\', '\\\\'), '%', '\\%'), '_', '\\_'), '%');
  END IF;

  SELECT id, prihlasovacie_meno, email, email_overeny_o, zobrazene_meno, aktivny,
         dvojfaktor_zapnuty, zamknuty_do, posledne_prihlasenie, vytvorene,
         COUNT(*) OVER () AS celkom
    FROM pouzivatelia
   WHERE (v_vzor IS NULL OR prihlasovacie_meno LIKE v_vzor OR email LIKE v_vzor OR zobrazene_meno LIKE v_vzor)
     AND (p_aktivny IS NULL OR aktivny = p_aktivny)
   ORDER BY prihlasovacie_meno
   LIMIT v_na_stranu OFFSET v_posun;
END;

DROP PROCEDURE IF EXISTS sp_pozvanky_zoznam;

CREATE PROCEDURE sp_pozvanky_zoznam(
  IN p_id_konajuci INT UNSIGNED,
  IN p_strana      INT UNSIGNED,
  IN p_na_stranu   SMALLINT UNSIGNED
)
BEGIN
  DECLARE v_na_stranu SMALLINT UNSIGNED DEFAULT LEAST(GREATEST(IFNULL(p_na_stranu, 20), 1), 200);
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

DROP PROCEDURE IF EXISTS sp_texty_zoznam;

CREATE PROCEDURE sp_texty_zoznam(
  IN p_id_konajuci INT UNSIGNED,
  IN p_komponent   VARCHAR(40),
  IN p_typ         VARCHAR(20),
  IN p_hladaj      VARCHAR(100),
  IN p_len_zmenene TINYINT,
  IN p_strana      INT UNSIGNED,
  IN p_na_stranu   SMALLINT UNSIGNED
)
BEGIN
  DECLARE v_na_stranu SMALLINT UNSIGNED DEFAULT LEAST(GREATEST(IFNULL(p_na_stranu, 20), 1), 200);
  DECLARE v_od INT UNSIGNED;
  IF p_id_konajuci IS NULL OR fn_ma_pravo(p_id_konajuci, 'texty.vidi') = 0 THEN
    CALL sp_audit_zapis(p_id_konajuci, 'texty.zoznam', 'texty', NULL, NULL, 0);
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRISTUP_ZAMIETNUTY';
  END IF;
  IF (p_komponent IS NOT NULL AND p_komponent NOT REGEXP '(?-i)^[a-z_]{1,40}$')
     OR (p_typ IS NOT NULL AND p_typ NOT IN ('text','hlaska','chyba','bublina','email','email_predmet','email_telo')) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  SET v_od = (LEAST(GREATEST(COALESCE(p_strana, 1), 1), 100000) - 1) * v_na_stranu;
  SELECT t.id, k.kod AS komponent, k.nazov AS komponent_nazov, t.kluc, t.typ, t.text, t.predvoleny_text, t.parametre,
         t.povinne_parametre, t.max_dlzka, t.popis, t.verzia, (t.text <> t.predvoleny_text) AS zmeneny, COUNT(*) OVER () AS celkom
    FROM texty t
    JOIN komponenty k ON k.id = t.id_komponenty
   WHERE (p_komponent IS NULL OR k.kod = p_komponent)
     AND (p_typ IS NULL OR t.typ = p_typ OR (p_typ = 'email' AND t.typ IN ('email_predmet','email_telo')))
     AND (p_hladaj IS NULL OR LOCATE(p_hladaj, t.kluc) > 0 OR LOCATE(p_hladaj, t.text) > 0 OR LOCATE(p_hladaj, COALESCE(t.popis, '')) > 0)
     AND (COALESCE(p_len_zmenene, 0) = 0 OR t.text <> t.predvoleny_text)
   ORDER BY t.kluc
   LIMIT v_na_stranu OFFSET v_od;
END;

DROP PROCEDURE IF EXISTS sp_texty_pocty;

CREATE PROCEDURE sp_texty_pocty(IN p_id_konajuci INT UNSIGNED)
BEGIN
  IF p_id_konajuci IS NULL OR fn_ma_pravo(p_id_konajuci, 'texty.vidi') = 0 THEN
    CALL sp_audit_zapis(p_id_konajuci, 'texty.zoznam', 'texty', NULL, NULL, 0);
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRISTUP_ZAMIETNUTY';
  END IF;
  SELECT k.kod AS komponent, k.nazov, k.systemovy, COUNT(*) AS pocet, SUM(t.typ IN ('email_predmet','email_telo')) AS emaily
    FROM texty t
    JOIN komponenty k ON k.id = t.id_komponenty
   GROUP BY k.id, k.kod, k.nazov, k.systemovy
   ORDER BY k.id;
END;

INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, max_dlzka, popis)
  SELECT texty.id_komponenty, v.kluc, v.typ, v.text, v.text, 200, v.popis
    FROM texty
    JOIN (
      SELECT 'strankovanie.zobrazene' AS kluc, 'text' AS typ, 'Zobrazené {od}–{do} z {spolu}' AS text, 'Stránkovanie: rozsah zobrazených záznamov' AS popis
      UNION ALL SELECT 'strankovanie.na_stranu', 'text', 'Na stranu', 'Stránkovanie: voľba počtu'
      UNION ALL SELECT 'strankovanie.nadpis', 'text', 'Záznamov na stranu', 'Stránkovanie: nadpis ponuky počtu'
      UNION ALL SELECT 'strankovanie.vlastny', 'text', 'Vlastný počet (1 – 200)', 'Stránkovanie: pole pre vlastný počet'
      UNION ALL SELECT 'strankovanie.pouzit', 'text', 'Použiť', 'Stránkovanie: tlačidlo'
      UNION ALL SELECT 'strankovanie.napoveda', 'text', 'Zapamätá sa pre vás pri všetkých zoznamoch.', 'Stránkovanie: vysvetlenie'
      UNION ALL SELECT 'strankovanie.chyba_rozsah', 'chyba', 'Zadajte počet od 1 do 200.', 'Stránkovanie: neplatný počet'
      UNION ALL SELECT 'role.stlpec_pouz', 'text', 'Použ.', 'Zoznam rolí: stĺpec počtu používateľov'
      UNION ALL SELECT 'role.stlpec_opravnenia', 'text', 'Oprávnenia', 'Zoznam rolí: stĺpec počtu oprávnení'
      UNION ALL SELECT 'role.stitok_aplikacia', 'text', 'Aplikácia', 'Zoznam rolí: štítok povinného overenia'
      UNION ALL SELECT 'role.stitok_neaktivna', 'text', 'Neaktívna', 'Zoznam rolí: štítok'
      UNION ALL SELECT 'role.bublina_prava', 'bublina', 'Zoznam toho, čo táto rola smie robiť.', 'Zoznam rolí: bublina ikonky štítu'
      UNION ALL SELECT 'sprava_textov.modul', 'text', 'Modul: {nazov}', 'Texty: názov modulu (keď pribudne ďalší modul)'
    ) v
   WHERE texty.kluc = 'zoznam.strankovanie';

UPDATE texty SET parametre = 'od,do,spolu', povinne_parametre = 'od,do,spolu' WHERE kluc = 'strankovanie.zobrazene';

UPDATE texty SET parametre = 'nazov', povinne_parametre = 'nazov' WHERE kluc = 'sprava_textov.modul';
