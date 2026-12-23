-- 035: texty k polium hesla (odfajkavane pravidla, popis noveho hesla)
SET NAMES utf8mb4;

INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, parametre, povinne_parametre, max_dlzka, popis)
  SELECT k.id, v.kluc, 'text', v.text, v.text, v.parametre, v.parametre, v.max_dlzka, v.popis
    FROM komponenty k
    JOIN (
      SELECT 'heslo.pole_nove' AS kluc, 'Nové heslo' AS text, NULL AS parametre, 100 AS max_dlzka, 'Pole pri zmene a obnove hesla' AS popis
      UNION ALL SELECT 'heslo.pravidlo_dlzka', 'Aspoň {min} znakov', 'min', 100, 'Pravidlo pod poľom hesla, odfajkne sa pri písaní'
      UNION ALL SELECT 'heslo.pravidlo_meno', 'Iné ako prihlasovacie meno a e-mail', NULL, 100, 'Pravidlo pod poľom hesla'
      UNION ALL SELECT 'heslo.pravidlo_opakovanie', 'Nie je to stále ten istý znak', NULL, 100, 'Pravidlo pod poľom hesla'
      UNION ALL SELECT 'heslo.pravidlo_zhoda', 'Obe heslá sa zhodujú', NULL, 100, 'Pravidlo pod poľom hesla'
    ) v
   WHERE k.kod = 'pouzivatelia';
