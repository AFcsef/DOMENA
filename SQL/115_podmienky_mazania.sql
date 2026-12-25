-- 115: podmienky pri mazaní: hra s rozšíreniami a komponent s podradenými
SET NAMES utf8mb4;

CREATE OR REPLACE PROCEDURE sp_stolove_hry_zmaz(IN p_id_konajuci INT UNSIGNED, IN p_id_hry INT UNSIGNED, IN p_totp_krok BIGINT UNSIGNED)
BEGIN
  IF @@in_transaction = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  IF p_id_konajuci IS NULL OR fn_ma_pravo(p_id_konajuci, 'stolove_hry.zmazat') = 0 THEN
    CALL sp_stolove_hry_zakaz(p_id_konajuci, 'stolove_hry.zmaz', p_id_hry);
  END IF;
  IF NOT EXISTS (SELECT 1 FROM stolove_hry WHERE id = p_id_hry) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'HRA_NEEXISTUJE';
  END IF;
  -- základná hra sa nezmaže, kým má pripojené rozšírenia alebo doplnky
  IF EXISTS (SELECT 1 FROM stolove_hry_vazby WHERE id_stolove_hry = p_id_hry) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'ZMAZ_ROZSIRENIA';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pouzivatelia WHERE id = p_id_konajuci AND dvojfaktor_zapnuty = 1) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'DVOJFAKTOR_POTREBNY';
  END IF;
  CALL sp_totp_krok_over(p_id_konajuci, p_totp_krok, 'stolove_hry.zmaz', 'stolove_hry', p_id_hry);
  DELETE FROM stolove_hry WHERE id = p_id_hry;
  CALL sp_audit_zapis(p_id_konajuci, 'stolove_hry.zmaz', 'stolove_hry', p_id_hry, NULL, 1);
END;

CREATE OR REPLACE PROCEDURE sp_stolove_hry_cast_zmaz(IN p_id_konajuci INT UNSIGNED, IN p_id_hry INT UNSIGNED, IN p_cast VARCHAR(12), IN p_id INT UNSIGNED, IN p_aj_podriadene TINYINT)
BEGIN
  DECLARE v_roz INT UNSIGNED DEFAULT NULL;
  CALL sp_stolove_hry_over_upravu(p_id_konajuci, p_id_hry, 'stolove_hry.cast_zmaz');
  IF p_cast = 'komponenty' THEN
    -- komponent s podradenými sa zmaže len spolu s nimi, a to treba potvrdiť voľbou
    IF IFNULL(p_aj_podriadene, 0) = 0 AND EXISTS (SELECT 1 FROM stolove_hry_komponenty WHERE id_stolove_hry_komponenty = p_id AND id_stolove_hry = p_id_hry) THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'MA_PODRADENE';
    END IF;
    DELETE FROM stolove_hry_komponenty WHERE id = p_id AND id_stolove_hry = p_id_hry;
  ELSEIF p_cast = 'sekcie' THEN
    DELETE FROM stolove_hry_sekcie WHERE id = p_id AND id_stolove_hry = p_id_hry;
  ELSEIF p_cast = 'polozky' THEN
    DELETE FROM stolove_hry_sekcie_polozky WHERE id = p_id AND id_stolove_hry_sekcie IN (SELECT id FROM stolove_hry_sekcie WHERE id_stolove_hry = p_id_hry);
  ELSEIF p_cast = 'prilohy' THEN
    DELETE FROM stolove_hry_prilohy WHERE id = p_id AND id_stolove_hry = p_id_hry;
  ELSEIF p_cast = 'vazby' THEN
    SET v_roz = (SELECT id_stolove_hry_rozsirenie FROM stolove_hry_vazby WHERE id = p_id AND (id_stolove_hry = p_id_hry OR id_stolove_hry_rozsirenie = p_id_hry));
    DELETE FROM stolove_hry_vazby WHERE id = p_id AND (id_stolove_hry = p_id_hry OR id_stolove_hry_rozsirenie = p_id_hry);
    CALL sp_stolove_hry_over_zaklad(v_roz);
  ELSE
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NEPLATNA_HODNOTA';
  END IF;
  CALL sp_stolove_hry_zaznam(p_id_konajuci, 'stolove_hry.cast_zmaz', p_id_hry, p_cast);
END;

INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, max_dlzka, popis)
  SELECT k.id, v.kluc, 'text', v.text, v.text, 200, 'Stolové hry: mazanie'
    FROM komponenty k
    JOIN (
          SELECT 'stolove_hry.chyba_ma_podradene' AS kluc, 'Komponent má podradené. Zapnite voľbu, že sa zmažú s ním, alebo ich najprv odstráňte.' AS text
UNION ALL SELECT 'stolove_hry.naozaj_komponent', 'Naozaj zmazať komponent?'
UNION ALL SELECT 'stolove_hry.chyba_zmaz_rozsirenia', 'Hru s pripojenými rozšíreniami alebo doplnkami nemožno zmazať. Najprv ich zmažte alebo odpojte.'
UNION ALL SELECT 'stolove_hry.naozaj_obrazok', 'Naozaj zmazať obrázok?'
    ) v
   WHERE k.kod = 'stolove_hry' AND NOT EXISTS (SELECT 1 FROM texty t WHERE t.kluc = v.kluc);
