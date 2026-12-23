-- HRAME_STOLOVE_HRY – krok 031: vzhľad webu (farba zvýraznenia, upraviteľná s právom vzhlad.upravit)
-- Aktualizované: 23. 12. 2026 (AFCSEF-PC). Schválené (Martin: "Aplikuj s moznostou editovania farby").

CREATE TABLE vzhlad (
  id                      TINYINT UNSIGNED NOT NULL,
  farba                   CHAR(7)      NOT NULL DEFAULT '#4f46e5',
  verzia                  INT UNSIGNED NOT NULL DEFAULT 1,
  zmenene_o               DATETIME     NULL DEFAULT NULL,
  id_pouzivatelia_zmenil  INT UNSIGNED NULL DEFAULT NULL,
  PRIMARY KEY (id),
  CONSTRAINT ck_vzhlad_jeden CHECK (id = 1),
  CONSTRAINT ck_vzhlad_farba CHECK (farba REGEXP '^#[0-9a-f]{6}$'),
  CONSTRAINT fk_vzhlad_zmenil FOREIGN KEY (id_pouzivatelia_zmenil) REFERENCES pouzivatelia (id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

INSERT INTO vzhlad (id, farba) VALUES (1, '#4f46e5');

INSERT INTO komponenty (kod, nazov, popis, poradie, systemovy)
  SELECT 'vzhlad', 'Vzhľad', 'Farba zvýraznenia webu', poradie + 1, systemovy FROM komponenty WHERE kod = 'nastavenia';

INSERT INTO prava (id_komponenty, kod, nazov, popis, akcia, poradie)
  SELECT id, 'vzhlad.upravit', 'Meniť vzhľad', 'Zmena farby zvýraznenia celého webu', 'upravi', 30 FROM komponenty WHERE kod = 'vzhlad';

INSERT INTO role_prava (id_role, id_prava)
  SELECT r.id, p.id FROM role r JOIN prava p ON p.kod = 'vzhlad.upravit' WHERE r.kod = 'admin';

-- Farba je verejná (treba ju aj na prihlasovacej stránke), preto bez kontroly práva; iné údaje sa nevracajú.
CREATE PROCEDURE sp_vzhlad_nacitaj ()
BEGIN
  SELECT farba, verzia FROM vzhlad WHERE id = 1;
END;

CREATE PROCEDURE sp_vzhlad_zmen (
  IN p_id_konajuci INT UNSIGNED,
  IN p_farba       VARCHAR(20),
  IN p_verzia      INT UNSIGNED
)
BEGIN
  DECLARE v_stara CHAR(7);
  DECLARE v_verzia INT UNSIGNED;

  IF p_id_konajuci IS NULL OR fn_ma_pravo(p_id_konajuci, 'vzhlad.upravit') = 0 THEN
    CALL sp_audit_zapis(p_id_konajuci, 'vzhlad.zmen', 'vzhlad', 1, NULL, 0);
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRISTUP_ZAMIETNUTY';
  END IF;
  IF p_farba IS NULL OR p_verzia IS NULL OR p_farba NOT REGEXP '^#[0-9a-f]{6}$' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;

  SELECT farba, verzia INTO v_stara, v_verzia FROM vzhlad WHERE id = 1 FOR UPDATE;
  IF v_verzia <> p_verzia THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'KONFLIKT_ZMENY';
  END IF;
  IF p_farba <> v_stara THEN
    UPDATE vzhlad SET farba = p_farba, verzia = verzia + 1, zmenene_o = NOW(), id_pouzivatelia_zmenil = p_id_konajuci WHERE id = 1;
    CALL sp_audit_zapis(p_id_konajuci, 'vzhlad.zmen', 'vzhlad', 1, CONCAT(v_stara, ' -> ', p_farba), 1);
  END IF;
END;

INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, max_dlzka, popis)
  SELECT k.id, v.kluc, v.typ, v.text, v.text, v.max_dlzka, v.popis
    FROM komponenty k
    JOIN (
      SELECT 'jadro' AS modul, 'jadro.menu.vzhlad' AS kluc, 'text' AS typ, 'Vzhľad' AS text, 40 AS max_dlzka, 'Položka ponuky a nadpis' AS popis
      UNION ALL SELECT 'vzhlad', 'vzhlad.pole_farba', 'text', 'Farba zvýraznenia', 60, 'Popis poľa s farbou'
      UNION ALL SELECT 'vzhlad', 'vzhlad.popis', 'text', 'Farba tlačidiel, odkazov a zvýraznení na celom webe.', 200, 'Vysvetlenie pod nadpisom'
      UNION ALL SELECT 'vzhlad', 'vzhlad.povodna', 'text', 'Vrátiť pôvodnú farbu', 40, 'Tlačidlo'
      UNION ALL SELECT 'vzhlad', 'vzhlad.chyba_svetla', 'chyba', 'Farba je príliš svetlá, biely text na tlačidlách by sa nedal čítať. Vyberte tmavšiu.', 200, 'Nízky kontrast'
      UNION ALL SELECT 'vzhlad', 'vzhlad.chyba_neplatna', 'chyba', 'Vyberte farbu z ponuky.', 120, 'Zlý tvar farby'
    ) v ON v.modul = k.kod;
