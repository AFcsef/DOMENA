-- 126: rozloženie sa ukladá naraz tlačidlom Uložiť
INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, max_dlzka, popis)
  SELECT id_komponenty, 'moduly.neulozene', typ, 'Máte neuložené zmeny.', 'Máte neuložené zmeny.', max_dlzka, popis
    FROM texty WHERE kluc = 'moduly.nova_zalozka' AND jazyk = 'sk'
    AND NOT EXISTS (SELECT 1 FROM texty t WHERE t.kluc = 'moduly.neulozene');
UPDATE texty SET text = 'Modul ťahajte myšou (na telefóne za bodky), celú záložku za jej nadpis. Bez ťahania modul presuniete cez „Pridať modul“. Ceruzka premenuje záložku. Zmeny potvrďte tlačidlom Uložiť.',
       predvoleny_text = 'Modul ťahajte myšou (na telefóne za bodky), celú záložku za jej nadpis. Bez ťahania modul presuniete cez „Pridať modul“. Ceruzka premenuje záložku. Zmeny potvrďte tlačidlom Uložiť.'
 WHERE kluc = 'moduly.rozlozenie_navod';
