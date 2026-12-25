-- 100: nový názov správy modulov; štítok „Obsahuje nastavenia“ sa už nepoužíva
SET NAMES utf8mb4;
UPDATE texty SET text = IF(text = predvoleny_text, 'Správa modulov s nastaveniami', text), predvoleny_text = 'Správa modulov s nastaveniami', verzia = verzia + 1 WHERE kluc = 'jadro.menu.moduly' AND jazyk = 'sk';
UPDATE texty SET aktivny = 0 WHERE kluc = 'moduly.ma_nastavenia';