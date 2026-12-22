-- HRAME_STOLOVE_HRY – krok 2: pozvanky a pozvanky_historia
-- Aktualizované: 21. 12. 2026 (AFCSEF-PC)
-- STAV: Martin povolil vytvorenie; čaká na nástroj na pripojenie k DB (prenosné PHP) a zálohu.
-- Spúšťať až po tabuľke pouzivatelia (001).

CREATE TABLE pozvanky (
  id                     INT UNSIGNED NOT NULL AUTO_INCREMENT,
  email                  VARCHAR(190) NOT NULL,
  meno_pozvaneho         VARCHAR(80)  NULL DEFAULT NULL,
  id_pouzivatelia_pozval INT UNSIGNED NOT NULL,
  id_pouzivatelia_pozvany INT UNSIGNED NULL DEFAULT NULL,
  token_hash             CHAR(64)     NOT NULL,
  platne_do              DATETIME     NOT NULL,
  stav                   VARCHAR(20)  NOT NULL DEFAULT 'odoslana',
  vytvorene              DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_pozvanky_token_hash (token_hash),
  KEY ix_pozvanky_email (email),
  CONSTRAINT fk_pozvanky_pozval  FOREIGN KEY (id_pouzivatelia_pozval)  REFERENCES pouzivatelia (id),
  CONSTRAINT fk_pozvanky_pozvany FOREIGN KEY (id_pouzivatelia_pozvany) REFERENCES pouzivatelia (id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE pozvanky_historia (
  id              INT UNSIGNED NOT NULL AUTO_INCREMENT,
  id_pozvanky     INT UNSIGNED NOT NULL,
  udalost         VARCHAR(20)  NOT NULL,
  id_pouzivatelia INT UNSIGNED NULL DEFAULT NULL,
  poznamka        VARCHAR(255) NULL DEFAULT NULL,
  cas             DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY ix_pozvanky_historia_pozvanka (id_pozvanky),
  CONSTRAINT fk_ph_pozvanka    FOREIGN KEY (id_pozvanky)     REFERENCES pozvanky (id),
  CONSTRAINT fk_ph_pouzivatel  FOREIGN KEY (id_pouzivatelia) REFERENCES pouzivatelia (id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
