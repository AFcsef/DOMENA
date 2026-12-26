-- 124: rozloženie hlavnej stránky bez šípok, s „Pridať modul“ a premenovaním záložky
INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, max_dlzka, popis)
  SELECT id_komponenty, 'moduly.pridat_modul', typ, 'Pridať modul', 'Pridať modul', max_dlzka, popis
    FROM texty WHERE kluc = 'moduly.nova_zalozka' AND jazyk = 'sk'
    AND NOT EXISTS (SELECT 1 FROM texty t WHERE t.kluc = 'moduly.pridat_modul');
UPDATE texty SET text = 'Modul ťahajte myšou (na telefóne za bodky), na mieste vloženia sa uvoľní medzera. Bez ťahania použite „Pridať modul“. Ceruzka premenuje záložku.',
       predvoleny_text = 'Modul ťahajte myšou (na telefóne za bodky), na mieste vloženia sa uvoľní medzera. Bez ťahania použite „Pridať modul“. Ceruzka premenuje záložku.'
 WHERE kluc = 'moduly.rozlozenie_navod';
