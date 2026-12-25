-- 112: skupiny ľudí pre filter zbierky; vidí ich len vlastník
SET NAMES utf8mb4;

CREATE TABLE IF NOT EXISTS stolove_hry_skupiny (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
  id_pouzivatelia INT UNSIGNED NOT NULL,
  nazov VARCHAR(40) NOT NULL,
  poradie INT UNSIGNED NOT NULL DEFAULT 0,
  vytvorene DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  upravene DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  UNIQUE KEY uq_stolove_hry_skupiny (id_pouzivatelia, nazov),
  CONSTRAINT fk_stolove_hry_skupiny_pouz FOREIGN KEY (id_pouzivatelia) REFERENCES pouzivatelia (id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS stolove_hry_skupiny_clenovia (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
  id_stolove_hry_skupiny INT UNSIGNED NOT NULL,
  id_pouzivatelia INT UNSIGNED NOT NULL,
  vytvorene DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  upravene DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  UNIQUE KEY uq_stolove_hry_skupiny_clenovia (id_stolove_hry_skupiny, id_pouzivatelia),
  CONSTRAINT fk_stolove_hry_skupiny_clenovia_skupina FOREIGN KEY (id_stolove_hry_skupiny) REFERENCES stolove_hry_skupiny (id) ON DELETE CASCADE,
  CONSTRAINT fk_stolove_hry_skupiny_clenovia_pouz FOREIGN KEY (id_pouzivatelia) REFERENCES pouzivatelia (id) ON DELETE CASCADE
);

CREATE OR REPLACE PROCEDURE sp_stolove_hry_skupiny(IN p_id_konajuci INT UNSIGNED)
BEGIN
  SELECT s.id, s.nazov, u.id AS id_pouzivatelia, IFNULL(NULLIF(u.zobrazene_meno, ''), u.prihlasovacie_meno) AS meno
    FROM stolove_hry_skupiny s
    LEFT JOIN stolove_hry_skupiny_clenovia c ON c.id_stolove_hry_skupiny = s.id
    LEFT JOIN pouzivatelia u ON u.id = c.id_pouzivatelia AND u.aktivny = 1
         AND (u.id = p_id_konajuci OR fn_stolove_hry_zbierka_verejna(u.id) = 1)
   WHERE s.id_pouzivatelia = p_id_konajuci AND fn_ma_pravo(p_id_konajuci, 'stolove_hry.filter_vlastnikov') = 1
   ORDER BY s.poradie, s.id, meno;
END;

CREATE OR REPLACE PROCEDURE sp_stolove_hry_skupina_uloz(IN p_id_konajuci INT UNSIGNED, IN p_id_skupiny INT UNSIGNED, IN p_nazov VARCHAR(100), IN p_clenovia VARCHAR(4000))
BEGIN
  DECLARE v_id INT UNSIGNED;
  DECLARE v_nazov VARCHAR(100) DEFAULT TRIM(IFNULL(p_nazov, ''));
  IF p_id_konajuci IS NULL OR fn_ma_pravo(p_id_konajuci, 'stolove_hry.filter_vlastnikov') = 0 THEN
    CALL sp_stolove_hry_zakaz(p_id_konajuci, 'stolove_hry.skupina', NULL);
  END IF;
  IF v_nazov = '' OR CHAR_LENGTH(v_nazov) > 40 OR IFNULL(JSON_VALID(p_clenovia), 0) = 0 OR JSON_LENGTH(p_clenovia) > 200 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  IF EXISTS (SELECT 1 FROM stolove_hry_skupiny WHERE id_pouzivatelia = p_id_konajuci AND nazov = v_nazov AND id <> IFNULL(p_id_skupiny, 0)) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NAZOV_OBSADENY';
  END IF;
  IF p_id_skupiny IS NULL THEN
    IF (SELECT COUNT(*) FROM stolove_hry_skupiny WHERE id_pouzivatelia = p_id_konajuci) >= 30 THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRILIS_VELA';
    END IF;
    INSERT INTO stolove_hry_skupiny (id_pouzivatelia, nazov, poradie)
      SELECT p_id_konajuci, v_nazov, IFNULL(MAX(poradie), 0) + 10 FROM stolove_hry_skupiny WHERE id_pouzivatelia = p_id_konajuci;
    SET v_id = LAST_INSERT_ID();
  ELSE
    SET v_id = (SELECT id FROM stolove_hry_skupiny WHERE id = p_id_skupiny AND id_pouzivatelia = p_id_konajuci);
    IF v_id IS NULL THEN
      CALL sp_stolove_hry_zakaz(p_id_konajuci, 'stolove_hry.skupina', NULL);
    END IF;
    UPDATE stolove_hry_skupiny SET nazov = v_nazov WHERE id = v_id;
    DELETE FROM stolove_hry_skupiny_clenovia WHERE id_stolove_hry_skupiny = v_id;
  END IF;
  INSERT IGNORE INTO stolove_hry_skupiny_clenovia (id_stolove_hry_skupiny, id_pouzivatelia)
    SELECT v_id, u.id FROM JSON_TABLE(p_clenovia, '$[*]' COLUMNS (v INT PATH '$')) t
      JOIN pouzivatelia u ON u.id = t.v AND u.aktivny = 1
     WHERE u.id = p_id_konajuci OR fn_stolove_hry_zbierka_verejna(u.id) = 1;
END;

CREATE OR REPLACE PROCEDURE sp_stolove_hry_skupina_zmaz(IN p_id_konajuci INT UNSIGNED, IN p_id_skupiny INT UNSIGNED)
BEGIN
  DELETE FROM stolove_hry_skupiny WHERE id = p_id_skupiny AND id_pouzivatelia = p_id_konajuci;
END;

CREATE OR REPLACE PROCEDURE sp_stolove_hry_skupiny_poradie(IN p_id_konajuci INT UNSIGNED, IN p_ids VARCHAR(1000))
BEGIN
  IF IFNULL(JSON_VALID(p_ids), 0) = 1 THEN
    UPDATE stolove_hry_skupiny s
      JOIN JSON_TABLE(p_ids, '$[*]' COLUMNS (poz FOR ORDINALITY, v INT PATH '$')) t ON t.v = s.id
       SET s.poradie = t.poz * 10
     WHERE s.id_pouzivatelia = p_id_konajuci;
  END IF;
END;

INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, parametre, max_dlzka, popis)
  SELECT k.id, v.kluc, 'text', v.text, v.text, v.parametre, 200, 'Stolové hry: moji ľudia a skupiny'
    FROM komponenty k
    JOIN (
          SELECT 'stolove_hry.ludia_nadpis' AS kluc, 'Moji ľudia a skupiny' AS text, NULL AS parametre
UNION ALL SELECT 'stolove_hry.ludia_popis', 'Skupiny vidíte len vy. Použijete ich vo filtri zbierky.', NULL
UNION ALL SELECT 'stolove_hry.ostatni', 'Ostatní používatelia', NULL
UNION ALL SELECT 'stolove_hry.spravovat_skupiny', 'Spravovať skupiny', NULL
UNION ALL SELECT 'stolove_hry.skupina_nova', 'Nová skupina', NULL
UNION ALL SELECT 'stolove_hry.skupina_nazov', 'Názov skupiny', NULL
UNION ALL SELECT 'stolove_hry.skupina_clenovia', 'Členovia', NULL
UNION ALL SELECT 'stolove_hry.skupina_pridat_clena', 'Pridať člena', NULL
UNION ALL SELECT 'stolove_hry.skupina_ulozit_vyber', 'Uložiť výber ako skupinu', NULL
UNION ALL SELECT 'stolove_hry.skupina_zmazat_naozaj', 'Naozaj zmazať skupinu?', NULL
UNION ALL SELECT 'stolove_hry.oblubeni_vzdy', 'vždy prvá, nedá sa zmazať; pridávajte hviezdičkou vo filtri', NULL
UNION ALL SELECT 'stolove_hry.pocet_clovek', '{n} človek', 'n'
UNION ALL SELECT 'stolove_hry.pocet_ludia', '{n} ľudia', 'n'
UNION ALL SELECT 'stolove_hry.pocet_ludi', '{n} ľudí', 'n'
    ) v
   WHERE k.kod = 'stolove_hry' AND NOT EXISTS (SELECT 1 FROM texty t WHERE t.kluc = v.kluc);
