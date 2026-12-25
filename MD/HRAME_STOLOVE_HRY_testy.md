<!-- Aktualizované: 21. 12. 2026 · PC: AFCSEF-PC -->
# HRAME_STOLOVE_HRY – výsledky testov

## 21. 12. 2026 (AFCSEF-PC)
- Kontrola existencie (SHOW TABLES, SHOW TRIGGERS): OK. Tabuľky pouzivatelia, pozvanky, pozvanky_historia a triggery tr_pozvanky_po_vlozeni, tr_pozvanky_po_zmene existujú.
- Zápisový test triggerov: čaká na schválenie Martina.

## 21. 12. 2026, 22:15 (AFCSEF-PC) – test triggerov
- Transakcia s ROLLBACK (schválil Martin). INSERT do pozvanky zapísal do pozvanky_historia udalosť 'vytvorena'; zmena stavu na 'prijata' zapísala druhý záznam s poznámkou 'stav z odoslana na prijata'; UPDATE bez zmeny stavu nezapísal nič. Výsledok: OK.
- Po ROLLBACK sú všetky tri tabuľky prázdne (0, 0, 0).

## 21. 12. 2026, 23:40 (AFCSEF-PC) – PHP na hostingu
- Dočasný test_verzia.php nahraný cez FTPS, otvorený cez HTTPS (HTTP 200): PHP 8.4.29, PDO_MYSQL: ano. Súbor hneď zmazaný, zoznam adresára potvrdil, že tam už nie je. Výsledok: OK.
- Na serveri už boli podpriečinky SQL, SUBORY, PHP v /public_html/HRAME_STOLOVE_HRY/.

## 21. 12. 2026, 23:59 (AFCSEF-PC) – vytvorenie ďalších objektov a testy (transakcia s ROLLBACK)
- Záloha pred zmenou: `SQL\zalohy\zaloha_2026-12-21_pred_005_006_004.sql`. Vytvorené: prihlasovacie_pokusy, komponenty, role, prava, role_prava, pouzivatelia_role, pouzivatelia_prava a procedúry pridaj, vyber_podla_id, vyber_podla_mena, prihlasenie_zlyhalo, prihlasenie_ok, deaktivuj, efektivne_prava, vycisti, pocet_ip.
- Výsledok: **27 kontrol OK**. Pri prvom behu vyšla jedna kontrola chybne kvôli mojej nesprávnej očakávanej hodnote v teste (22 namiesto 23 riadkov po vyčistení); procedúra bola správna, po oprave testu všetko prešlo.
- pridaj: vloženie, email na malé písmená, prázdne zobrazené meno = NULL, duplicita, neplatný email, krátke meno, krátky hash.
- vyber: podľa id bez hesla a tajomstva 2FA; podľa mena aj emailu (bez ohľadu na veľkosť písmen, ostrihané), neexistujúci = prázdny výsledok.
- prihlasenie_zlyhalo: 1.–4. pokus bez zamknutia; 5. = 15 min, 10. = 30 min, 15. = 60 min, 20. = 120 min; počítadlo 20. prihlasenie_ok vynuluje počítadlo a zamknutie. pocet_ip správne (21; úspešný pokus sa nepočíta). vycisti zmaže záznam starší ako 30 dní.
- efektivne_prava: zjednotenie z viacerých rolí bez duplicít, povolená výnimka, zákaz má prednosť, expirovaný zákaz sa neuplatní, rola s budúcou platnosťou sa neuplatní, neaktívny komponent / rola / používateľ nedáva práva.
- deaktivuj: nastaví aktivny = 0, neexistujúci používateľ dá chybu. Trigger pozvánok: vytvorena + prijata.
- Po ROLLBACK sú všetky dotknuté tabuľky prázdne (0).

## 22. 12. 2026 (AFCSEF-PC) – bezpečnostné prepracovanie procedúr, GDPR, pozvánky (všetko v transakcii s ROLLBACK)
- Záloha pred zmenou: `SQL\zalohy\zaloha_2026-12-22_pred_007_010.sql` (dáta a štruktúra) a `..._procedury.sql` (pôvodné definície 9 procedúr).
- Vytvorené: tabuľka `audit_zmien`, funkcia `fn_ma_pravo`, procedúry `zoznam`, `zmen`, `deaktivuj` (právo `deaktivovat`), prepracované `pridaj`, `vyber_podla_id`, `vyber_podla_mena`, `efektivne_prava`, `prihlasenie_zlyhalo`, `prihlasenie_ok`, `vycisti`, `pocet_ip`, nové `anonymizuj`, `export`, `sp_instalacia_prvy_admin`, `sp_pozvanky_prijmi`; počiatočné dáta (komponent pouzivatelia, 5 práv, roly admin a pouzivatel, 5 prepojení). **Prvý admin nebol vytvorený** (urobí sa na Martinov pokyn).
- Výsledok: **všetkých 41 kontrol OK** (skript `SQL\testy\test_procedury_2026-12-22.php`, Argon2id hash).
- Kontrola práv: bez práva, neexistujúci a neaktívny konajúci = `PRISTUP_ZAMIETNUTY`; zamietnuté pokusy sa zapíšu do auditu; samotné `spravovat` nestačí na deaktiváciu.
- Validácia: zlý formát hashu (čistý text), meno, email, hodnoty; nedá sa deaktivovať ani anonymizovať vlastný účet.
- Zamykanie 5./10./15. pokus = 15/30/60 min, zamknutie sa zapíše do auditu; zamknutý a neaktívny účet sa neprihlási ani cez `prihlasenie_ok`.
- Zoznam: filter, `%` a `_` doslovne, bez hesla a tajomstva, limit 100. Audit obsahuje len názvy stĺpcov.
- Pozvánky: neplatný, expirovaný a použitý token = `POZVANKA_NEPLATNA`; mimo transakcie sa registrácia odmietne (`@@in_transaction` v MariaDB funguje); po prijatí účet s overeným emailom, rola `pouzivatel`, história.
- GDPR: export (6 sád, bez hesla a tajomstva 2FA, zapíše audit), anonymizácia (nahradí údaje, zruší pozvánky a poznámky, zapíše audit, druhé volanie = `POUZIVATEL_NEEXISTUJE`).
- Prvý admin: len raz (druhé volanie zamietnuté).
- Po ROLLBACK sú dátové tabuľky prázdne; zostali len počiatočné dáta (1 komponent, 5 práv, 2 roly, 5 prepojení).

## 22. 12. 2026, 00:25 (AFCSEF-PC) – PHP kostra lokálne (bez DB, `php -S` na 127.0.0.1:8081, server po teste zastavený)
- Syntax všetkých .php súborov: OK. Prvý beh odhalil chybu: PHP 8.4 označuje `session.sid_length` a `sid_bits_per_character` ako zastarané (deprecated) a prísny obsluhovač chýb to zmenil na výnimku; nastavenia odstránené (predvolené hodnoty sú dosť silné), druhý beh OK.
- TOTP podľa RFC 6238 (5 testovacích vektorov), zlý kód, zlý formát, kód mimo okna, šifrovanie tajomstva a poškodené dáta: **9 kontrol OK** (`PHP\testy\test_totp.php`).
- Stránka prihlásenia: HTTP 200, HTML5 (`<!DOCTYPE html>`, `lang="sk"`, viewport), CSRF pole; hlavičky CSP, X-Content-Type-Options, Referrer-Policy, Permissions-Policy, COOP, CORP, X-Frame-Options, Cache-Control no-store, cookie HttpOnly a SameSite=Strict; bez X-Powered-By. HSTS a Secure/`__Host-` cookie sa uplatnia až cez HTTPS (lokálne len loopback bez HTTPS).
- Chránená stránka bez prihlásenia = presmerovanie (303); POST bez tokenu, so zlým tokenom aj s platným tokenom a cudzím Origin = 400; odhlásenie cez GET nič nerobí; 2FA stránka bez čakajúceho prihlásenia = presmerovanie.
- NEOTESTOVANÉ (čaká na pokyn Martina, vyžaduje pripojenie k DB a prvého admina): celé prihlásenie s databázou, limit pokusov, 2FA s reálnym účtom, zoznam používateľov, .htaccess (vstavaný server ho nepoužíva), správanie na hostingu (HTTPS, hlavičky, /data a /conf mimo webu).

## 22. 12. 2026 (AFCSEF-PC) – overenie Event Scheduler (len čítanie, so súhlasom Martina)
- `SHOW VARIABLES LIKE 'event_scheduler'` = **ON**.
- `SHOW GRANTS FOR CURRENT_USER`: účet má na našej DB práva SELECT, INSERT, UPDATE, DELETE, CREATE, DROP, INDEX, ALTER, CREATE TEMPORARY TABLES, LOCK TABLES, EXECUTE, CREATE VIEW, SHOW VIEW, CREATE ROUTINE, ALTER ROUTINE, **EVENT**, TRIGGER; globálne len USAGE. (Meno účtu, hostiteľ a heslo vo výpise nezobrazené ani uložené.)
- Záver: udalosti MariaDB sú na hostingu použiteľné. Nič sa nezmenilo.

