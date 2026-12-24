-- 047: vo vlastnom texte pozvánky sú iné odkazy zakázané (Martin: "zakaz")
SET NAMES utf8mb4;
INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, max_dlzka, popis)
  SELECT id_komponenty, 'pozvanky.chyba_odkaz', 'chyba', 'Do textu pozvánky nemožno vložiť odkaz, webovú ani e-mailovú adresu. Za bodkou vo vete nechajte medzeru.', 'Do textu pozvánky nemožno vložiť odkaz, webovú ani e-mailovú adresu. Za bodkou vo vete nechajte medzeru.', 200, 'Nová pozvánka: odkaz vo vlastnom texte'
    FROM texty WHERE kluc = 'pozvanky.chyba_text';
UPDATE texty SET text = 'Upravený text sa pošle len v tejto pozvánke a nikde sa neuloží. Odkaz na registráciu sa pridá za neho. Iné odkazy a adresy v texte nie sú dovolené.', predvoleny_text = 'Upravený text sa pošle len v tejto pozvánke a nikde sa neuloží. Odkaz na registráciu sa pridá za neho. Iné odkazy a adresy v texte nie sú dovolené.' WHERE kluc = 'pozvanky.text_popis';