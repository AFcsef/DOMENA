-- HRAME_STOLOVE_HRY – krok 1: tabuľka pouzivatelia
-- Aktualizované: 21. 12. 2026 (AFCSEF-PC)
-- STAV: návrh schválený Martinom, SPUSTENIE ZATIAĽ NESCHVÁLENÉ (pred spustením záloha DB).

CREATE TABLE pouzivatelia (
  id                    INT UNSIGNED NOT NULL AUTO_INCREMENT,
  prihlasovacie_meno    VARCHAR(50)  NOT NULL,
  email                 VARCHAR(190) NOT NULL,
  email_overeny_o       DATETIME     NULL DEFAULT NULL,
  heslo_hash            VARCHAR(255) NOT NULL,
  zobrazene_meno        VARCHAR(80)  NULL DEFAULT NULL,
  aktivny               TINYINT(1)   NOT NULL DEFAULT 1,
  dvojfaktor_zapnuty    TINYINT(1)   NOT NULL DEFAULT 0,
  dvojfaktor_tajomstvo  VARCHAR(255) NULL DEFAULT NULL,  -- šifrované, kľúč mimo DB
  neuspesne_prihlasenia SMALLINT UNSIGNED NOT NULL DEFAULT 0,
  zamknuty_do           DATETIME     NULL DEFAULT NULL,
  posledne_prihlasenie  DATETIME     NULL DEFAULT NULL,
  vytvorene             DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  upravene              DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_pouzivatelia_prihlasovacie_meno (prihlasovacie_meno),
  UNIQUE KEY uq_pouzivatelia_email (email)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Poznámka: pozvanky a pozvanky_historia sa navrhujú samostatne (pozri MD\HRAME_STOLOVE_HRY_plan.md), zatiaľ neschválené. Spustenie čaká na finálne potvrdenie Martina.