## 22. 12. 2026 (AFCSEF-PC) – SQL 011 spustené (Martin: „spusti") a otestované
- Záloha pred spustením: `SQL\zalohy\zaloha_2026-12-22_pred_011.sql` (tabuľky a údaje) a `..._pred_011_procedury.sql` (16 rutín).
- Spustené: tabuľka `overovacie_tokeny`; stĺpce `pouzivatelia.dvojfaktor_posledny_krok` a `pouzivatelia.heslo_zmenene_o`; upravená `sp_pozvanky_prijmi` (nový parameter `p_overovaci_hash`); nové procedúry `sp_overovacie_tokeny_poziadaj`, `sp_overovacie_tokeny_over`, `sp_pouzivatelia_email_zmen_ziadost`, `sp_pouzivatelia_heslo_zmen`, `sp_pouzivatelia_heslo_reset`, `sp_pouzivatelia_totp_krok`, `sp_pouzivatelia_relacia_platna`. Súbor: `SQL\011_overenie_heslo_totp.sql` (rovnaký ako návrh). Nástroj `db.php` upravený, aby rozdeľoval aj príkazy `ALTER`.
- Test v transakcii s ROLLBACK (`SQL\testy\test_011_2026-12-22.php`): **51 kontrol OK, 0 chýb**. Pokryté: registrácia z pozvánky (e-mail neoverený, token 24 h, druhé použitie pozvánky zlyhá), overenie tokenu (jednorazový, expirovaný, zlý formát), žiadosť o nový odkaz (neznámy e-mail bez chyby, správny účel podľa stavu e-mailu, limit 3 za hodinu, starý token sa zneplatní, reset 30 min), reset hesla (nastaví heslo a `heslo_zmenene_o`, vynuluje zamknutie, 2FA ostáva, druhé použitie a cudzí účel zlyhajú), zmena hesla (len overený účet, zlý hash, audit bez hodnôt), zmena e-mailu (starý platí do potvrdenia, existujúci e-mail = bez tokenu, kolízia pri potvrdení), TOTP krok (rovnaký a starší krok odmietnutý, účet bez 2FA = 0, audit), platnosť relácie (staršia ako zmena hesla = 0, deaktivovaný = 0). Po ROLLBACK nezostali testovacie záznamy ani tokeny.
- PHP: `php -l` všetkých súborov OK (bez BOM); `test_totp_krok.php` 6/6 OK, `test_totp.php` 9/9 OK; lokálny server: prihlásenie 200, `index.php` bez prihlásenia 303.
- Zmeny v PHP: povolené procedúry `sp_pouzivatelia_relacia_platna` a `sp_pouzivatelia_totp_krok` (nový `Db::volaOut`), pravidlo A (neoverený e-mail = všeobecné zlyhanie bez počítania pokusov), ochrana TOTP proti opakovaniu, kontrola platnosti relácie pri každej požiadavke.
- NEOTESTOVANÉ: prihlásenie PHP proti reálnej DB (čaká na lokálnu konfiguráciu a prvého admina, na pokyn Martina), stránky registrácie/overenia/resetu (ešte nenapísané), odosielanie e-mailov.

## 22. 12. 2026 (AFCSEF-PC) – prvý správca a test prihlásenia proti reálnej DB
- Prvý správca vytvorený skriptom `bin\instalacia_admin.php --subor` zo súboru `D:\.env\spravca.env` (Martin ho dal na vstup, hodnoty sa nevypisovali ani nekopírovali). Heslo zahashované Argon2id, zavolaná `sp_instalacia_prvy_admin`. Kontrola (len počty): 1 používateľ, rola admin, e-mail overený, aktívny, hash Argon2id, 1 záznam v audite `instalacia.prvy_admin`.
- Prvý pokus zlyhal na formáte súboru (riadky bez kľúča), skript vtedy nič nezapísal; Martin súbor opravil.
- Test logiky prihlásenia (`PHP\testy\test_prihlasenie_db.php`, testovací používatelia v transakcii s ROLLBACK, bez hesla skutočného správcu): **33 kontrol OK, 0 chýb**. Pokryté: dobré heslo = OK a relácia nesie id; zlé heslo, neznáme meno, prázdne a príliš dlhé heslo = rovnaké zlyhanie; počítadlo; zamknutie po 5 zlyhaniach, počas zamknutia ani dobré heslo neprejde a počítadlo sa nezvyšuje; neoverený e-mail (pravidlo A) a neaktívny účet = zlyhanie bez počítania; limit IP 20/15 min = LIMIT; 2FA (dobré heslo → DVOJFAKTOR, zlý kód, dobrý kód, **opakovaný kód odmietnutý**, bez čakania odmietnuté); platnosť relácie po zmene hesla; práva admina (5), zoznam bez hashov a tajomstiev, bez práva = PRISTUP_ZAMIETNUTY, nepovolená procedúra sa nevykoná. Po ROLLBACK nezostali testovacie účty a v DB je stále 1 používateľ.
- NEOTESTOVANÉ: skutočné prihlásenie v prehliadači s heslom správcu (urobí Martin), HTTP odhlásenie s relevantnou reláciou.

## 22. 12. 2026 (AFCSEF-PC) – oprava CSRF v prehliadači a „naposledy prihlásený"
- Martin: po odoslaní prihlásenia v prehliadači chyba „Požiadavku sa nepodarilo overiť". Reprodukované v prehliadači (Browser pane); príčina: pri `Referrer-Policy: no-referrer` posiela prehliadač pri POST hlavičku `Origin: null`, kontrola Origin ju správne odmietla. Oprava: `Referrer-Policy: same-origin` (v `Hlavicky.php` aj `.htaccess`); kontrola Origin zostala prísna (hodnota `null` sa nepovolí), token CSRF aj SameSite=Strict platia. Po oprave v prehliadači s neexistujúcim testovacím menom: všeobecná hláška o neúspešnom prihlásení (bez chyby CSRF). Ladiaci záznam odstránený.
- Nové: úvodná stránka ukazuje „Naposledy ste sa prihlásili: <čas>" (predchádzajúce prihlásenie, prečítané pred prepísaním; pri prvom prihlásení „prvé prihlásenie"). Bez zmeny DB. Test prihlásenia proti DB: 36 kontrol (+3 nové), výsledok vyššie v tomto beh.

## 22. 12. 2026, 00:00 UTC (01:00 stredoeurópsky) (AFCSEF-PC) – skúšobný e-mail z noreply na adresu správcu
- Martin schválil jeden test na jeho zaregistrovanú adresu (adresa v DB, nevypísaná). Odosielateľ noreply@rodina-ml.com, predmet „Test noreply 2", smtp.exohosting.com:465 (SSL, certifikát servera overený).
- Odpovede SMTP: banner 220, EHLO 250, AUTH 235, MAIL FROM 250, RCPT 250, DATA 354, odoslanie **250 OK id=1xfnI6-000BAS-5z**.
- Doručenie sa overuje u Martina (schránka a spam). Staršia správa „Test noreply" (21. 12. 21:40:45 UTC, id 1xfl7u-00000000J6t-11Qy) na info@rodina-ml.com sa nedoručila.
- DNS (len čítanie): SPF `v=spf1 a mx include:_spf.dnsserver.eu ?all` (neutrálne), DMARC chýba, DKIM neoverený.

**Výsledok (22. 12. 2026, Martin):** e-mail „Test noreply 2" **dorazil** do doručenej pošty, odosielanie z noreply@rodina-ml.com cez SMTP funguje. Staršia správa na info@ sa nedoručila (adresa pravdepodobne nie je skutočná schránka).

