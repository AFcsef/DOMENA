-- HRAME_STOLOVE_HRY – krok 027 (NÁVRH, NESPÚŠŤAŤ bez schválenia): jadro pripravené na odoberateľné moduly
-- Aktualizované: 23. 12. 2026 (AFCSEF-PC)
--
-- 1. komponenty.verzia: verzia nainštalovaného modulu (pre budúce aktualizácie)
-- 2. komponenty: modul jadra (systemovy = 1) sa nedá vypnúť
-- 3. nastavenia.id_komponenty: aj nastavenie patrí modulu, aby sa dalo s ním odobrať
-- 4. role.id_komponenty: rola, ktorú priniesol modul (NULL = vlastná rola alebo rola jadra)
-- Texty sa nemenia: id modulu (texty.id_komponenty s cudzím kľúčom) už majú.

ALTER TABLE komponenty
  ADD COLUMN verzia VARCHAR(20) NOT NULL DEFAULT '1.0' AFTER popis,
  ADD CONSTRAINT ck_komponenty_jadro CHECK (systemovy = 0 OR aktivny = 1);

ALTER TABLE nastavenia
  ADD COLUMN id_komponenty INT UNSIGNED NULL DEFAULT NULL AFTER id;

UPDATE nastavenia SET id_komponenty = (SELECT id FROM komponenty WHERE kod = 'nastavenia');

ALTER TABLE nastavenia
  MODIFY COLUMN id_komponenty INT UNSIGNED NOT NULL,
  ADD CONSTRAINT fk_nastavenia_komponent FOREIGN KEY (id_komponenty) REFERENCES komponenty (id);

ALTER TABLE role
  ADD COLUMN id_komponenty INT UNSIGNED NULL DEFAULT NULL AFTER popis,
  ADD CONSTRAINT fk_role_komponent FOREIGN KEY (id_komponenty) REFERENCES komponenty (id);
