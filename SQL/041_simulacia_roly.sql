-- 041: simulácia roly pre správcu
-- 23. 12. 2026. Schválené (Martin: "vytvor simulovane role", "simulacia sa bude spravat ako by bola naozajstna", "yapracuj").
-- Stav simulácie drží relácia webu a každé spojenie ho ohlási databáze v premenných @hsh_sim_kto a @hsh_sim_rola.
-- Premenné vedia práva iba ubrať: platia len pre toho istého skutočného správcu, inak sa ignorujú.
SET NAMES utf8mb4;

DROP FUNCTION IF EXISTS fn_simulacia;

CREATE FUNCTION fn_simulacia (p_id INT UNSIGNED) RETURNS INT UNSIGNED
  READS SQL DATA
BEGIN
  -- id simulovanej roly, alebo NULL (bez simulácie; simulácia roly správcu nič nemení)
  IF p_id IS NULL OR @hsh_sim_rola IS NULL OR @hsh_sim_kto IS NULL OR p_id <> @hsh_sim_kto THEN
    RETURN NULL;
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pouzivatelia u
                   JOIN pouzivatelia_role ur ON ur.id_pouzivatelia = u.id
                   JOIN role r ON r.id = ur.id_role AND r.kod = 'admin' AND r.aktivna = 1
                  WHERE u.id = p_id AND u.aktivny = 1 AND u.dvojfaktor_zapnuty = 1
                    AND (ur.platne_od IS NULL OR ur.platne_od <= NOW())
                    AND (ur.platne_do IS NULL OR ur.platne_do >  NOW())) THEN
    RETURN NULL;
  END IF;
  IF EXISTS (SELECT 1 FROM role WHERE id = @hsh_sim_rola AND kod = 'admin') THEN
    RETURN NULL;
  END IF;
  RETURN @hsh_sim_rola;
END;

DROP FUNCTION IF EXISTS fn_je_admin;

CREATE FUNCTION fn_je_admin (p_id INT UNSIGNED) RETURNS TINYINT
  READS SQL DATA
BEGIN
  IF fn_simulacia(p_id) IS NOT NULL THEN
    RETURN 0;
  END IF;
  RETURN EXISTS (
    SELECT 1
      FROM pouzivatelia u
      JOIN pouzivatelia_role ur ON ur.id_pouzivatelia = u.id
      JOIN role r ON r.id = ur.id_role AND r.kod = 'admin' AND r.aktivna = 1
     WHERE u.id = p_id AND u.aktivny = 1
       AND (ur.platne_od IS NULL OR ur.platne_od <= NOW())
       AND (ur.platne_do IS NULL OR ur.platne_do >  NOW())
  );
END;

DROP FUNCTION IF EXISTS fn_ma_pravo;

CREATE FUNCTION fn_ma_pravo(p_id INT UNSIGNED, p_kod VARCHAR(80)) RETURNS tinyint(4)
  READS SQL DATA
BEGIN
  DECLARE v_sim INT UNSIGNED;
  SET v_sim = fn_simulacia(p_id);
  IF v_sim IS NOT NULL THEN
    -- pri simulácii platia presne práva simulovanej roly (neaktívna rola nedáva nič)
    RETURN EXISTS (
      SELECT 1
        FROM prava p
        JOIN komponenty k ON k.id = p.id_komponenty AND k.aktivny = 1
        JOIN role_prava rp ON rp.id_prava = p.id AND rp.id_role = v_sim
        JOIN role r ON r.id = rp.id_role AND r.aktivna = 1
       WHERE p.kod = p_kod AND p.aktivne = 1
    );
  END IF;
  RETURN EXISTS (
    SELECT 1
      FROM prava p
      JOIN komponenty k ON k.id = p.id_komponenty AND k.aktivny = 1
     WHERE p.kod = p_kod AND p.aktivne = 1
       AND EXISTS (SELECT 1 FROM pouzivatelia u WHERE u.id = p_id AND u.aktivny = 1)
       AND (
         (fn_je_admin(p_id) = 1 AND EXISTS (SELECT 1 FROM pouzivatelia u WHERE u.id = p_id AND u.dvojfaktor_zapnuty = 1))
         OR (
           (
             p.id IN (
               SELECT rp.id_prava
                 FROM pouzivatelia_role ur
                 JOIN pouzivatelia u ON u.id = ur.id_pouzivatelia
                 JOIN role r        ON r.id = ur.id_role AND r.aktivna = 1
                                   AND (r.overenie <> 'aplikacia' OR u.dvojfaktor_zapnuty = 1)
                 JOIN role_prava rp ON rp.id_role = r.id
                WHERE ur.id_pouzivatelia = p_id
                  AND (ur.platne_od IS NULL OR ur.platne_od <= NOW())
                  AND (ur.platne_do IS NULL OR ur.platne_do >  NOW())
             )
             OR p.id IN (
               SELECT up.id_prava FROM pouzivatelia_prava up
                WHERE up.id_pouzivatelia = p_id AND up.povolene = 1
                  AND (up.platne_od IS NULL OR up.platne_od <= NOW())
                  AND (up.platne_do IS NULL OR up.platne_do >  NOW())
             )
           )
           AND p.id NOT IN (
             SELECT up.id_prava FROM pouzivatelia_prava up
              WHERE up.id_pouzivatelia = p_id AND up.povolene = 0
                AND (up.platne_od IS NULL OR up.platne_od <= NOW())
                AND (up.platne_do IS NULL OR up.platne_do >  NOW())
           )
         )
       )
  );