## 22. 12. 2026, ~02:10 SEČ (AFCSEF-PC) – kontrola DNS po zapnutí SPF/DKIM v Exoweb (len čítanie)
- Martin uložil v správe e-mailov SPF send, SPF receive a DKIM send okolo 01:03 SEČ. Po ~1 hodine: `rodina-ml.com` TXT stále `v=spf1 a mx include:_spf.dnsserver.eu ?all` (rovnako na 8.8.8.8, 1.1.1.1 aj na autoritatívnom ns.exohosting.sk), **DMARC záznam neexistuje**, **DKIM záznam sa nenašiel** pri bežných selektoroch (default, mail, dkim, exo, selector1, selector2, s1, k1, x, exohosting, dnsserver; kontrola proti náhodnému názvu potvrdila, že sa nevracia zástupný záznam).
- `_spf.dnsserver.eu` (hostingový include) = `v=spf1 ip4:92.240.253.0/24 ip4:185.184.28.0/26 ~all`; odosielací server by mal byť v týchto rozsahoch, takže SPF pass pravdepodobne už teraz prechádza (nedá sa potvrdiť bez hlavičiek správy).
- Poznámka: moja predchádzajúca DNS kontrola z 22. 12. hlásila „DKIM nájdený" pre všetky selektory chybne (skript nepovažoval „bez záznamu" za chybu); správne zistenie je, že DKIM zatiaľ nie je viditeľný.
- Nový test e-mailu sa nerobil (schválený bol len „Test noreply 2").

## 22. 12. 2026, noc (AFCSEF-PC) – príprava nastavenia 2FA (lokálne, bez zápisu do DB)
- Nový test `PHP\testy\test_dvojfaktor_nastavenie.php`: **15/15 OK** (tajomstvo base32 32 znakov, RFC 4648 vektor, vlastný TOTP kód prejde, otpauth URI, 10 jedinečných záložných kódov tvaru xxxxx-xxxxx, normalizácia, HMAC hash, šifrovanie tam a späť).
- Všetky PHP súbory prešli `php -l`, žiadny BOM.
- Stránka `nastavenie_2fa.php` a procedúry z SQL 012 **nie sú otestované s DB** (SQL 012 je len návrh, nespustený). Po schválení: záloha, spustenie, transakčný test.
- Lokálny server (PID 412) zastavený, port 8081 je zatvorený. `D:\.env\spravca.env` už neexistuje.

## 22. 12. 2026 (AFCSEF-PC) – SQL 012a a 012 spustené (Martin: „spusti")
- Záloha pred spustením: `SQL\zalohy\zaloha_2026-12-22_pred_012.sql` (tabuľky a dáta, bez hesiel). Nové procedúry sa len vytvárali, žiadne staré sa nemenili.
- 012a: tabuľka `nastavenia` (10 hodnôt), práva `nastavenia.zobrazit/spravovat` pre rolu admin, `fn_nastavenie`, `sp_nastavenia_zoznam`, `sp_nastavenia_zmen`. 012: `zalozne_kody`, `dovercive_zariadenia`, 6 procedúr. Všetko prešlo bez chyby.
- Test `SQL\testy\test_012_2026-12-22.php` (transakcia + ROLLBACK): **51 OK, 1 chyba**. Chyba: `sp_dovercive_zariadenie_over` vrátil 0 pri druhom overení toho istého zariadenia v tej istej sekunde (ROW_COUNT je 0, keď sa riadok nezmenil). Oprava je v návrhu `012b_navrh_spolocne_funkcie.sql` (nespustené). Po ROLLBACK: 10 nastavení, žiadne testové účty, hodnota hesla znova 14.

## 22. 12. 2026 (AFCSEF-PC) – SQL 012b spustené (Martin: „spust")
- Záloha procedúr pred spustením: `SQL\zalohy\zaloha_2026-12-22_pred_012b_procedury.sql` (32 objektov).
- Vytvorené: `fn_je_hash`, `fn_je_admin`, `sp_audit_zapis`, `sp_totp_krok_over`; prepracované `sp_nastavenia_zmen`, `sp_dvojfaktor_zapni`, `sp_dvojfaktor_zalozny_kod_pouzi`, `sp_dovercive_zariadenie_pridaj/over/zrus`.
- `test_012_2026-12-22.php`: **52 OK, 0 chýb** (chyba s opakovaným overením zariadenia opravená). Regresné testy 011 a prihlásenia pozri nižšie.
- Regresia: test 011 51/51 OK; test prihlásenia s DB 36/36 OK po úprave očakávania (admin má teraz 7 práv: 5 používatelia + 2 nastavenia).

## 22. 12. 2026 (AFCSEF-PC) – úplný beh testov po SQL 012b (Martin: „testni")
- `test_totp.php` OK, `test_totp_krok.php` OK, `test_dvojfaktor_nastavenie.php` 15/15, `test_prihlasenie_db.php` 36/36 (prihlásenie vrátane 2FA a opakovaného kódu), `test_011` 51/51, `test_012` 52/52 (nastavenia, zapnutie 2FA, záložné kódy, zapamätanie zariadenia, limity, admin 7 dní).
- Po testoch: v DB 1 používateľ (admin), žiadne testové dáta.
- **Nepokryté:** prihlásenie so záložným kódom cez PHP (`Prihlasenie::overDvojfaktor`), stránka `nastavenie_2fa.php` s DB a PHP časť zapamätania zariadenia (cookie) – PHP časť ešte nie je napísaná.

## 22. 12. 2026 (AFCSEF-PC) – DKIM aktívny
- DNS TXT `smtpeh._domainkey.rodina-ml.com` (v=DKIM1, 402 znakov) viditeľný na 8.8.8.8, 1.1.1.1 aj autoritatívnom ns.exohosting.sk; zhoduje sa so screenshotom z Exoweb (začiatok, stred, koniec). SPF stále `?all`, DMARC chýba. Test s hlavičkami (dkim=pass) čaká na schválenie.

## 22. 12. 2026, 10:54:30 SEČ (AFCSEF-PC) – skúšobný e-mail „Test noreply 3"
- Martin schválil jeden test na zaregistrovanú adresu (nevypísaná). SMTP: 220, 250, AUTH 235, MAIL FROM 250, RCPT 250, DATA 354, odoslanie **250 OK id=1xfwa1-00000000JUZ-2C8M**. Čaká sa na kontrolu hlavičiek (dkim=pass, spf=pass) u Martina.

## 22. 12. 2026 (AFCSEF-PC) – kontrola DNS po sprísnení SPF a pridaní DMARC (len čítanie)
- SPF: `v=spf1 a mx include:_spf.dnsserver.eu ~all` (8.8.8.8, 1.1.1.1 aj autoritatívny ns.exohosting.sk).
- DMARC `_dmarc.rodina-ml.com`: `v=DMARC1; p=none; rua=mailto:<Martinov Gmail>; fo=1` (politika **p=none**, len sledovanie, agregované hlásenia chodia Martinovi).
- DKIM `smtpeh._domainkey.rodina-ml.com` aktívny (pozri vyššie). Skúšobný e-mail „Test noreply 3" čaká na kontrolu hlavičiek.

## 22. 12. 2026 (AFCSEF-PC) – PHP zapamätanie zariadenia a záložné kódy pri prihlásení
- Nová trieda `ZapamatanieZariadenia` (cookie `__Host-hsh_2fa` / lokálne `hsh_2fa`, HttpOnly, SameSite=Strict, token 32 bajtov, v DB len HMAC hash), políčko „Zapamätať toto zariadenie" na stránke kódu 2FA, `Prihlasenie` preskočí 2FA pri platnom zariadení.
- `test_prihlasenie_db.php`: **49/49 OK** (pribudlo 13): záložný kód (zlý, platný s veľkými písmenami a pomlčkou, druhý raz), zapamätanie (uložené v DB, bez cookie sa pýta kód, cudzia a zle tvarovaná cookie, platná cookie = prihlásenie bez kódu, zlé heslo aj s cookie zlyhá, po zmene hesla sa pýta, po zrušení sa pýta).
- Nepokryté: reálny prehliadač (nastavenie cookie), stránka `nastavenie_2fa.php` s DB.

## 22. 12. 2026, ~13:30 SEČ (AFCSEF-PC) – test v skutočnom prehliadači (lokálny server, dočasný účet t_test_2fa; Martin schválil)
- Záloha DB pred testom: `SQL\zalohy\zaloha_<dátum>_pred_testovacim_uctom.sql` + kópia v `Z:\Zálohy\DOMENA\SQL_DB\`. Účet vytvorený s náhodným heslom (heslo nevypísané, súbor po teste zmazaný).
- **Nájdená a opravená chyba:** `nastavenie_2fa.php` vracal 500, lebo autoloader (`zaklad.php`) neprijímal v názve triedy číslicu (`Nastavenie2fa`). Regex upravený na `[A-Za-z][A-Za-z0-9]*`.
- Prehliadač: prihlásenie bez 2FA → výzva na zapnutie 2FA na úvode OK; stránka nastavenia ukáže kľúč, zlý kód odmietnutý (kľúč ostáva), správny kód zapne 2FA a ukáže 10 záložných kódov raz; opakované otvorenie = „už zapnuté".
- Odhlásiť → heslo → stránka s kódom a políčkom „Zapamätať" → kód + zaškrtnutie → úvod (bez výzvy na 2FA). Odhlásiť → heslo → **rovno úvod bez kódu** (zapamätané zariadenie funguje).
- DB: 2FA zapnuté, tajomstvo uložené zašifrované, 10 záložných kódov, zariadenie platné 30 dní, hash 64 znakov.
- Cookie (cez curl): `hsh_2fa` HttpOnly, SameSite=Strict, Max-Age 30 dní (na HTTPS `__Host-hsh_2fa` + Secure); `document.cookie` v prehliadači je prázdny (HttpOnly).
- Záložný kód: platný raz (tvar `BF4MN-5AUYY` s veľkými písmenami), druhýkrát odmietnutý, zlý kód odmietnutý.
- Po teste: server zastavený (PID 36452), port 8081 zatvorený, testovací účet zmazaný (kaskádou aj kódy a zariadenia), v DB 1 používateľ (admin, 2FA vypnuté), `zalozne_kody`, `dovercive_zariadenia`, `overovacie_tokeny` = 0. V `audit_zmien` a `prihlasovacie_pokusy` zostali záznamy z testu (bez osobných údajov).

## 22. 12. 2026 (AFCSEF-PC) – SQL 013 spustené (Martin: „Spust")
- Záloha pred spustením: `SQL\zalohy\zaloha_<dátum>_pred_013_tabulky.sql` a `..._pred_013_procedury.sql` (+ kópie v `Z:\Zálohy\DOMENA\SQL_DB\`).
- Spustené bez chyby: `pouzivatelia.typ`, komponent `hry` + práva `hry.navrhnut`/`hry.schvalit`, 17 procedúr prepísaných na `sp_audit_zapis` a `fn_je_hash`.
- Po spustení: `test_totp` OK, `test_totp_krok` OK, `test_dvojfaktor_nastavenie` 15/15, `test_prihlasenie_db` **49/49**, `test_011` **51/51**, `test_012` **52/52**. V DB po testoch 1 používateľ (admin), tabuľky kódov a zariadení prázdne.
- **Nespustený starší test** `test_procedury_2026-12-22.php` (procedúry 007–010): padá na `sp_instalacia_prvy_admin` (vyžaduje prázdnu tabuľku používateľov, ktorá už nie je prázdna). Test som upravil (blok prvého admina sa pri neprázdnej DB preskočí a testovací admin sa vloží priamo), no jeho spustenie bolo zablokované, čaká na Martinovo schválenie.
- **Procedúry zmenené v 013, ktoré tým pádom nie sú pokryté testom:** sp_instalacia_prvy_admin, sp_pouzivatelia_anonymizuj, deaktivuj, export, pridaj, zmen, sp_prihlasovacie_pokusy_vycisti (ostatné z 17 pokrývajú testy 011, 012 a prihlásenia).

## 22. 12. 2026 (AFCSEF-PC) – starší test procedúr 007–010 po SQL 013 (Martin: „Ano")
- `test_procedury_2026-12-22.php` upravený na aktuálny stav DB (v transakcii s ROLLBACK): blok `sp_instalacia_prvy_admin` sa pri neprázdnej DB nahradí vložením testovacieho admina a kontrolou zamietnutia; `sp_pozvanky_prijmi` má 5 parametrov (pribudol hash IP); účet z pozvánky má e-mail zatiaľ neoverený (pravidlo A); admin má 7 práv; zoznam používateľov počíta aj skutočného admina.
- Výsledok: **39 OK, 0 chýb, CELKOVÝ VÝSLEDOK: OK**. Po ROLLBACK stav DB identický s počiatočným (1 používateľ, 7 práv admina). Tým sú pokryté aj procedúry zmenené v 013 (anonymizuj, deaktivuj, export, pridaj, zmen, vyčisti, pozvanky_prijmi).
- Kontrola 013: komponenty `hry`, `nastavenia`, `pouzivatelia`; práva `hry.navrhnut`, `hry.schvalit` existujú a nie sú nikomu priradené; `pouzivatelia.typ` = `clovek` (admin).
- Poznámka: `sp_instalacia_prvy_admin` vetva „prázdna DB" sa týmto testom neoveruje (test by musel zmazať skutočného admina); pokrytá bola pred 013 a zmena je len volanie `sp_audit_zapis`.

## 22. 12. 2026 (AFCSEF-PC) – SQL 014 (texty) spustené (Martin: „Spusti")
- Záloha pred spustením: `SQL\zalohy\zaloha_<dátum>_pred_014_tabulky.sql` a `..._pred_014_procedury.sql` (+ kópie v `Z:\Zálohy\DOMENA\SQL_DB\`).
- Spustené: tabuľka `texty`, komponenty `jadro` a `texty`, práva `texty.vidi/upravit/upravit_email` (admin ich má), `fn_texty_symboly_ok`, `sp_texty_over_upravu`, `sp_texty_nacitaj/zoznam/uloz/obnov_predvoleny`. Tabuľka je prázdna (naplní ju SQL 015).
- **Chyba nájdená testom a opravená (SQL 014a):** kolácia `utf8mb4_unicode_ci` robí `REGEXP` necitlivé na veľkosť písma, takže prešiel kľúč `ZLY.KLUC`, jazyk `SK` aj symbol `{Meno}`. Oprava: `(?-i)` vo všetkých regulárnych výrazoch (CHECK na tabuľke, funkcia, 2 procedúry). Pri pridávaní CHECK cez PDO sa vrátila chyba 65535, hoci sa obmedzenie vytvorilo; stav overený v `information_schema.CHECK_CONSTRAINTS` (kluc aj jazyk majú `(?-i)`).
- **Test `SQL\testy\test_014_texty.php`: 68 OK, 0 chýb** (transakcia + ROLLBACK, stav DB po teste identický). Pokrýva práva (bez práva, len upravit, len upravit_email), neexistujúci text bez prezradenia, validáciu (HTML, riadiace znaky, dĺžka, medzery, symboly), verzie, audit bez obsahu, 2FA pri e-mailových textoch (kód sa nespotrebuje pri neplatnej hodnote), obnovenie predvoleného a funkciu symbolov.
- Regresia po 014: `test_011` 51/51, `test_012` 52/52, `test_dvojfaktor_nastavenie` 15/15. Očakávaná zmena: admin má teraz 10 práv (5 používatelia + 2 nastavenia + 3 texty) – upravené testy `test_prihlasenie_db` (49/49) a `test_procedury_2026-12-22` (39).
- Pozorovanie: ďalšie regexy `[0-9a-f]{64}` v `fn_je_hash` sú tiež necitlivé na veľkosť písma (akceptujú aj veľké hex znaky); nie je to bezpečnostný problém (hash porovnávaný v _ci kolácii), ale zjednotiť s `(?-i)` pri najbližšej úprave. Práva `hry.navrhnut/schvalit` zatiaľ admin nemá (garantuje to až `fn_ma_pravo` v SQL 016).

## 22. 12. 2026 (AFCSEF-PC) – SQL 015 (presun textov) spustené (Martin: „Spusti")
- Záloha pred spustením: `SQL\zalohy\zaloha_<dátum>_pred_015_tabulky.sql` a `..._pred_015_procedury.sql` (+ kópie v `Z:\Zálohy\DOMENA\SQL_DB\`).
- Spustené: stĺpec `texty.povinne_parametre`, `fn_texty_povinne_ok`, prepísané `sp_texty_uloz` (odmietne text bez povinného symbolu) a `sp_texty_zoznam` (vracia povinné symboly), vložených 96 textov (15 `jadro`, 81 `pouzivatelia`; 6 e-mailových).
- **Chyba pri spustení (moja):** v súbore SQL 015 bol v jednej podmienke `sp_texty_uloz` namiesto nového riadka znak `\n`, takže príkaz zlyhal po tom, čo sa `sp_texty_uloz` zahodil (dočasne chýbala procedúra). Chybu som hneď opravil v súbore a spustil zvyšok (CREATE `sp_texty_uloz`, `sp_texty_zoznam`, INSERT); procedúra chýbala len počas týchto sekúnd, tabuľka bola dovtedy bez zápisov od používateľov.
- **Test `SQL\testy\test_015_texty_obsah.php`: 22 OK, 0 chýb** (kľúče v DB = schválený zoznam 96, symboly a povinné symboly platné vo všetkých textoch, text = predvolený, bez HTML, dĺžky, typy e-mailov, jediný kľúč chyby prihlásenia, uloženie bez povinného symbolu odmietnuté a kód 2FA sa nespotrebuje, s povinným symbolom prejde, obnovenie predvoleného, stav DB po ROLLBACK identický).
- Regresia: `test_014_texty` 68/68, `test_prihlasenie_db` 49/49, `test_011` 51/51, `test_012` 52/52, `test_procedury` OK, `test_dvojfaktor_nastavenie` 15/15.
- Web sa správaním nezmenil (PHP číta texty ešte z kódu); presun čítania po jednom module je ďalší krok.

## 22. 12. 2026, ~17:25 (AFCSEF-PC) – prepis prihlásenia, kódu 2FA a úvodu na texty z tabuľky (Martin: „Ano")
- Nová trieda `Hsh\Jadro\Texty`, `sp_texty_nacitaj` pridaná do `Db::POVOLENE`; prepísané šablóny `prihlasenie`, `dvojfaktor`, `uvod`, `zaklad` a stránky `prihlasenie.php`, `dvojfaktor.php`, `index.php` (28 kľúčov, žiadny pevný text).
- `PHP\testy\test_texty.php`: **22 OK, 0 chýb** (texty z DB, escapovanie parametrov, `{cas}` sa nedosádza dvakrát, chýbajúci kľúč do logu, záložné vety bez DB, všetky použité kľúče existujú v tabuľke, v šablónach nezostal pevný text).
- Vykreslenie úvodu (skúška šablóny s ukážkovými údajmi): všetkých 12 kontrolovaných viet zhodných s pôvodným výstupom. Skutočný server: stránka prihlásenia (curl aj prehliadač) zobrazuje texty z tabuľky, chyba overenia formulára (HTTP 400) hlási „Požiadavku sa nepodarilo overiť…". Prihlásenie s heslom a 2FA som tentoraz netestoval (bez testovacieho účtu), pokrytý je len výstup.
- Regresia: `test_prihlasenie_db` 49/49, `test_015_texty_obsah` 22/22, `test_014_texty` 68/68. Server (PID 50168) zastavený, port 8081 zatvorený, DB bez zmeny (1 používateľ).
- Pravidlá pre programovanie zapísané do `MD\HRAME_STOLOVE_HRY_pravidla_programovania.md`; prehľad objektov doplnený o SQL 013–015 a triedu `Texty`.

## 22. 12. 2026, ~17:50 (AFCSEF-PC) – prihlásenie s heslom a 2FA cez skutočný lokálny server, trvalý testovací účet
- **Trvalý testovací účet `t_test_2fa` (id 190, e-mail t_test_2fa@test.invalid, rola bez práv, 2FA zapnuté)** vytvorený na Martinov pokyn („nemaž ho, používaj na testy, na konci projektu zmaž"). **NA KONCI PROJEKTU ZMAZAŤ** (pred tým záloha DB). Heslo a 2FA tajomstvo sú len v scratchpade, nie v súboroch projektu.
- Záloha DB pred vytvorením: SQL_DB (`zaloha_..._pred_trvalym_testovacim_uctom.sql`).
- 15/15 OK: texty prihlásenia z tabuľky, prihlásenie heslom, úvod (prvé prihlásenie, upozornenie 2FA, menu, päta, titulok), zapnutie 2FA (kľúč, 10 záložných kódov), odhlásenie, prihlásenie + stránka kódu s textami z tabuľky, zlý kód → chyba z tabuľky, správny kód → úvod (čas posledného prihlásenia, bez upozornenia), záložný kód funguje, ten istý druhýkrát odmietnutý, chýbajúci CSRF → HTTP 400 s textom z tabuľky. Server zastavený.

## 22. 12. 2026, ~18:30 (AFCSEF-PC) – SQL 015a zjednotenie textov (Martin „Spust")
- Záloha DB pred spustením (SQL_DB). Zmazané 4 duplicitné riadky (`uvod.titulok`, `zoznam.titulok`, `uvod.odkaz_2fa`, `email.novy_odkaz.predmet`), `email.registracia.predmet` premenovaný na `email.overenie_emailu.predmet`. Textov **92** (v predošlej správe som omylom uviedol 93, správne je 96 − 4 = 92). Znenie sa nezmenilo.
- PHP použité kľúče: úvod → `jadro.menu.uvod`, zoznam → `jadro.menu.pouzivatelia`, odkaz 2FA → `nastavenie_2fa.tlacidlo`.
- `test_texty.php` 28/28 (nová kontrola: žiadne dva kľúče s rovnakým textom), `test_015_texty_obsah.php` 22/22 po úprave očakávaní (92 textov, 5 e-mailových), `test_014_texty` 68/68, `test_prihlasenie_db` 49/49.

## 22. 12. 2026, ~19:15 (AFCSEF-PC) – SQL 016 roly a matica práv (Martin „Ok spust"; odpovede 1 áno, 2 áno, 3 áno, 4 nepremenovať `spravovat`)
- Záloha DB pred spustením (SQL_DB). Spustený `SQL\016_role_matica.sql` (kópia návrhu `016_navrh_role_matica.sql`).
- Nový test `SQL\testy\test_016_roly.php`: **61 OK, 0 chýb** (zaradenie 12 práv, admin má všetko vrátane `hry.*`, zákaz na úrovni používateľa sa na admina nevzťahuje, nové právo/modul hneď pre admina, vypnutý modul/právo aj pre admina nie, `sp_admin_dopln_prava`, zoznam a matica (admin zamknutá), pridanie/zmena/aktivácia/deaktivácia/zmazanie roly, uloženie práv s 2FA, ochrana role admin a systémových, použitá rola sa nezmaže, sebazamknutie, konflikt verzie, audit, ROLLBACK). Poznámka: krok TOTP musí byť v okne ±1 a väčší ako posledný, preto test pred každým použitím nuluje posledný krok konajúcich.
- Úprava očakávaní (admin má teraz 12 práv): `test_prihlasenie_db` 49/49, `test_procedury` OK. Regresia: `test_texty` 28/28, 014 68/68, 015 22/22, 011 51/51, 012 52/52, dvojfaktor_nastavenie 15/15.

## 22. 12. 2026, ~20:00 (AFCSEF-PC) – SQL 017 texty rolí (Martin „spust") a stránky číselníka rolí a matice práv
- Záloha DB pred spustením (SQL_DB). `SQL\017_texty_roly.sql`: vložených 41 textov, v tabuľke `texty` je 133 (jadro 23, pouzivatelia 110); `MD\HRAME_STOLOVE_HRY_texty_kluce.md` doplnený. `test_015_texty_obsah` upravený na 133: 22/22. `test_texty` 28/28 (žiadne dva kľúče s rovnakým textom).
- Nové PHP: `Hlaska`, `Cerstve2fa`, `Role`; šablóny `role_zoznam`, `role_formular`, `matica`; stránky `pouzivatelia/role.php`, `rola.php`, `rola_prava.php`; menu „Roly"; `Sablona` dopočíta `moze_zobrazit`; 7 procedúr pridaných do `Db::POVOLENE`; CSS (hláška, tlačidlo, bublina cez `<details>`, matica).
- **Skúška na skutočnom lokálnom serveri (testovací účet t_test_2fa, dočasne mu boli pridané priame práva `pouzivatelia.zobrazit` a `spravovat`, po teste odobraté):** 20/20 OK – zoznam rolí, formulár s bublinou, zlý kód roly, pridanie, detail, konflikt verzie, zmena názvu, matica (stĺpce, moduly, checkboxy), uloženie s chybným a so správnym kódom 2FA, zamknutá matica admina (všetko disabled, bez tlačidla Uložiť), deaktivácia a zmazanie s 2FA, admin bez ponuky deaktivácie/zmazania. Testovacia rola zmazaná, v DB 2 roly, 2 používatelia, 0 priamych práv.
- `test_016_roly` 61/61 (audit zmazania sa počíta relatívne, lebo reálny audit zostáva), `test_prihlasenie_db` 49/49, `test_014` 68/68.

## 22. 12. 2026, ~20:45 (AFCSEF-PC) – matica práv na mobile po moduloch (Martin „Ano")
- Šablóna `matica.php` má pri bunkách `data-akcia` a triedu `prazdne`; CSS do 40 rem zobrazí každý modul ako kartu s nadpismi akcií, prázdne bunky skryté. Skúška: vykreslená stránka matice (testovací účet, dočasne pridané a po teste odobraté práva) – štruktúra OK, snímka `D:\CLAUDE\DOWNLOAD\HSH_roly_matica_admin_mobil.png`. `test_texty` 28/28. Poznámka: Edge headless má minimálnu šírku okna väčšiu ako 390 px, snímka je orientačná.

## 22. 12. 2026, ~21:30 (AFCSEF-PC) – SQL 017b zmena roly používateľovi (Martin „spusti")
- Záloha DB pred spustením (SQL_DB). Spustený `SQL\017b_zmena_roly.sql`: `sp_pouzivatelia_role_vymen`, `sp_pouzivatelia_role_zoznam`, rozšírený `sp_pouzivatelia_efektivne_prava` (nové stĺpce `komponent_nazov`, `nazov`, `akcia`), 16 textov (149 spolu).
- Nový test `SQL\testy\test_017b_zmena_roly.php`: **26 OK, 0 chýb** (2FA, prístup, vlastná zmena, posledný správca, priradenia, neaktívna rola, kód 2FA sa spotrebuje len pri úspechu, zmena platí hneď, audit, ROLLBACK).
- Test zjednotenia textov hlási **1 chybu** (`test_texty`): `detail.rola_nova` = `role.formular_nova` („Nová rola“). Oprava je navrhnutá v `SQL\017c_navrh_oprava_texty_detail.sql` a čaká na Martinovo schválenie; do tej doby ostáva test červený. `test_015_texty_obsah` upravený na 149 textov, e-mail `zmena_roly` je bez `{odkaz}`.
- Nové PHP (zatiaľ netestované v prehliadači, čaká na 017c): `pouzivatelia/detail.php` + šablóna `detail`, trieda `OznamenieRoly`, odkaz z `zoznam` na detail.

## 22. 12. 2026, ~21:55 (AFCSEF-PC) – SQL 017c oprava textov a stránka detailu používateľa (Martin „spusti")
- Záloha DB pred spustením. `SQL\017c_oprava_texty_detail.sql`: zmazaný duplicitný `detail.rola_nova`, vložené `detail.rola_povodna`, `detail.opravnenia_nadpis`; v tabuľke `texty` je **150** textov (jadro 23, pouzivatelia 127). `MD\..._texty_kluce.md` zosúladený. `test_texty` 28/28, `test_015_texty_obsah` 22/22, `test_017b_zmena_roly` 26/26.
- **Skúška detailu na skutočnom lokálnom serveri: 11/11 OK** – odkaz zo zoznamu, údaje a roly, výber novej roly (bez už priradenej), dialóg Áno/Nie bez predvolenej voľby, zlý kód 2FA (chyba z tabuľky, rola nezmenená), rovnaká stará a nová rola, bez odpovede Áno/Nie sa nič nevykoná, zmena s 2FA a oznámením, hláška, e-mail v lokálnom logu (predmet, nová rola, bez odkazov a hesiel), zamietnutie vlastnej roly.
- Na skúšku som vytvoril ďalší dočasný cieľový účet `t_test_ciel` a skúšobnú rolu; po teste oba **zmazané** (v DB 2 roly, 2 používatelia, 0 priamych práv). Testovaciemu účtu `t_test_2fa` boli práva dočasne pridané a odobraté. Poznámka: rola bez práv posiela v e-maile prázdny zoznam oprávnení (zatiaľ bez textu „žiadne oprávnenia“).

## 22. 12. 2026, ~22:05 (AFCSEF-PC) – SQL 017d text bez opravneni (Martin spusti)
- Zaloha DB pred spustenim. Pridany detail.ziadne_opravnenia; 151 textov. Pouzity v e-maile o zmene roly a v detaile. test_texty 28/28, test_015 22/22, test_017b 26/26.

## 22. 12. 2026 (AFCSEF-PC) – oprava: zmeny rolí bežia v transakcii; návrh 018
- NÁJDENÁ CHYBA (moja): stránky volali meniace procedúry rolí bez transakcie, takže zámky nedržali a pri výpadku uprostred mohla zmena ostať polovičná. Oprava `Db::zmena()` (detail, rola, rola_prava). Zamietnutie a zlý kód 2FA ostávajú v audite.
- Overené: zamietnutá zmena zapíše 1 riadok auditu; test_texty 28/28, test_prihlasenie_db 49/49, test_016 61/61, test_017b 26/26. Úspešná zmena cez `Db::zmena` v prehliadači sa ešte len otestuje (spolu s 018).
- Návrh `SQL\018_navrh_pozvanky.sql`: vkladané dáta overené v transakcii s ROLLBACK (2 nastavenia, 30 textov, bez duplicít); procedúry ešte neboli spustené.

## 22. 12. 2026 (AFCSEF-PC) – SQL 018 pozvánky (Martin „spust“), stránky pozvánok, registrácie a overenia
- Záloha DB pred spustením. `SQL\018_pozvanky.sql`: 4 procedúry, 2 nastavenia, 30 textov (spolu 181). `test_018_pozvanky.php` 29/29; všetky staršie testy prešli po úprave počtov (012: 52, 015: 22).
- Skúška cez lokálny web: 29/29 (pozvánka, zrušenie, registrácia, jednorazovosť, overenie až kliknutím, starý odkaz neplatí, rovnaká odpoveď pre neznámu adresu, CSRF, 403 bez práva, stav Prijatá, pridanie a zmazanie roly s 2FA cez `Db::zmena`).
- Skúšobný účet `t_test_reg`, 2 pozvánky a dočasné práva účtu `t_test_2fa` po teste zmazané (2 používatelia, 2 roly, 0 pozvánok). Audit a záznamy pokusov ostali.
- Kontrola vstupu `Vstup` na všetkých stránkach (poškodené UTF-8, nulový znak, hlboko vnorené polia = 400) a najkratšie heslo 15 znakov v PHP.
- Návrh `SQL\019_navrh_politika_hesiel_registracia.sql`: vkladané dáta overené s ROLLBACK, procedúry a ALTER ešte neboli spustené.

## 22. 12. 2026 (AFCSEF-PC) – SQL 019 politika hesiel a registračný formulár (Martin „spust“)
- Záloha DB pred spustením. 188 textov, 13 nastavení, stĺpec `pouzivatelia.dvojfaktor_ziadany`, `sp_heslo_politika`, `sp_pozvanky_prijmi` s voľbou 2FA. Všetky testy databázy a PHP prešli (012: 52, 015: 22, texty 28; staré očakávania upravené na 15 znakov a 13 nastavení).
- Lokálny web 7/7: 14 znakov odmietnutých, uniknuté heslo odmietnuté (skutočný dopyt na službu, asi 1 s), heslo s diakritikou a medzerou prijaté, po prihlásení nastavenie 2FA.
- Prehliadač: 200 vygenerovaných hesiel bolo rôznych, 24 znakov, obe polia zhodné, pred odoslaním sa heslo skryje, na šírke 375 px nič nepretŕča.
- Skúšobný účet, pozvánka a dočasné práva zmazané. Lokálne PHP nemá `intl`, takže zjednotenie Unicode (NFC) nie je vyskúšané; na hostingu treba `intl` overiť. Bez dostupnej služby sa kontrola únikov preskočí a zapíše do logu (výpadok nebol skúšaný).
- Návrh `SQL\020_navrh_kontrola_mena_a_emailu.sql` čaká na schválenie.

## 22. 12. 2026 (AFCSEF-PC) – SQL 020 kontrola existujúceho mena a e-mailu (Martin „spust“)
- Záloha DB pred spustením. `sp_registracia_over`, upravená `sp_pozvanky_vytvor`, 3 texty (spolu 191). `test_020_registracia_over.php` 12/12, všetky ostatné testy prešli.
- Lokálny web 4/4: presná hláška pri pozvánke, obsadené meno (ostatné údaje ostanú, heslo nie), bez platnej pozvánky sa nič neprezradí, voľné meno sa zaregistruje. Skúšobné dáta zmazané.
- Návrh `SQL\021_navrh_texty_hesla.sql` (10 textov) overený s ROLLBACK, čaká na schválenie.

## 22. 12. 2026 (AFCSEF-PC) – SQL 021, zabudnuté heslo a zmena hesla (Martin „ano“)
- 10 textov (spolu 201). Stránky `zabudnute_heslo.php`, `reset_hesla.php`, `zmena_hesla.php`, spoločný formulár `nove_heslo.php`. Lokálny web 21/21: neutrálna odpoveď, politika a uniknuté heslá, jednorazový odkaz, odhlásenie ostatných zariadení, upozornenie e-mailom, po 5 zlých pokusoch sa heslo ďalej neskúša.
- **Nález v zálohách:** skript `db.php zaloha` ukladal len tabuľky, nie procedúry, funkcie a triggery. Opravené, úplná záloha `*_uplna_po_021.sql` má 63 objektov. Obnova zo zálohy sa neskúšala (nie je kam).
- Test `test_procedury` hlásil chybu, lebo rátal aj záznam auditu zo skúšky cez web; opravený test ráta len svoj účet. Kód ani databáza chybu nemali.
- `Nastavenie2fa` volá zapnutie 2FA cez `Db::zmena()` (transakcia).
- Návrh `SQL\022_navrh_profil.sql`: overené len vloženie textov s ROLLBACK, procedúry sa dajú otestovať až po spustení.

## 22. 12. 2026 (AFCSEF-PC) – SQL 022, overenie podľa roly a Môj profil (Martin „spust“)
- Úplná záloha `*_uplna_pred_022.sql` (63 objektov). Spustenie sa prerušilo pri tretom príkaze: server pri `ALTER` poslal hlásenie priebehu, ktoré PDO berie ako chybu. Obmedzenie sa pritom vytvorilo; zvyšné nezmenené príkazy dobehli. `db.php` teraz hlásenia vypína (`progress_report_time=0`).
- Nový `test_022_overenie_roly_profil.php` 39/39. Staršie testy upravené na pravidlo „správca má práva len s 2FA“; všetky prešli. V `test_018` sa 1 kontrola preskakuje, kým žiadny správca nemá 2FA.
- Lokálny web 26/26: rola vyžadujúca 2FA, čakajúca rola a jej zrušenie, výzva s odložením, profil (meno, e-mail), zapnutie dokončí výmenu, povinné 2FA sa nedá vypnúť, vypnutie záložným kódom, správca bez 2FA má len nastavenie a odhlásenie. Skúšobné dáta zmazané.
- Kontrola textov v kóde: okrem povolených záložných viet žiadne.
- `spusti_lokalny_web.cmd`: overené, že prihlasovacia stránka odpovedá 200.
- Návrh `SQL\023_navrh_sprievodca_2fa.sql` (8 textov) overený s ROLLBACK, čaká na schválenie.

- SQL 023 doplnený o návod na inštaláciu (spolu 17 textov), overený s ROLLBACK. Štyri odkazy do obchodov overené: App Store čítaním stránky, Google Play v prehliadači (názov aj vydavateľ sedia).

## 22. 12. 2026 (AFCSEF-PC) – SQL 023 a sprievodca 2FA (Martin „spust“)
- Úplná záloha `*_uplna_pred_023.sql` (68 objektov), 17 textov (spolu 241).
- Sprievodca: 1. aplikácia a odkazy do obchodov, 2. pridanie účtu kľúčom, 3. overenie kódu, 4. záložné kódy s potvrdením. Odkaz sa zobrazí len na play.google.com a apps.apple.com.
- Lokálny web 31/31 vrátane krokov sprievodcu, všetky testy DB a PHP prešli, skúšobné dáta zmazané. Vzhľad na mobile nebol kontrolovaný v prehliadači, odkazy sa v teste neotvárali.

## 22. 12. 2026 (AFCSEF-PC) – QR kód pre 2FA (Martin „Ano“)
- `src/jadro/QrKod.php`: vlastný generátor (SVG na serveri, bez cudzej služby). `test_qr.php` 116/116: spätné prečítanie vlastnou čítačkou pre verzie 1–13 a kontrola Reed-Solomon.
- Overenie nezávislou knižnicou v prehliadači nebolo vykonané (automatický režim ho zablokoval). **Naskenovanie telefónom zatiaľ neoverené.**
- Návrh `SQL\024_navrh_qr_kod.sql` (3 texty) overený s ROLLBACK, čaká na schválenie; po ňom sa QR pridá do 2. kroku sprievodcu.

## 22. 12. 2026 (AFCSEF-PC) – SQL 024 a QR v sprievodcovi (Martin „Spust“)
- Úplná záloha `*_uplna_pred_024.sql` (68 objektov), 3 texty (spolu 244).
- QR kód v 2. kroku sprievodcu, ručné zadanie ostáva. Lokálny web 32/32 (QR na stránke zodpovedá adrese účtu), všetky testy DB a PHP prešli, skúšobné dáta zmazané.
- Neoverené: naskenovanie telefónom a vzhľad v prehliadači.

- QR kód naskenovaný telefónom: Martin potvrdil "funguje" (22. 12. 2026). Vzhľad v prehliadači na mobile ostáva neoverený.

## 22. 12. 2026 (AFCSEF-PC) – hlásenie "nedá sa editovať samotná rola"
- Skúška s dočasným správcom s 2FA: úprava názvu a popisu aj uloženie práv skúšobnej roly fungujú. Rola Používateľ má všetky polia aktívne. Rola Administrátor má upraviteľný názov a popis; práva sú zámerne sivé a druhé overenie, deaktivácia a zmazanie sa neponúkajú. V zázname zmien nie je od Martina žiadny neúspešný pokus o úpravu roly. Skúšobné dáta zmazané, kód ani DB sa nemenili.

## 22. 12. 2026 (AFCSEF-PC) – SQL 025, stĺpec "Aktívna" v zozname rolí (Martin "spust")
- Úplná záloha `*_uplna_pred_025.sql`, 1 text (spolu 245). Testy textov a skúška zoznamu rolí cez lokálny web prešli, skúšobné dáta zmazané.

## 22. 12. 2026 (AFCSEF-PC) – dve tlačidlá v zozname rolí (pripomienka Martina)
- "Upraviť" a "Práva roly" sú dve samostatné tlačidlá pod sebou, bez zalamovania textu. Lokálny web 4/4, snímky šírky PC a mobilu (Edge, statická kópia stránky) skontrolované. Na mobile sa široká tabuľka posúva do strany.
- Iný zoznam s viacerými akciami v riadku nie je. Bez zmeny DB.

## 22. 12. 2026 (AFCSEF-PC) – tabuľky bez posúvania do strany
- Stránky so zoznamom majú šírku do 90rem; pod 68rem sa zoznam rolí, používateľov a pozvánok zmení na karty. Bez zmeny DB, bez nových textov.
- Merané v Edge na statických kópiách stránok pri šírkach 1920, 1366, 1100, 1024, 800 a 390: zoznam rolí, používateľov (aj s dlhým e-mailom), pozvánok a práva roly bez vodorovného presahu. Lokálny web 4/4.

## 22. 12. 2026 (AFCSEF-PC) – skúšky rolí, limitov, vstupov a súbehu (Martin "ano")
- Úplná záloha `*_uplna_pred_skuskami_roli.sql` pred skúškou so skutočne uloženými účtami.
- Roly a kombinácie: `test_roly_kombinacie.php` 22/22 (ROLLBACK). Cez web 14 skúšobných účtov a 6 rolí: 98/100; obe odchýlky boli chybné očakávanie testu (právo "spravovať" smie pozvánky vidieť a rušiť, nie vytvárať, čo sedí s procedúrou). Účty a roly zmazané, počty tabuliek pred = po.
- `test_limity_platnost.php` 15/15 (ROLLBACK): obnova hesla 3 za hodinu, vypršanie odkazov a pozvánok, denný limit pozvánok, zapamätané zariadenie, limit adresy.
- Web, útoky a vstupy 35/35: SQL a skript vo vstupoch, cudzí formulár, pokazené id, prístup bez práv, hlavičky, cookie, dvojité odoslanie, vypršanie relácie (20 min, 8 h), odhlásenie.
- `soubeh_2026-12-22.php` 4/4: dve súčasné úpravy roly, prijatie pozvánky, ten istý kód 2FA, rovnaká nová rola. Dočasné dáta zmazané.
- V zázname zmien ostali záznamy zo skúšok.
- **Zistenia (neopravené, potrebujú zmenu DB):**
  1. Kto má právo "Spravovať používateľov" a nie je správca, môže svojej roli pridať všetky práva a inému účtu prideliť rolu Administrátor. (Dnes takú rolu nemá nikto okrem správcu.)
  2. Ak sa čakajúca rola medzitým deaktivuje, po zapnutí 2FA nahradí pôvodnú a používateľ ostane bez práv.
  3. Web nevie priradiť druhú rolu, len vymeniť existujúcu (databáza viac rolí podporuje).
  - Drobnosť: priame práva používateľa (web ich neponúka) nepodliehajú požiadavke 2FA z roly.
- **Neurobené:** obnova zo zálohy DB (chýba skúšobná databáza), skúšky na hostingu.
- Ručné skúšky: `HRAME_STOLOVE_HRY_skusky_rucne.md`.

## 23. 12. 2026 00:45 (AFCSEF-PC) – SQL 026 a opakované skúšky
- Úplná záloha pred 026, potom spustené (Martin "Ano").
- Všetky test_*.php prešli; roly a kombinácie 39/39 (nové kontroly hraníc nesprávcu a deaktivovanej čakajúcej roly). Testy 016, 017b, 022 upravené na nové pravidlá.
- Súbeh 4/4. Web: roly a kombinácie 100/100 (účty a roly zmazané), hranice nesprávcu 4/4, útoky 35/35.
- web_022 a web_role po 026 neoverené (skúšobný účet nie je správca), rieši sa.
- Dodatok: web_022 32/32 a web_role 4/4 (s dočasnou rolou správcu pre t_test_2fa, po skúške zmazanou). Všetky skúšky po 026 prešli. Predchádzajúce zlyhania boli kódovaním skúšobných skriptov.

## 23. 12. 2026 (AFCSEF-PC) – po SQL 027
- Všetky test_*.php prešli (roly a kombinácie 40/40, pribudla kontrola, že jadro sa nedá vypnúť), súbeh 4/4.
- Web: web_022 32/32, útoky 35/35, roly a kombinácie 100/100, hranice nesprávcu 4/4, web_role 4/4 na druhý pokus (prvý beh 2/4: nevytvorila sa skúšobná rola, príčina nezistená).
- Skúšobné dáta zmazané.

## 23. 12. 2026 (AFCSEF-PC) – po SQL 028 a Správe modulov
- Všetky test_*.php prešli (test_015: 257 textov), nový `test_moduly_stranky.php` 20/20.
- Web po úprave ponuky: web_022 32/32, roly a kombinácie 100/100, skúšobné dáta zmazané.
- Vzhľad Správy modulov na PC a 390 px; karty na úzkom telefóne opravené (platí pre všetky zoznamy).
- **Neoverené cez web:** odoslanie zmeny nastavenia (mimo rozsah, zlý kód, konflikt, úspešná zmena). Antivírus zablokoval skúšobný skript ako škodlivý; blokovanie sa neobchádzalo. Pravidlá overuje test_012 priamo v databáze.

## 23. 12. 2026 (AFCSEF-PC) – po SQL 029
- Všetky test_*.php prešli (test_015: 272 textov, test_moduly_stranky 24/24 vrátane skloňovania).

## 23. 12. 2026 13:24 (AFCSEF-PC) – záloha a obnova
- Obnova 0 rozdielov, 19/19 súborov skúšok nad obnovenou kópiou bez chyby.

## 23. 12. 2026 (AFCSEF-PC) – nový dizajn (SQL 030)
- test_*.php všetko bez chyby (test_015: 273 textov); web_022 32/32, web_komb 100/100, web_utoky 35/35, web_role 4/4, web_026 4/4, web_dizajn 6/6; skúšobné dáta zmazané.
- Vzhľad overený v Edge: PC 1366 px a telefón 390 px (hlavná stránka, menu, zoznam, matica práv s prepínačmi).

## 23. 12. 2026 (AFCSEF-PC) – oddelené bloky a vizuálna kontrola
- test_*.php bez chyby; web_022 32/32, web_komb 100/100, web_utoky 35/35, web_role 4/4, web_dizajn 25/25 stránok; skúšobné dáta zmazané.
- `PHP\testy\web\meranie_vzhladu.ps1` (po web_dizajn.ps1): každá stránka na šírkach 320–1920 px, s otvoreným menu a s dlhými textami; 600 meraní, 0 presahov a orezaní.
- Opravené: nápoveda „?“ rozbíjala riadok s poľom; dlhé meno, e-mail alebo popis preťahoval blok a menu; zoznam rolí sa na užšej obrazovke lámal po písmenách (pod 1280 px sú teraz karty).

## 23. 12. 2026 (AFCSEF-PC) – zvýraznenie a farba webu (SQL 031)
- test_*.php bez chyby (279 textov, admin 13 práv); web_022 32/32, web_komb 100/100, web_utoky 35/35, web_role 4/4, web_026 4/4.
- web_dizajn 34/34 vrátane stránky Vzhľad: neprihlásený, príliš svetlá a neplatná farba, zlý CSRF, stará verzia, uloženie, návrat na pôvodnú.
- meranie_vzhladu: 624 meraní, 0 nálezov; snímky PC (zvýraznenia simulované triedou) a telefón. Skutočný pohyb myšou a ťuknutie treba pozrieť ručne.

## 23. 12. 2026 (AFCSEF-PC) – nastavenia vzhľadu (SQL 032, 033)
- web_dizajn 49/49 (vzhľad webu, logo, osobný vzhľad, odmietnuté vstupy); meranie_vzhladu 0 nálezov; všetky test_*.php bez chyby (321 textov).
- Logo: prijíma sa len PNG; web ho poskladá nanovo z obrazových častí (GD v miestnom PHP nie je).

## 23. 12. 2026 – e-mail správcom, záložný e-mail (SQL 034), karty modulov
- SQL test_034_email 19/19; web_034 22/22; web_022, komb, utoky, role, 026, dizajn bez chyby; meranie_vzhladu 630 meraní, 0 nálezov; všetky test_*.php bez chyby (338 textov, admin 15 práv).

## 23. 12. 2026 – úprava priamo v riadku
Všetky testy PHP a SQL bez chýb; web: dizajn 54/54, e-mail 24/24 (nové: zmena hesla v profile), prihlásenie 32/32, kombinácie 100/100, útoky 35/35, role 4/4, moduly 4/4. Meranie vzhľadu 630 meraní, 0 nálezov (meranie už neráta obsah zatvorených `<details>`). Skript v prehliadači: ✕ aj Esc zavrú riadok a vrátia hodnotu aj náhľad.

## 23. 12. 2026 (noc) – heslá, oprávnenia, bubliny, obrazovka Texty a bubliny
- PHP a SQL skúšky bez chyby; nový web_039 (obrazovka textov) 16/16; meranie vzhľadu 612 meraní, 0 nálezov.

## 23. 12. 2026 – simulácia roly (SQL 041)
- web_041 19/19; PHP a SQL testy bez chýb; audit v zálohe po 041 obsahuje značku simulácie.

## 24. 12. 2026 – po SQL 044 a 045
- SQL skúšky test_*.php a súbeh: prešli (test_015: 420 textov).
- Web: nové web_044 (pozvánka, šípky) 9/9, web_045 (stránkovanie, ikonky rolí, dvojité odoslanie, 150 náhodných požiadaviek s nezmyselnými vstupmi, rovnaký vzhľad na stránkach) 27/27.
- Meranie vzhľadu: 702 meraní (320–1920 px, aj dlhé texty), bez nálezu; snímky PC a telefón skontrolované.
- Pri skúškach našlo a opravené: skúška web_039 nechala názov webu „Skusobny nazov 039“ (vrátený na „Hráme stolové hry“); zoznam rolí a lišta stránkovania presahovali.


## 24. 12. 2026 – ručné skúšky a celá sada po SQL 054–058 (PC AFCSEF-PC)
- Martin: ručné skúšky v poriadku („overenia z mojej strany ok“, 11:31; zmeny po tomto čase ručne neskúšal).
- PHP a SQL skúšky: všetky bez chyby okrem známej v test_011 („tabuľka tokenov prázdna“, v DB sú skutočné tokeny). test_012 našiel chybu zo SQL 054 (kód z aplikácie sa spotreboval pred overením údajov; neúspešná zmena telefónu nulovala posledný použitý kód) – opravené SQL 057. Zastarané očakávania (nové právo, texty, tretí účet, zapamätané zariadenie správcu) upravené.
- Web: dizajn 56/56, 039 16/16, 041 20/20, 044 16/16, 045 27/27, 022 32/32, 034 24/24, kombinácie 100/100, útoky 35/35, role 4/4, 048 8/8, 054 21/21, 026 4/4.
- Meranie vzhľadu 936 meraní (320–1920 px), 0 nálezov; po SQL 058 stránka hesla 18 meraní, 0 nálezov.
## Modul Stolové hry (24. 12.)
| Skúška | Výsledok |
|---|---|
| `SQL\testy\test_059_stolove_hry.php` (práva, stavy, procedúry) | 57/57 |
| Web `web_stolove_hry.ps1` (editor, zoznam, schvaľovanie, zmazanie, oprávnenia, XSS, javascript adresa) | 27/27 |
| Vzhľad modulu, 320–1920 px | 240 meraní bez nálezu |
| `test_015_texty_obsah.php` (553 textov) | 22/22 |

- Počas práce chyba v `Sablona::presmeruj` (znak # ako oddeľovač výrazu) pokazila presmerovania; opravená hneď po skúške.

- Po 064/065: `test_059` 58/58, `test_015` 22/22 (570 textov), `test_texty` 28/28, web modulu 29/29, `web_022` 32/32, `web_dizajn` 56/56, `web_034` 24/24, vzhľad 744 a 240 meraní bez nálezu. V predchádzajúcej celej sade prešlo všetko okrem 2 skúšok `web_045` (jedna čakala stránku bez modulov, druhá jednorazová chyba spojenia s databázou); po úprave 27/27.
- Po 066–068: `test_059` 69/69, web modulu 34/34, `test_015` 22/22 (588 textov), `test_texty` 28/28, vzhľad 240 meraní bez nálezu.
- Po 069 a 070: test_059 73/73, web modulu 37/37, test_015 22/22 (592 textov), test_texty 28/28, vzhľad 288 meraní bez nálezu.
- Po 071: test_059 75/75, web modulu 40/40, test_015 22/22 (593 textov), test_texty 28/28, vzhľad 312 meraní bez nálezu.

## 25. 12. noc: mazanie, schvaľovanie, súbory
| Skúška (PHP\testy\web) | Výsledok |
|---|---|
| test_editacia.ps1 | 29/29 |
| test_mazanie.ps1 | 18/18 |
| test_galeria.ps1 | 12/12 |
| test_zbierka.ps1 | 22/22 |
Jedno prerušenie spôsobilo krátke zlyhanie pripojenia na databázu (chyba 500), po opakovaní prešlo.
