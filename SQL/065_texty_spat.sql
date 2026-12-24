-- 065: tlacidla "Spat na ..." s bublinou (Martin: "2 ale do textu pridaj kde sa vraciame ako bublinu")
SET NAMES utf8mb4;

INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, max_dlzka, popis)
  SELECT id, 'jadro.spat.pouzivatelia', 'text', 'Späť na zoznam používateľov', 'Späť na zoznam používateľov', 200, 'Tlačidlo späť' FROM komponenty WHERE kod = 'jadro';
INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, max_dlzka, popis)
  SELECT id, 'jadro.spat.pouzivatelia_bublina', 'text', 'Vrátite sa na zoznam používateľov.', 'Vrátite sa na zoznam používateľov.', 200, 'Tlačidlo späť' FROM komponenty WHERE kod = 'jadro';
INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, max_dlzka, popis)
  SELECT id, 'jadro.spat.roly', 'text', 'Späť na zoznam rolí', 'Späť na zoznam rolí', 200, 'Tlačidlo späť' FROM komponenty WHERE kod = 'jadro';
INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, max_dlzka, popis)
  SELECT id, 'jadro.spat.roly_bublina', 'text', 'Vrátite sa na zoznam rolí.', 'Vrátite sa na zoznam rolí.', 200, 'Tlačidlo späť' FROM komponenty WHERE kod = 'jadro';
INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, max_dlzka, popis)
  SELECT id, 'jadro.spat.moduly', 'text', 'Späť na správu modulov', 'Späť na správu modulov', 200, 'Tlačidlo späť' FROM komponenty WHERE kod = 'jadro';
INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, max_dlzka, popis)
  SELECT id, 'jadro.spat.moduly_bublina', 'text', 'Vrátite sa na správu modulov.', 'Vrátite sa na správu modulov.', 200, 'Tlačidlo späť' FROM komponenty WHERE kod = 'jadro';
INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, max_dlzka, popis)
  SELECT id, 'jadro.spat.profil', 'text', 'Späť na môj profil', 'Späť na môj profil', 200, 'Tlačidlo späť' FROM komponenty WHERE kod = 'jadro';
INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, max_dlzka, popis)
  SELECT id, 'jadro.spat.profil_bublina', 'text', 'Vrátite sa na stránku svojho profilu.', 'Vrátite sa na stránku svojho profilu.', 200, 'Tlačidlo späť' FROM komponenty WHERE kod = 'jadro';
INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, max_dlzka, popis)
  SELECT id, 'jadro.spat.prihlasenie', 'text', 'Späť na prihlásenie', 'Späť na prihlásenie', 200, 'Tlačidlo späť' FROM komponenty WHERE kod = 'jadro';
INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, max_dlzka, popis)
  SELECT id, 'jadro.spat.prihlasenie_bublina', 'text', 'Vrátite sa na prihlasovaciu stránku.', 'Vrátite sa na prihlasovaciu stránku.', 200, 'Tlačidlo späť' FROM komponenty WHERE kod = 'jadro';
INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, max_dlzka, popis)
  SELECT id, 'jadro.spat.krok_bublina', 'text', 'Vrátite sa o jeden krok sprievodcu.', 'Vrátite sa o jeden krok sprievodcu.', 200, 'Tlačidlo späť' FROM komponenty WHERE kod = 'jadro';
INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, max_dlzka, popis)
  SELECT id, 'stolove_hry.spat.zoznam', 'text', 'Späť na zoznam hier', 'Späť na zoznam hier', 200, 'Tlačidlo späť' FROM komponenty WHERE kod = 'stolove_hry';
INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, max_dlzka, popis)
  SELECT id, 'stolove_hry.spat.zoznam_bublina', 'text', 'Vrátite sa na zoznam hier.', 'Vrátite sa na zoznam hier.', 200, 'Tlačidlo späť' FROM komponenty WHERE kod = 'stolove_hry';
INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, max_dlzka, popis)
  SELECT id, 'stolove_hry.spat.hra', 'text', 'Späť na stránku hry', 'Späť na stránku hry', 200, 'Tlačidlo späť' FROM komponenty WHERE kod = 'stolove_hry';
INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, max_dlzka, popis)
  SELECT id, 'stolove_hry.spat.hra_bublina', 'text', 'Vrátite sa na stránku tejto hry, ako ju vidia hráči.', 'Vrátite sa na stránku tejto hry, ako ju vidia hráči.', 200, 'Tlačidlo späť' FROM komponenty WHERE kod = 'stolove_hry';
