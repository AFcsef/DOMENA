-- 129: potvrdenie pred odobratím záložky s modulmi
SET NAMES utf8mb4;
INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, parametre, max_dlzka, popis)
  SELECT id_komponenty, 'moduly.odobrat_potvrdenie', typ, 'Odobrať záložku „{nazov}“? Jej moduly sa presunú do záložky „{ciel}“.', 'Odobrať záložku „{nazov}“? Jej moduly sa presunú do záložky „{ciel}“.', 'nazov,ciel', max_dlzka, popis
    FROM texty WHERE kluc = 'moduly.nova_zalozka' AND jazyk = 'sk'
    AND NOT EXISTS (SELECT 1 FROM texty t WHERE t.kluc = 'moduly.odobrat_potvrdenie');
