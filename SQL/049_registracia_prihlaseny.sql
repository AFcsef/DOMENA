-- 049: hláška, keď registračný odkaz otvorí už prihlásený (predtým tiché presmerovanie na hlavnú stránku)
SET NAMES utf8mb4;
INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, max_dlzka, popis)
  SELECT texty.id_komponenty, 'registracia.chyba_prihlaseny', 'chyba', v.text, v.text, 300, 'Registrácia otvorená v okne, kde je niekto prihlásený'
    FROM texty
    JOIN (SELECT 'V tomto okne ste už prihlásený, preto sa registrácia neotvorila. Otvorte odkaz z pozvánky v anonymnom okne, alebo sa odhláste a otvorte ho znova.' AS text) v
   WHERE texty.kluc = 'registracia.chyba_pozvanka';