END;

DROP PROCEDURE IF EXISTS sp_audit_zapis;

CREATE PROCEDURE sp_audit_zapis (
  IN p_konajuci   INT UNSIGNED,
  IN p_akcia      VARCHAR(60),
  IN p_objekt     VARCHAR(40),
  IN p_id_objektu BIGINT UNSIGNED,
  IN p_zmeny      VARCHAR(500),
  IN p_uspesne    TINYINT
)
BEGIN
  DECLARE v_zmeny VARCHAR(500);
  SET v_zmeny = p_zmeny;
  -- činnosť počas simulácie sa v audite označí
  IF @hsh_sim_rola IS NOT NULL AND p_konajuci = @hsh_sim_kto THEN
    SET v_zmeny = LEFT(CONCAT('[simulacia roly ', @hsh_sim_rola, '] ', COALESCE(p_zmeny, '')), 500);
  END IF;
  INSERT INTO audit_zmien (id_pouzivatelia_konajuci, akcia, objekt, id_objektu, zmeny, uspesne)
  VALUES (p_konajuci, p_akcia, p_objekt, p_id_objektu, v_zmeny, p_uspesne);
END;

DROP PROCEDURE IF EXISTS sp_simulacia_zacni;

CREATE PROCEDURE sp_simulacia_zacni (
  IN p_id      INT UNSIGNED,
  IN p_id_role INT UNSIGNED
)
BEGIN
  DECLARE v_kod VARCHAR(40);
  -- prepnutie z inej simulácie: ďalej sa posudzujú skutočné práva
  SET @hsh_sim_rola = NULL;
  SET @hsh_sim_kto = NULL;
  IF p_id IS NULL OR fn_je_spravca(p_id) = 0 THEN
    CALL sp_audit_zapis(p_id, 'simulacia.zacni', 'role', p_id_role, NULL, 0);
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PRISTUP_ZAMIETNUTY';
  END IF;
  SELECT kod INTO v_kod FROM role WHERE id = p_id_role;
  IF v_kod IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'ROLA_NEEXISTUJE';
  END IF;
  CALL sp_audit_zapis(p_id, 'simulacia.zacni', 'role', p_id_role, v_kod, 1);
  SELECT r.id, r.kod, r.nazov,
         (r.kod = 'admin' OR (r.aktivna = 1 AND EXISTS (SELECT 1 FROM role_prava rp JOIN prava p ON p.id = rp.id_prava
                                                         WHERE rp.id_role = r.id AND p.kod = 'pouzivatelia.zobrazit'))) AS vidi_roly
    FROM role r WHERE r.id = p_id_role;
END;

DROP PROCEDURE IF EXISTS sp_simulacia_ukonci;

CREATE PROCEDURE sp_simulacia_ukonci (
  IN p_id      INT UNSIGNED,
  IN p_id_role INT UNSIGNED
)
BEGIN
  -- ukončiť sa dá vždy, nevyžaduje žiadne právo (iba vracia skutočné práva)
  SET @hsh_sim_rola = NULL;
  SET @hsh_sim_kto = NULL;
  CALL sp_audit_zapis(p_id, 'simulacia.ukonci', 'role', p_id_role, NULL, 1);
END;

DROP PROCEDURE IF EXISTS sp_simulacia_smie;

CREATE PROCEDURE sp_simulacia_smie (IN p_id INT UNSIGNED)
BEGIN
  DECLARE v_rola INT UNSIGNED DEFAULT @hsh_sim_rola;
  DECLARE v_smie TINYINT;
  SET @hsh_sim_rola = NULL;
  SET v_smie = fn_je_spravca(p_id);
  SET @hsh_sim_rola = v_rola;
  SELECT v_smie AS smie;
END;

INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, parametre, povinne_parametre, max_dlzka, popis)
  SELECT k.id, v.kluc, v.typ, v.text, v.text, v.parametre, v.parametre, 150, v.popis
    FROM komponenty k
    JOIN (
      SELECT 'pouzivatelia' AS komponent, 'simulacia.stitok' AS kluc, 'text' AS typ, 'Simulácia: {rola}' AS text, 'rola' AS parametre, 'Štítok v hornej lište počas simulácie' AS popis
      UNION ALL SELECT 'pouzivatelia', 'simulacia.simulovat', 'text', 'Simulovať rolu', NULL, 'Ikonka masky v zozname rolí'
      UNION ALL SELECT 'pouzivatelia', 'simulacia.bublina_simulovat', 'bublina', 'Uvidíte web ako táto rola.', NULL, 'Bublina: Simulovať rolu'
      UNION ALL SELECT 'pouzivatelia', 'simulacia.ukoncit', 'text', 'Ukončiť simuláciu', NULL, 'Štítok simulácie: popis tlačidla'
      UNION ALL SELECT 'pouzivatelia', 'simulacia.bublina_ukoncit', 'bublina', 'Vrátite sa k svojim plným právam.', NULL, 'Bublina: Ukončiť simuláciu'
      UNION ALL SELECT 'pouzivatelia', 'simulacia.zapnuta', 'hlaska', 'Simulácia je zapnutá. Ukončíte ju kliknutím na štítok v hornej lište.', NULL, 'Hláška po zapnutí simulácie'
      UNION ALL SELECT 'pouzivatelia', 'simulacia.ukoncena', 'hlaska', 'Simulácia je ukončená.', NULL, 'Hláška po ukončení simulácie'
    ) v ON v.komponent = k.kod;
