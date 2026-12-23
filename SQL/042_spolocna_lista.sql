-- 042: jedna spoločná ľavá lišta (Martin: "lava lista ma byt spolocna nie dvoita")
-- Osobný vzhľad má v lište vlastný názov, aby tam neboli dve rovnaké položky „Vzhľad“.
SET NAMES utf8mb4;
INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, max_dlzka, popis)
  SELECT id, 'profil.menu_vzhlad', 'text', 'Môj vzhľad', 'Môj vzhľad', 60, 'Ľavá lišta: osobný vzhľad' FROM komponenty WHERE kod = 'pouzivatelia';