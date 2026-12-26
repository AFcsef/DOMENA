-- 125: nápoveda rozloženia: celé záložky sa dajú presúvať doľava a doprava
UPDATE texty SET text = 'Modul ťahajte myšou (na telefóne za bodky), celú záložku za jej nadpis doľava alebo doprava. Bez ťahania modul presuniete cez „Pridať modul“. Ceruzka premenuje záložku.',
       predvoleny_text = 'Modul ťahajte myšou (na telefóne za bodky), celú záložku za jej nadpis doľava alebo doprava. Bez ťahania modul presuniete cez „Pridať modul“. Ceruzka premenuje záložku.'
 WHERE kluc = 'moduly.rozlozenie_navod';
