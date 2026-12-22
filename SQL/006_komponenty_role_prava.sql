-- HRAME_STOLOVE_HRY – krok 6: komponenty, role, prava
-- Aktualizované: 21. 12. 2026 (AFCSEF-PC) – NÁVRH, NESCHVÁLENÉ, NESPUSTENÉ

CREATE TABLE komponenty (
  id      INT UNSIGNED NOT NULL AUTO_INCREMENT,
  kod     VARCHAR(40)  NOT NULL,
  nazov   VARCHAR(80)  NOT NULL,
  popis   VARCHAR(255) NULL DEFAULT NULL,
  aktivny TINYINT(1)   NOT NULL DEFAULT 1,
  PRIMARY KEY (id),
  UNIQUE KEY uq_komponenty_kod (kod)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE role (
  id        INT UNSIGNED NOT NULL AUTO_INCREMENT,
  kod       VARCHAR(40)  NOT NULL,
  nazov     VARCHAR(80)  NOT NULL,
  popis     VARCHAR(255) NULL DEFAULT NULL,
  systemova TINYINT(1)   NOT NULL DEFAULT 0,
  aktivna   TINYINT(1)   NOT NULL DEFAULT 1,
  PRIMARY KEY (id),
  UNIQUE KEY uq_role_kod (kod)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE prava (
  id             INT UNSIGNED NOT NULL AUTO_INCREMENT,
  id_komponenty  INT UNSIGNED NOT NULL,
  kod            VARCHAR(80)  NOT NULL,
  nazov          VARCHAR(80)  NOT NULL,
  popis          VARCHAR(255) NULL DEFAULT NULL,
  PRIMARY KEY (id),
  UNIQUE KEY uq_prava_kod (kod),
  CONSTRAINT fk_prava_komponenty FOREIGN KEY (id_komponenty) REFERENCES komponenty (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- NÁVRH 2 (neschválené): prepojenia a výnimky
CREATE TABLE role_prava (
  id       INT UNSIGNED NOT NULL AUTO_INCREMENT,
  id_role  INT UNSIGNED NOT NULL,
  id_prava INT UNSIGNED NOT NULL,
  PRIMARY KEY (id),
  UNIQUE KEY uq_role_prava (id_role, id_prava),
  CONSTRAINT fk_rp_role  FOREIGN KEY (id_role)  REFERENCES role (id)  ON DELETE CASCADE,
  CONSTRAINT fk_rp_prava FOREIGN KEY (id_prava) REFERENCES prava (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE pouzivatelia_role (
  id              INT UNSIGNED NOT NULL AUTO_INCREMENT,
  id_pouzivatelia INT UNSIGNED NOT NULL,
  id_role         INT UNSIGNED NOT NULL,
  platne_od       DATETIME NULL DEFAULT NULL,
  platne_do       DATETIME NULL DEFAULT NULL,
  PRIMARY KEY (id),
  UNIQUE KEY uq_pouzivatelia_role (id_pouzivatelia, id_role),
  CONSTRAINT fk_pr_pouzivatelia FOREIGN KEY (id_pouzivatelia) REFERENCES pouzivatelia (id) ON DELETE CASCADE,
  CONSTRAINT fk_pr_role         FOREIGN KEY (id_role)         REFERENCES role (id)         ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE pouzivatelia_prava (
  id              INT UNSIGNED NOT NULL AUTO_INCREMENT,
  id_pouzivatelia INT UNSIGNED NOT NULL,
  id_prava        INT UNSIGNED NOT NULL,
  povolene        TINYINT(1) NOT NULL,
  platne_od       DATETIME NULL DEFAULT NULL,
  platne_do       DATETIME NULL DEFAULT NULL,
  PRIMARY KEY (id),
  UNIQUE KEY uq_pouzivatelia_prava (id_pouzivatelia, id_prava),
  CONSTRAINT fk_pp_pouzivatelia FOREIGN KEY (id_pouzivatelia) REFERENCES pouzivatelia (id) ON DELETE CASCADE,
  CONSTRAINT fk_pp_prava        FOREIGN KEY (id_prava)        REFERENCES prava (id)        ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE PROCEDURE sp_pouzivatelia_efektivne_prava (IN p_id INT UNSIGNED)
BEGIN
  SELECT p.kod
    FROM prava p
    JOIN komponenty k ON k.id = p.id_komponenty AND k.aktivny = 1
   WHERE EXISTS (SELECT 1 FROM pouzivatelia u WHERE u.id = p_id AND u.aktivny = 1)
     AND (
       p.id IN (
         SELECT rp.id_prava
           FROM pouzivatelia_role ur
           JOIN role r         ON r.id = ur.id_role AND r.aktivna = 1
           JOIN role_prava rp  ON rp.id_role = r.id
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
   ORDER BY p.kod;
END;
