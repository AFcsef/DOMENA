-- 098: právo na zapnutie modulu platí aj vtedy, keď je modul vypnutý (inak by sa už nedal zapnúť)
SET NAMES utf8mb4;
CREATE OR REPLACE FUNCTION fn_ma_pravo(p_id INT UNSIGNED, p_kod VARCHAR(80)) RETURNS tinyint(4)
    READS SQL DATA
BEGIN
  DECLARE v_sim INT UNSIGNED;
  SET v_sim = fn_simulacia(p_id);
  IF v_sim IS NOT NULL THEN
    -- pri simulácii platia presne práva simulovanej roly (neaktívna rola nedáva nič)
    RETURN EXISTS (
      SELECT 1
        FROM prava p
        JOIN komponenty k ON k.id = p.id_komponenty AND (k.aktivny = 1 OR p.kod = CONCAT(k.kod, '.aktivovat'))
        JOIN role_prava rp ON rp.id_prava = p.id AND rp.id_role = v_sim
        JOIN role r ON r.id = rp.id_role AND r.aktivna = 1
       WHERE p.kod = p_kod AND p.aktivne = 1
    );
  END IF;
  RETURN EXISTS (
    SELECT 1
      FROM prava p
      JOIN komponenty k ON k.id = p.id_komponenty AND (k.aktivny = 1 OR p.kod = CONCAT(k.kod, '.aktivovat'))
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
