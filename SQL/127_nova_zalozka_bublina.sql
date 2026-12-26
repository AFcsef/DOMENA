-- 127: bublina pri neaktívnom tlačidle „Nová záložka“
INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, max_dlzka, popis)
  SELECT id_komponenty, 'moduly.vsetky_maju_zalozku', typ, 'Každý modul už má vlastnú záložku.', 'Každý modul už má vlastnú záložku.', max_dlzka, popis
    FROM texty WHERE kluc = 'moduly.nova_zalozka' AND jazyk = 'sk'
    AND NOT EXISTS (SELECT 1 FROM texty t WHERE t.kluc = 'moduly.vsetky_maju_zalozku');
