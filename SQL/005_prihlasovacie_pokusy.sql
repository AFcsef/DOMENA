-- HRAME_STOLOVE_HRY – krok 5: tabuľka prihlasovacie_pokusy
-- Aktualizované: 21. 12. 2026 (AFCSEF-PC) – NÁVRH, NESCHVÁLENÉ, NESPUSTENÉ

CREATE TABLE prihlasovacie_pokusy (
  id        BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  ip_hash   CHAR(64)    NOT NULL,
  meno_hash CHAR(64)    NULL DEFAULT NULL,
  uspesny   TINYINT(1)  NOT NULL,
  cas       DATETIME    NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY ix_pokusy_ip_cas (ip_hash, cas),
  KEY ix_pokusy_cas (cas)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
