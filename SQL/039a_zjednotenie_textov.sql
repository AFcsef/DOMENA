-- 039a: dva nové texty z 039 sa zhodovali s existujúcimi (pravidlo: žiadne duplicitné texty)
SET NAMES utf8mb4;
UPDATE texty SET text = 'meniť texty', predvoleny_text = 'meniť texty' WHERE kluc = 'sprava_textov.pravo_upravit';
UPDATE texty SET text = 'E-mailový text', predvoleny_text = 'E-mailový text' WHERE kluc = 'sprava_textov.typ_email';
