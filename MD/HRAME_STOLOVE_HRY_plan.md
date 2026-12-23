<!-- Aktualizované: 21. 12. 2026, 23:40 · PC: AFCSEF-PC -->
# HRAME_STOLOVE_HRY – plán a dohody (PHP 8.4 + MariaDB)

> Bez hesiel a prihlasovacích údajov. Prístupy sú v `HRAME_STOLOVE_HRY_pristupy.md` a v `D:\.env` (nikdy do kódu ani na server).

## 0. Hlavný princíp (Martin, 21. 12. 2026)
**Bezpečnosť je na prvom mieste**, pred pohodlím, rýchlosťou aj rozsahom funkcií. Pri každom rozhodnutí sa volí bezpečnejšia možnosť; pri konflikte s funkciou to Martinovi výslovne povedať.

## 1. Postup
1. Návrh a schvaľovanie databázy po jednej tabuľke / procedúre (hotové pre prvé tabuľky).
2. Lokálna kópia na PC v `PHP\` (a `SUBORY\` podľa potreby): HTML5 kostra, prihlásenie, odhlásenie, pozvánky, správa používateľov, roly a práva.
3. Lokálny test s prenosným PHP (`D:\CLAUDE\NASTROJE\php`).
4. Po lokálnom teste a schválení nahratie cez FTPS do `/public_html/HRAME_STOLOVE_HRY/`, test.
5. Po teste odkaz na novú stránku do `index.html` v `/public_html/` (najprv záloha a ukážka zmeny).
- Web je nový, starý web sa bude prenášať postupne neskôr.

## 2. Konvencie
- Názvy tabuliek a stĺpcov slovensky, bez diakritiky, v správnej slovenčine (bez čechizmov; pri pochybnosti sa opýtať); výnimka: `id`.
- Hlavná tabuľka: `id` = id záznamu. Číselník k nej: vlastné `id` a `id_<hlavná tabuľka>` ako zrejmá referencia (napr. `id_pouzivatelia`).
- Pri každom návrhu stĺpca uvádzať dátový typ, povinnosť (NOT NULL/NULL), unikátnosť a predvolenú hodnotu.
- Všetko po jednej tabuľke / procedúre so schválením Martina. Do DB sa nič nezapisuje a SQL sa nespúšťa bez jeho výslovného povolenia; pred zmenou DB záloha.
- Najnovšie štandardy; aktuálne verzie a odporúčania overovať na webe, nie z pamäte.
- Komponenty: web sa delí na komponenty (moduly). Prvý komponent: `pouzivatelia` (prihlásenie a správa používateľov); priečinok a kód pod týmto názvom, kódy práv napr. `pouzivatelia.spravovat`, `pouzivatelia.pozyvat`. Zoznam ďalších komponentov doplní Martin.

## 3. Architektúra (záväzná)
- **Server generuje stránky (PHP)**, formuláre cez POST, výlučne HTTPS. Bez samostatného API na začiatku.
- **Klient:** len zobrazenie a pomocná kontrola vstupov v JS (QR kód 2FA, zadanie kódu). Nerozhoduje o právach, nie sú v ňom tajomstvá.
- **Server (PHP):** overenie vstupov, prihlásenie a relácie, 2FA, práva a roly, CSRF, limit pokusov, emaily, volanie procedúr, filtrovanie a vyhľadávanie (parametre filtra odovzdá procedúre, klient nefiltruje). Chyby používateľovi všeobecne, detaily do logu.
- **Databáza:** žiadne priame dopyty z PHP. Všetko (INSERT, UPDATE, DELETE aj čítanie) cez uložené procedúry (`CALL`). Čo sa dá, rieši trigger. Aplikačný DB účet neskôr len s právom EXECUTE.
- Spoločné jadro: prihlásenie, práva, DB. Komponenty ako samostatné priečinky / triedy.

## 4. Bezpečnosť (záväzná)
- Výlučne HTTPS (over presmerovanie aj pre priečinok), HSTS.
- Hlavičky: CSP, X-Content-Type-Options, X-Frame-Options / frame-ancestors, Referrer-Policy, Permissions-Policy.
- Cookies Secure, HttpOnly, SameSite; `session_regenerate_id`; CSRF tokeny; výstup vždy escapovať (XSS); `password_hash` (Argon2id alebo bcrypt), `random_bytes`, PDO, `declare(strict_types=1)`.
- Konfigurácia a tajomstvá mimo `public_html` (na serveri `/conf`); `.htaccess` zakáže zobrazenie citlivých súborov.
- Citlivé údaje v DB šifrované (tajomstvo 2FA; kľúč mimo DB). TLS 1.2+.
- Nahrávanie len cez FTPS (explicitné TLS), prijímať iba certifikát `CN=*.dnsserver.eu` od Sectigo (schválil Martin). Obyčajné FTP na nahrávanie nepoužívať.

## 5. Prihlásenie, pozvánky, 2FA
- Registrácia **len na pozvánku emailom**, verejná nebude. Pozvánka sa identifikuje tokenom (v DB len hash).
- 2FA: **TOTP aplikácia (RFC 6238)** so záložnými kódmi (tabuľka `zalozne_kody` neskôr).
- Overenie emailu (`email_overeny_o`); reset zabudnutého hesla cez email riešime neskôr, ale počítame s ním (tabuľka `overovacie_tokeny` neskôr).
- Prihlásenie menom aj emailom (čaká na potvrdenie pri procedúre `vyber_podla_mena`, Martin odpovedal „ano").
- **Ochrana proti hádaniu hesla:** 5 neúspechov = zamknutie na 15 min, každé ďalšie v sérii dvojnásobne (max. 24 h), úspech vynuluje; rovnaká všeobecná hláška pri zlom mene, hesle aj zamknutí; zlé 2FA kódy sa počítajú; limit 20 neúspešných pokusov z jednej IP za 15 min (IP len ako HMAC hash); záznamy po 30 dňoch zmazať; CAPTCHA neskôr.

## 6. Databáza – stav (db: db117221xrodin1)
**Vytvorené 21. 12. 2026 po zálohe** (`SQL\zalohy\zaloha_2026-12-21_pred_001.sql`):
- `pouzivatelia` (14 stĺpcov: id, prihlasovacie_meno, email, email_overeny_o, heslo_hash, zobrazene_meno, aktivny, dvojfaktor_zapnuty, dvojfaktor_tajomstvo, neuspesne_prihlasenia, zamknuty_do, posledne_prihlasenie, vytvorene, upravene)
- `pozvanky` (id, email, meno_pozvaneho, id_pouzivatelia_pozval, id_pouzivatelia_pozvany, token_hash, platne_do, stav, vytvorene)
- `pozvanky_historia` (id, id_pozvanky, udalost, id_pouzivatelia, poznamka, cas); IP sa nezapisuje
- triggery `tr_pozvanky_po_vlozeni`, `tr_pozvanky_po_zmene` (test prešiel, pozri testy)

**Vytvorené 21. 12. 2026 (záloha SQL\zalohy\zaloha_2026-12-21_pred_005_006_004.sql, testy OK):** komponenty, role, prava, role_prava, pouzivatelia_role, pouzivatelia_prava, prihlasovacie_pokusy a všetky procedúry nižšie vrátane sp_pouzivatelia_efektivne_prava, sp_pouzivatelia_deaktivuj a sp_prihlasovacie_pokusy_pocet_ip.`n`n**(pôvodne schválené, teraz už vytvorené):**
- tabuľka `prihlasovacie_pokusy` (`SQL\005_prihlasovacie_pokusy.sql`)
- procedúry (`SQL\004_sp_pouzivatelia.sql`): `sp_pouzivatelia_pridaj`, `sp_pouzivatelia_vyber_podla_id`, `sp_pouzivatelia_vyber_podla_mena`, `sp_pouzivatelia_prihlasenie_zlyhalo`, `sp_pouzivatelia_prihlasenie_ok`, `sp_prihlasovacie_pokusy_vycisti`

`sp_pouzivatelia_deaktivuj` = „zmaž" len ako `aktivny = 0`.

**Ešte nenavrhnuté:** `sp_pouzivatelia_zoznam` (filter, stránkovanie), `sp_pouzivatelia_zmen`, roly a práva, `overovacie_tokeny`, `zalozne_kody`.
- Pri vytvorení procedúr cez PDO: každý `CREATE PROCEDURE` ako jeden príkaz (bez DELIMITER); spúšťač treba upraviť, lebo telá procedúr obsahujú `;`.
- Overiť v teste: `UPDATE` v `prihlasenie_zlyhalo` počíta so zvýšeným počtom (5. neúspech 15 min, 10. 30 min, 15. 60 min).

## 7. Roly a práva (návrh, nezačaté)
- Modifikovateľný model: používateľ má viac rolí, rola viac práv, práva sú dáta (nové právo = nový riadok), individuálne výnimky na používateľa (povoliť/zakázať, zákaz má prednosť), voliteľná platnosť v čase, každé právo patrí komponentu. Procedúra na vyhodnotenie efektívnych práv.
- Tabuľky (po jednej): komponenty, role, prava, role_prava, pouzivatelia_role, výnimky.

## 8. Hosting
- Exoweb, adresár `/public_html/HRAME_STOLOVE_HRY/` má nastavené **PHP 8.4** (v koreni PHP 5.5 – nemeniť). Overené testom 21. 12. 2026: PHP 8.4.29, PDO MySQL dostupné; test súbor zmazaný.
- Lokálne: prenosné PHP 8.4.29 NTS x64 v `D:\CLAUDE\NASTROJE\php` (pdo_mysql, openssl, mbstring), kontrolný súčet overený z `releases.json`. Kód písať pre 8.4, bez funkcií z 8.5+.
- Na serveri už v priečinku sú podpriečinky SQL, SUBORY, PHP (zistené 21. 12. 2026).

## 9. HTML a dizajn
HTML5: `<!DOCTYPE html>`, `lang="sk"`, UTF-8, viewport, sémantické prvky (header, nav, main, footer, form), responzívne CSS (mobile first), bez frameworkov.

## 10. Testovanie (pravidlo)
Pri každom zadaní zahrnúť testovanie, keď treba (po zmene DB, procedúr, PHP, nahratí na server; po nahratí aj kontrola HTTPS a hlavičiek). Výsledky do `MD\HRAME_STOLOVE_HRY_testy.md` (dátum, čas, PC, stručný výsledok, bez hesiel). Test zapisujúci do DB najprv ukázať Martinovi.

## 11. Otvorené body
- Schváliť `pocet_ip` a `deaktivuj`; navrhnúť `zoznam`, `zmen`; vytvoriť schválené procedúry a `prihlasovacie_pokusy` (jedna otázka, záloha, test).
- Roly a práva po tabuľkách, zoznam komponentov od Martina.
- Meno prvého admina a jeho heslo zadá Martin sám pri inštalácii (nebude v súboroch).
- Zapnúť SPF/DKIM pre noreply@, overiť doručenie skúšobného emailu.
- Overiť HTTPS presmerovanie a hlavičky pre priečinok na serveri.



## ZÁVÄZNÝ štandard procedúr (Martin, 21. 12. 2026) – kontrolný zoznam
Pri návrhu každej novej procedúry (aj do budúcna) ukázať Martinovi, ako spĺňa tieto body:
1. **Predvolene zakázané:** procedúra dostane id konajúceho (`p_id_konajuci`) a overí právo cez `fn_ma_pravo`; inak chyba `PRISTUP_ZAMIETNUTY` (rovnaká pre neexistujúceho, neaktívneho aj bez práva). Výnimky (prihlásenie, registrácia z pozvánky) výslovne označiť a zdôvodniť.
2. **Audit zmien:** každá zmena zapíše do `audit_zmien` (kto, čo, kedy, úspech/zamietnutie), len názvy stĺpcov bez hodnôt; nikdy heslá, hashe, tajomstvá.
3. **Jednotné chybové kódy:** `PRISTUP_ZAMIETNUTY`, `POUZIVATEL_NEEXISTUJE`, `NEPLATNA_HODNOTA` a pod.; žiadne interné detaily; PHP ich preloží na všeobecné hlášky.
4. **Prísna validácia:** dĺžky, povolené znaky (napr. meno `[A-Za-z0-9._-]{3,50}`), tvar emailu, rozsahy; zlá hodnota = chyba, nie ticho opravená.
5. **Limity:** výber s limitom riadkov (max. 100 na stranu), stránkovanie, žiadne neobmedzené dopyty.
6. **Žiadne citlivé hodnoty vo výstupe** (hash hesla, tajomstvo 2FA len tam, kde je to nevyhnutné pre prihlásenie), ani v audite či logoch.
7. **Ochrana pred zablokovaním seba** a ďalšie ochrany pri deaktivácii / odobraní práv.
8. **Bez dynamického SQL** zo vstupu; parametre typované.
9. **Test** po vytvorení (aj zamietnutie bez práva, audit, hraničné hodnoty) a uloženie výsledku do `MD\HRAME_STOLOVE_HRY_testy.md`.


## GDPR a deaktivácia (návrh, Martin 21. 12. 2026)
- Právo `pouzivatelia.deaktivovat` (deaktivácia) a `pouzivatelia.gdpr` (anonymizácia, export) sa priradia **len systémovej role admin**, nie všeobecnému `pouzivatelia.spravovat`.
- Procedúry (návrh, `SQL\009_gdpr_procedury.sql`): `sp_pouzivatelia_anonymizuj` (nevratné, vyžaduje potvrdenie, nahradí osobné údaje neutrálnymi hodnotami, zruší 2FA, pozvánky a ich poznámky, zachová audit bez osobných údajov) a `sp_pouzivatelia_export`.
- Postup vybavenia žiadosti: používateľ požiada (email) → admin overí totožnosť → admin vykoná export alebo anonymizáciu → zápis do `audit_zmien` → odpoveď žiadateľovi. Lehoty a podrobnosti podľa právneho posúdenia (mimo nášho rozsahu).
- Retencia (návrh): prihlasovacie pokusy 30 dní (hotové); zvyšok (audit, pozvánky, história, neaktívne účty) ešte rozhodnúť.
- Pozn.: právne posúdenie GDPR je mimo rozsahu tejto práce.

## Stav DB k 22. 12. 2026
Vytvorené a otestované (41 kontrol OK, pozri testy): `audit_zmien`, `fn_ma_pravo`, všetky procedúry podľa štandardu (pridaj, vyber_podla_id, vyber_podla_mena, zoznam, zmen, deaktivuj, efektivne_prava, anonymizuj, export, prihlasenie_zlyhalo, prihlasenie_ok, vycisti, pocet_ip, sp_instalacia_prvy_admin, sp_pozvanky_prijmi), počiatočné dáta (komponent `pouzivatelia`, práva zobrazit/spravovat/pozyvat/deaktivovat/gdpr, roly admin a pouzivatel). Prvý admin zatiaľ **nevytvorený**.
Zostáva: `overovacie_tokeny`, `zalozne_kody`, procedúry pozvánok (vytvorenie, zrušenie, zoznam), zmena hesla, zapnutie 2FA, správa rolí; PHP kostra; bezpečnostné opatrenia z `MD\HRAME_STOLOVE_HRY_bezpecnost.md` po jednom; retencia (audit, pozvánky).

## Fulltextové vyhľadávanie (Martin, 21. 12. 2026)
- Do budúcna počítať s fulltextovým vyhľadávaním pre web (obsah zo starého webu pri migrácii). Pri návrhu tabuliek s obsahom zvážiť FULLTEXT indexy v MariaDB (InnoDB) a vyhľadávanie len cez procedúru: filtrovanie na serveri, kontrola práv, limity (max. riadkov, dĺžka dotazu), escapovanie operátorov, bez úniku údajov. Návrh sa pripraví pri prvej tabuľke s obsahom; nič sa nevytvára bez schválenia.

## Kostra PHP – stav (22. 12. 2026)
- Vytvorená lokálne v `PHP\` (nič nenahraté na server, žiadny odkaz v `index.html`): jadro (konfigurácia, DB len cez zoznam procedúr, relácie, CSRF, hlavičky, šablóny, log), komponent `pouzivatelia` (prihlásenie, TOTP, práva), stránky prihlásenie, 2FA, odhlásenie, úvod, zoznam používateľov, HTML5 šablóny, CSS, `.htaccess`, príklad konfigurácie.
- Martin (22. 12. 2026): nový web sa vyvíja paralelne so starým a **nemá mať žiadnu verejnú URL**. Ak sa niečo nahrá na server, musí byť neprístupné verejnosti (návrh: HTTP Basic autentifikácia v `.htaccess` s heslovým súborom mimo `public_html`, plus HTTPS a `noindex`); najprv schváliť.
- Známe obmedzenia / ďalšie kroky: ochrana TOTP proti opätovnému použitiu (nový stĺpec, najprv návrh), prehashovanie hesla pri prihlásení (procedúra na zmenu hesla zatiaľ nie je), pozvánky a registrácia, nastavenie 2FA, zmena a reset hesla, správa rolí.

## Návrh: overenie e-mailu pri nových používateľoch (22. 12. 2026, len návrh, v DB nič nevytvorené)
**Posúdenie:** Pozvánka s jednorazovým odkazom už preukazuje, že príjemca ovláda schránku, na ktorú sa pozvánka poslala. Pre e-mail zadaný adminom to stačí, ak sa pri registrácii **nedá zmeniť** (pole je len na čítanie a server ho berie z pozvánky, nie z formulára). Samostatné overenie je potrebné:
1. pri **zmene e-mailu** používateľom (nový e-mail sa nepovažuje za overený, kým nepotvrdí odkaz; do overenia platí starý),
2. pri **resete hesla** (odkaz ide na overený e-mail),
3. ak by sa niekedy dovolilo, aby si používateľ pri registrácii e-mail zadal sám (odporúčam nedovoliť).
Odporúčanie: pri pozvánke ponechať overenie cez pozvánku (stĺpec `email_overeny_o` sa nastaví pri prijatí), samostatný token zaviesť pre zmenu e-mailu a reset hesla.

**Tabuľka `overovacie_tokeny`** (návrh stĺpcov):
- `id` BIGINT UNSIGNED, NOT NULL, PK, AUTO_INCREMENT
- `id_pouzivatelia` BIGINT UNSIGNED, NOT NULL, cudzí kľúč, index
- `ucel` ENUM('zmena_emailu','reset_hesla'), NOT NULL
- `email` VARCHAR(190), NULL (nový e-mail pri zmene; pri resete NULL)
- `token_hash` CHAR(64), NOT NULL, UNIQUE (HMAC-SHA-256 náhodného 32-bajtového tokenu; samotný token sa ukladá len do e-mailu)
- `platne_do` DATETIME, NOT NULL (30 min pri resete, 24 h pri zmene e-mailu)
- `pouzity_o` DATETIME, NULL (jednorazovosť)
- `vytvorene` DATETIME, NOT NULL, default CURRENT_TIMESTAMP
Pri vytvorení nového tokenu rovnakého účelu sa starý neplatný. Limit: najviac 3 tokeny za hodinu na používateľa a na IP.

**Procedúry (návrh, podľa štandardného kontrolného zoznamu):** `sp_overovacie_tokeny_vytvor` (p_id_konajuci, ucel, email, hash, platnosť), `sp_overovacie_tokeny_over` (hash; atomicky overí platnosť a jednorazovosť, pri zmene e-mailu nastaví `pouzivatelia.email` a `email_overeny_o`, zapíše audit), `sp_overovacie_tokeny_vycisti` (staré záznamy). Odpoveď na žiadosť o reset je vždy rovnaká, aby sa nedalo zisťovať, ktoré e-maily existujú.

**Predpoklad:** odosielanie e-mailov (SPF, DKIM, DMARC pre noreply@rodina-ml.com) musí byť otestované skôr, než sa to nasadí.

## Úprava návrhu: overenie e-mailu aj pri registrácii (22. 12. 2026, rozhodol Martin; len návrh, v DB nič nevytvorené)
Martin chce samostatné overenie e-mailom aj pri registrácii z pozvánky (nielen pozvánka). Zmeny voči návrhu vyššie:
- **Nový účel tokenu** `registracia` (ENUM `ucel` sa rozšíri o `registracia`). Platnosť 24 h, jednorazový, uložený len hash.
- **sp_pozvanky_prijmi:** vytvorí účet s `email_overeny_o = NULL` (už ho nenastavuje) a v tej istej transakcii vytvorí token `registracia`; PHP pošle e-mail s odkazom. E-mail sa berie z pozvánky, vo formulári sa nedá zmeniť.
- **sp_overovacie_tokeny_over** pri účele `registracia` nastaví `email_overeny_o`.
- **Prihlásenie s neoverený e-mailom (možnosti):**
  A) *Zamietnuté* (odporúčané, bezpečnejšie): prihlásenie neprejde a zobrazí sa rovnaká všeobecná hláška; stránka „Odoslať overovací odkaz znova" (limit 3/hod.) funguje aj bez prihlásenia a odpovedá vždy rovnako.
  B) *Obmedzený vstup*: používateľ sa prihlási, vidí len stránku „Over e-mail" a nemá žiadne práva (`fn_ma_pravo` vráti nie, kým `email_overeny_o` je NULL). Pohodlnejšie, ale väčšia plocha útoku.
  Odporúčam A. Pri 2FA sa nastavenie ponúkne až po overení e-mailu.
- Neoverené účty sa po 7 dňoch bez overenia deaktivujú (čistenie procedúrou, retencia na schválenie).

## Rozhodnutie: neoverený e-mail = možnosť A (Martin, 22. 12. 2026)
- Prihlásenie s neoverený e-mailom sa zamietne rovnakou všeobecnou hláškou ako zlé údaje; stránka „poslať overovací odkaz znova" (max. 3 za hodinu, odpoveď vždy rovnaká).
- 2FA sa nastavuje až po overení e-mailu.
- **Otvorený bod (neschválené):** deaktivácia neoverených účtov po 7 dňoch.
- Zatiaľ len návrh, v DB nič nevytvorené.

## Schválené: deaktivácia neoverených účtov po 7 dňoch s upozornením (Martin, 22. 12. 2026; len návrh, v DB nič nevytvorené)
**Priebeh:** deň 0 registrácia a overovací odkaz → deň 5 (2 dni pred koncom) upozornenie e-mailom → deň 7 deaktivácia (`aktivny = 0`, nie zmazanie) a oznam e-mailom. Používateľ si môže cez stránku „poslať odkaz znova" vyžiadať nový odkaz; po overení sa účet znova aktivuje len ak bol deaktivovaný z tohto dôvodu (nie správcom).
**Zmena tabuľky (návrh):** `overovacie_tokeny.upozornenie_o` DATETIME, NULL (kedy sa poslalo upozornenie, aby sa neposlalo dvakrát) a `pouzivatelia.deaktivovany_dovod` VARCHAR(30), NULL (napr. `neoverený_email`, `sprava`; odlíšenie od deaktivácie správcom/GDPR). Obe len návrh.
**Procedúry (návrh, štandardný zoznam):**
- `sp_neoverene_ucty_na_upozornenie` – vráti najviac 100 účtov s neoverený e-mailom starších ako 5 dní bez upozornenia (len `id`, `email`, `zobrazene_meno`).
- `sp_neoverene_ucty_oznac_upozornene` (p_id) – nastaví `upozornenie_o`, audit.
- `sp_neoverene_ucty_deaktivuj` – deaktivuje najviac 100 účtov starších ako 7 dní, nastaví dôvod, audit (konajúci = systém), výstup len počet a `id` + `email` na oznam.
Žiadne dynamické SQL, bez hesiel a tajomstiev vo výstupe; účet správcu a prvého admina sa nikdy nedeaktivuje (ochrana proti zamknutiu).
**Spúšťanie:** denná úloha (cron) v Exoweb, ktorá spustí CLI skript `data/.../bin/neoverene_ucty.php` (mimo `public_html`, nedostupný cez web, spustiteľný len z CLI). Ak hosting cron nepodporuje, alternatíva je skript so zdieľaným tajným kľúčom v hlavičke volaný externe, čo je menej bezpečné; preto najprv overiť cron.
**E-maily (minimum údajov, bez hesiel a bez mena nad nutné):**
- Upozornenie: predmet „Overte svoj e-mail do 2 dní", text: účet bude za 2 dni deaktivovaný, ak e-mail nepotvrdíte; odkaz (nový jednorazový token, 24 h); „ak ste sa neregistrovali, ignorujte".
- Oznam: predmet „Účet bol deaktivovaný", text: účet bol deaktivovaný, lebo e-mail nebol overený do 7 dní; nový odkaz si vyžiadate na stránke prihlásenia. Bez odkazu v oznamení.
Použije sa len `email` a `zobrazene_meno`; do audit logu sa píšu len `id` a typ udalosti. Záznamy sa nelogujú s e-mailom.

## Návrh: plánované úlohy pre celý web (22. 12. 2026; len návrh, nič nevytvorené ani nenastavené)
**Jeden vstupný bod:** `data/HRAME_STOLOVE_HRY/bin/planovac.php`, mimo `public_html`, na začiatku `PHP_SAPI === 'cli'` inak okamžitý koniec. Cron ho volá raz za hodinu (alebo podľa minima hostingu); skript sám rozhodne, ktorá úloha je na rade, takže v cron treba nastaviť len jednu položku.
**Zoznam úloh (každá je trieda s metódou `spusti()`, DB len cez procedúry):**
1. neoverené účty: upozornenie v deň 5, deaktivácia v deň 7 (denne)
2. čistenie `prihlasovacie_pokusy` staršie ako 30 dní (`sp_prihlasovacie_pokusy_vycisti`, denne)
3. expirované a použité tokeny (`overovacie_tokeny`) po 7 dňoch od platnosti (denne)
4. expirované pozvánky: stav na „expirovaná" (denne)
5. retencia auditu a histórie: **čaká na schválenie lehôt**, úloha sa zapne až potom
6. súbory relácií staršie ako 8 h (denne)
**Záznam behov:** nová tabuľka `planovane_ulohy_behy` (návrh): `id`, `uloha` VARCHAR(50) NOT NULL, `zaciatok`, `koniec` NULL, `stav` ENUM('bezi','ok','chyba') NOT NULL, `pocet_spracovanych` INT NULL, `chyba` VARCHAR(255) NULL (bez osobných údajov). Zápis cez procedúry (`sp_ulohy_zacni`, `sp_ulohy_skonci`).
**Odolnosť voči dvojitému spusteniu:** uzamknutie súborom (`flock`, neblokujúce) v `data/.../zamky/` a navyše kontrola v DB, že úloha nemá stav `bezi` mladší ako limit (napr. 30 min); osirelý `bezi` sa po limite prepíše na `chyba`.
**Upozornenie pri zlyhaní:** e-mail adminovi (adresa z konfigurácie) po zlyhaní úlohy, najviac 1 za hodinu na úlohu, text bez osobných údajov; plus ak sa plánovač nespustil >26 h, upozornenie pri prvom prihlásení admina do aplikácie (kontrola posledného behu).
**Bezpečnosť:** žiadne volanie cez URL (preto netreba tajný kľúč), skript beží pod účtom hostingu, chyby do `logy/` bez osobných údajov, každá úloha má limit 100 záznamov na beh a časový limit.
**Cron na Exoweb:** zatiaľ **neoverené** (v dostupných zdrojoch nič o Exowebe). Treba ísť do správy hostingu alebo spýtať podpory: či cron existuje, minimálny interval, cesta k PHP CLI 8.4. Iné hostingy majú minimum 5 až 60 minút, hodinový beh nám stačí.
**Ak cron nie je:** najbezpečnejšie je spúšťať z lokálneho PC/servera, ktorý sa pripojí k hostingu len cez FTPS/DB (nepriamo), alebo „lenivé" spúšťanie pri prihlásení admina (úloha sa vykoná po prihlásení, ak je dlhšie bez behu). Nepoužiť verejnú URL s tajným kľúčom, ak sa nedá inak (potom len s mojím návrhom a schválením).

### Časové sloty plánovača (návrh, 22. 12. 2026)
Cron volá `planovac.php` **každých 15 minút** (bezpečné minimum aj pri prísnejších hostingoch; ak Exoweb dovolí menej, nepotrebujeme). Plánovač sám určí, ktoré úlohy sú na rade; časy v čase Europe/Bratislava, nastaviteľné v konfigurácii.
| Úloha | Interval | Slot | Odôvodnenie |
|---|---|---|---|
| expirované tokeny (označenie/vyčistenie) | každú hodinu | :10 | krátkodobé tokeny, rýchle uvoľnenie, malá záťaž |
| expirované pozvánky (stav „expirovaná") | každú hodinu | :20 | stav sa má zhodovať s realitou; platnosť sa aj tak kontroluje pri použití |
| upozornenie a deaktivácia neoverených účtov | raz denne | 09:00 (upozornenie) a 03:30 (deaktivácia) | upozornenie cez deň, keď ho ľudia čítajú; deaktivácia v noci mimo špičky |
| čistenie `prihlasovacie_pokusy` (30 dní) | raz denne | 03:00 | ťažšia operácia, v noci |
| súbory relácií staršie ako 8 h | raz denne | 03:15 | údržba |
| retencia auditu a histórie | raz denne | 03:45 | zapne sa po schválení lehôt |
| kontrola zdravia plánovača (posledný beh) | každých 15 minút | – | upozornenie, ak sa plánovač nespustil >26 h |
Zmeškaný slot (napr. výpadok) sa dobehne pri najbližšom behu (úloha má „posledný úspešný beh" v `planovane_ulohy_behy`). Cron v Exoweb stále neoverený.

### Plánovač cez „WEB Cron" v Exoweb (22. 12. 2026; podľa snímok z panelu: položka Cron, „WEB Cron (0/5)", tlačidlo „Pridať záznam"; len návrh, nič nenastavené)
Názov naznačuje, že cron volá **webovú adresu**, nie CLI skript. Dosiaľ neoverené: či ide o URL alebo skript, minimálny interval, či sa dá poslať hlavička/POST, odkiaľ (IP) volá. Limit 5 záznamov stačí: potrebujeme **1 záznam** (každých 15 minút), ostatné rezerva.
**Ak je to len GET na URL, najbezpečnejšie riešenie:**
- Jediný vstupný súbor `public_html/.../planovac_web.php` (tenký, celá logika v `data/.../src`), len cez HTTPS, len GET, bez výstupu (HTTP 204 pre platné volanie).
- **Tajný kľúč** (min. 32 náhodných bajtov, hex) v konfigurácii mimo webu, v URL (cron nemusí vedieť poslať hlavičku); porovnanie `hash_equals`; kľúč sa môže vymeniť kedykoľvek. Ak Exoweb dovolí hlavičku alebo POST, kľúč pôjde tam, nie do URL (URL sa zapisuje do logov).
- **Rovnaká odpoveď pre všetkých ostatných** (HTTP 404 bez tela, rovnaký čas), žiadna informácia, že skript existuje; zlé pokusy sa nezapisujú s kľúčom.
- **Obmedzenie podľa IP** hostingu (z `REMOTE_ADDR`; ak cron beží na tom istom serveri, loopback/IP servera); zoznam v konfigurácii. Ak Exoweb volá z neznámej IP, len kľúč a ostatné vrstvy.
- **Limity:** zámok `flock` + stav `bezi` v DB, najviac 1 beh naraz; ak volanie príde skôr než je čas na ďalší slot, nerobí nič (volanie je idempotentné, plán sa riadi hodinami a „posledným behom", nie počtom volaní); najviac 100 záznamov na úlohu a časový limit behu.
- **Žiadne citlivé výstupy:** telo odpovede vždy prázdne, chyby len do `logy/` a do `planovane_ulohy_behy` bez osobných údajov.
- **Prístupová brána nového webu:** HTTP Basic brána (schválená) by cron zablokovala; endpoint musí byť vyňatý z brány (vlastná `.htaccess` v podadresári), preto je tak dôležitý kľúč a ostatné vrstvy, alebo cron pošle prihlasovacie údaje brány v URL (menej vhodné).
- Zlyhanie/mlčanie plánovača: ako v návrhu vyššie (e-mail adminovi, kontrola >26 h).
**Čo zistiť v dialógu „Pridať záznam" (bez ukladania):** zadáva sa URL alebo cesta ku skriptu; najmenší povolený interval; či sa dá nastaviť metóda (GET/POST) alebo hlavička; či je v texte uvedená IP, z ktorej cron volá; či sa dá zapnúť posielanie e-mailu pri chybe.

### Plánovač: MariaDB Event Scheduler vs. WEB Cron (22. 12. 2026; len návrh, v DB nič nespustené ani nevytvorené)
**Rozdelenie úloh:**
- **Čisto DB úlohy → udalosti MariaDB** (bez webovej adresy, bez kľúča v URL): čistenie `prihlasovacie_pokusy` (30 dní), expirované/použité tokeny, expirované pozvánky, deaktivácia neoverených účtov po 7 dňoch (len `UPDATE` v procedúre), retencia auditu po schválení lehôt. Každá udalosť len zavolá procedúru (`CALL sp_...`), žiadne vlastné SQL.
- **Úlohy s e-mailom → PHP cez WEB Cron**: upozornenie (deň 5) a oznam o deaktivácii. Potrebujú odoslať poštu a poznať adresy. Pozor: oznam po deaktivácii potrebuje vedieť, ktoré účty sa deaktivovali; riešenie: udalosť účet deaktivuje a označí ho (`deaktivovany_dovod`, `oznam_odoslany_o` NULL), PHP cron ho potom nájde a pošle oznam (nie naopak), aby deaktivácia nezávisela od pošty.
**Bezpečnosť a prevádzka udalostí (otvorené, treba overiť):**
- Overiť read-only: `SHOW VARIABLES LIKE 'event_scheduler'` (musí byť ON), `SHOW GRANTS FOR CURRENT_USER` (právo EVENT na našu DB). Na zdieľanom hostingu bývajú udalosti vypnuté alebo bez práva EVENT; nastavenie `event_scheduler` bez SUPER nezmeníme.
- **DEFINER:** udalosť beží s právami definera; definer musí byť náš DB účet s minimom práv (EXECUTE na procedúry). Neodporúča sa root. Po vytvorení druhého účtu (EXECUTE only) udalosti pod ním vytvoriť nemožno (potrebuje právo EVENT), preto ich vlastní správcovský účet a v tele je len `CALL`; procedúry majú `SQL SECURITY DEFINER` tak, ako teraz.
- **Audit:** procedúry volané udalosťou píšu do `audit_zmien` s konajúcim = systém (`id_pouzivatelia` NULL, zdroj `udalost`); do `planovane_ulohy_behy` sa píše na začiatku a na konci (aj pri chybe cez `DECLARE EXIT HANDLER`).
- **Zálohovanie definícií:** `SHOW CREATE EVENT` do `SQL\` (nový súbor, napr. 011_udalosti.sql) a do zálohy pred zmenou; udalosti sa nezálohujú s údajmi tabuliek, len s `mysqldump --events`, preto ich verzujeme v SQL súboroch.
- Zlyhanie: udalosť zlyhá potichu, preto kontrola „posledný úspešný beh" (>26 h) a e-mailové upozornenie cez PHP cron.
**Odporúčaná kombinácia (najbezpečnejšia):** DB úlohy ako udalosti MariaDB (ak hosting dovolí), PHP/WEB Cron len pre e-maily a kontrolu zdravia; ak udalosti nie sú, všetko cez jeden zabezpečený WEB Cron.

**Overené 22. 12. 2026:** event_scheduler je ON a účet má právo EVENT, takže DB úlohy môžu bežať ako udalosti MariaDB (návrh vyššie platí).

**Návrh SQL 011 (22. 12. 2026, na schválenie, nespustené):** SQL\011_navrh_overenie_heslo_totp.sql – tabuľka overovacie_tokeny, stĺpec pouzivatelia.dvojfaktor_posledny_krok, úprava sp_pozvanky_prijmi, nové procedúry (poziadaj, over, email_zmen_ziadost, heslo_zmen, heslo_reset, totp_krok). Martin schválil riešenie všetkých troch bodov (pravidlo A, ochrana TOTP, heslo); samotné SQL čaká na jeho schválenie.

**011 (22. 12. 2026):** Martin schválil A, B aj zoznam C. Plné telá procedúr sú v SQL\011_navrh_overenie_heslo_totp.sql (na schválenie, nespustené). Otvorený bod: zneplatnenie ostatných relácií po zmene/resete hesla (potrebuje stĺpec s časom zmeny hesla) – Martin zatiaľ neodpovedal.

**011 doplnok (22. 12. 2026):** Martin schválil stĺpec `pouzivatelia.heslo_zmenene_o` (DATETIME, NULL, predvolene NULL) a zneplatnenie relácií po zmene/resete hesla. Nastavujú ho `sp_pouzivatelia_heslo_zmen` a `sp_pouzivatelia_heslo_reset`; nová procedúra `sp_pouzivatelia_relacia_platna(p_id, p_zaciatok)` sa volá pri každej požiadavke (platí aj okamžitá deaktivácia). Čaká na `spusti`.

## Štandard: súbeh, viac relácií a dvojité odoslanie (22. 12. 2026; Martin: „pri editácii myslieť na session a v prípade podvojného a viac zamedziť"; len návrh, DB zmena zvlášť)
Výklad: pri editácii myslieť na súbeh (viac relácií/zariadení jedného používateľa, dvaja správcovia upravujú ten istý záznam) a zabrániť dvojitému či viacnásobnému vykonaniu (dvojklik, opakované odoslanie, obnovenie stránky po POST).
**Pridať do štandardného zoznamu pre procedúry a formuláre:**
1. **Optimistické zamykanie:** každá upravovaná tabuľka má `upravene` (už je u `pouzivatelia`). Formulár nesie hodnotu `upravene` načítanú pri otvorení; procedúra dostane `p_upravene_ocakavane` a urobí `UPDATE ... WHERE id = ? AND upravene = ?`; ak nezmení riadok, vráti chybu `KONFLIKT_ZMENY` (PHP zobrazí „záznam medzitým zmenil niekto iný, načítajte znova"). Zahŕňa aj zmeny z dvoch zariadení toho istého používateľa. Presnosť `upravene` na sekundy nestačí pri rýchlych zmenách, preto pri novej tabuľke navrhnúť stĺpec `verzia INT UNSIGNED NOT NULL DEFAULT 1` zvyšovaný každou zmenou (zmena existujúcich tabuliek len po schválení).
2. **Jednorazový token odoslania formulára:** PHP vloží do formulára náhodný token viazaný na reláciu; po spracovaní sa zahodí (vzor Post/Redirect/Get). Druhé odoslanie (dvojklik, F5, Späť) skončí hláškou „už spracované" bez zmeny. Realizuje sa v PHP (relácia), bez zmeny DB.
3. **Idempotentné operácie:** deaktivácia, použitie tokenu a pozvánky už sú jednorazové (stav, `pouzity_o`, `FOR UPDATE`). Pravidlo pre nové procedúry: opakované volanie nesmie vytvoriť duplicitu (UNIQUE kľúče, kontrola stavu) ani zdvojiť audit bez zmeny.
4. **Zamykanie riadkov:** operácie čítaj-over-zmeň beží v transakcii so `SELECT ... FOR UPDATE` (tak ako `sp_pozvanky_prijmi`, `sp_overovacie_tokeny_over`); poradie zamykania vždy rovnaké (najprv používateľ, potom tokeny), aby nevznikali uviaznutia (deadlock); PHP pri uviaznutí raz zopakuje.
5. **Súbežné relácie jedného používateľa (rozhodnutie čaká na Martina):** možnosti: (a) povoliť viac zariadení bez evidencie (dnes), (b) evidencia aktívnych relácií (tabuľka `relacie_pouzivatelov`: id, id_pouzivatelia, `id_hash` CHAR(64), vytvorene, posledna_aktivita, ip_hash, zariadenie skrátený popis) so zoznamom a tlačidlom „odhlásiť ostatné"; odporúčam (b) až s druhou iteráciou, zatiaľ stačí zneplatnenie po zmene hesla (`heslo_zmenene_o`).

**Súbežné relácie (Martin, 22. 12. 2026):** teraz variant a) viac zariadení bez evidencie. **PRIPOMENÚŤ MARTINOVI (2. iterácia):** variant b) evidencia aktívnych relácií (tabuľka `relacie_pouzivatelov`) s tlačidlom „odhlásiť ostatné".

**011 spustené (22. 12. 2026, Martin: „spusti")** – tabuľka `overovacie_tokeny`, stĺpce `dvojfaktor_posledny_krok` a `heslo_zmenene_o`, procedúry podľa návrhu; test 51/51 OK. V PHP je pravidlo A, ochrana TOTP proti opakovaniu a platnosť relácie pri každej požiadavke. Zostáva: stránky pre pozvánku/registráciu, overenie e-mailu, reset a zmenu hesla, odosielanie e-mailov, nastavenie 2FA, plánovač a udalosti.

**Prvý správca (22. 12. 2026):** pripravený jednorazový inštalačný skript `PHP\data\HRAME_STOLOVE_HRY\bin\instaluj_admina.ps1` (+ `instalacia_admin.php`): Martin sám zadá meno, e-mail a heslo (skryté, min. 14 znakov, dvakrát); heslo ide do PHP cez stdin, zahashuje sa Argon2id a zavolá sa `sp_instalacia_prvy_admin` (ide len ak v DB nie je nikto). Nič sa nevypisuje ani neukladá. Lokálna konfigurácia s DB (`conf\...\konfiguracia.lokalna_db.php`) číta údaje z `.env` až pri behu a je v `.gitignore`. Pozor: DB je jedna spoločná, takže účet, ktorý sa vytvorí, bude aj pre server; šifrovací kľúč pre 2FA preto musí byť neskôr rovnaký lokálne aj na serveri (alebo 2FA zapnúť až po ustálení produkčných kľúčov).

## Štandard: mazanie len s čerstvým overením cez dvojfaktor (Martin, 22. 12. 2026; len návrh, v DB nič nezmenené)
**Pravidlo:** každá nezvratná alebo rizikovejšia operácia vyžaduje nový platný TOTP kód zadaný v čase akcie (nestačí prihlásenie s 2FA).
**Čo počíta ako „mazanie" (rozlíšenie, čaká na Martinovo potvrdenie):**
1. trvalé zmazanie riadku (DELETE) – vždy s kódom,
2. anonymizácia (`sp_pouzivatelia_anonymizuj`, nezvratná) – vždy s kódom,
3. deaktivácia (`sp_pouzivatelia_deaktivuj`, zvratná) – navrhujem tiež s kódom (útočník s ukradnutou reláciou admina by inak vedel vypnúť účty),
4. zmena rolí a práv, export osobných údajov (GDPR) – otázka na Martina,
5. automatické úlohy plánovača (deaktivácia neoverených účtov) sú systémové a kód nepotrebujú.
**Návrh mechanizmu:**
- PHP si od používateľa vypýta kód, overí ho (`Dvojfaktor::najdiKrok`) a pošle procedúre `p_totp_krok`.
- Chránená procedúra (po `fn_ma_pravo`) v tej istej transakcii atomicky overí: konajúci má `dvojfaktor_zapnuty = 1`; krok je čerstvý (`ABS(p_totp_krok - UNIX_TIMESTAMP()/30) <= 1`); krok je novší ako `dvojfaktor_posledny_krok` (rovnaký `UPDATE ... WHERE posledny < krok` ako `sp_pouzivatelia_totp_krok`) – každý kód sa dá použiť na jednu akciu; inak chyba `OVERENIE_2FA` (nový kód chyby).
- Do auditu sa zapíše, že akcia bola potvrdená 2FA (bez kódu a kroku), neúspešné potvrdenie sa audituje ako zlyhanie a počíta do limitu pokusov.
- Konajúci bez zapnutého 2FA takú akciu vôbec nevykoná (kým si 2FA nezapne), čo je bezpečnejšie.
- DB neovláda tajomstvo TOTP (je zašifrované kľúčom mimo DB), preto kód overuje PHP; DB vynucuje čerstvosť, jednorazovosť a povinnosť 2FA. Obmedzenie: kompromitované PHP by mohlo poslať vymyslený krok; je to rovnaká úroveň dôvery ako pri ostatných ochranách.
- Používateľská poznámka: po prihlásení je aktuálny krok už spotrebovaný, na prvú rizikovú akciu treba počkať na ďalší kód (max. 30 s).
**Dôsledky:** pred spustením sa upraví `sp_pouzivatelia_anonymizuj` (a podľa odpovede `sp_pouzivatelia_deaktivuj` atď.) o parameter `p_totp_krok` a pridá sa stránka na potvrdenie kódom; admin musí mať zapnuté 2FA (stránka na nastavenie 2FA je preto prednostná). Nové procedúry s DELETE budú mať tento parameter od začiatku.

**Rozhodnutie Martina (22. 12. 2026): čerstvý kód 2FA zatiaľ len pri fyzickom (trvalom) mazaní záznamov z DB.** Deaktivácia, anonymizácia, zmena rolí a práv a export zatiaľ **bez** čerstvého kódu (platí len právo, audit a pri anonymizácii potvrdenie textom); rozšírenie neskôr. Žiadna existujúca procedúra fyzicky nemaže (deaktivácia nie je zmazanie), takže pravidlo sa uplatní pri prvej novej procedúre s `DELETE`: dostane parameter `p_totp_krok` a mechanizmus z návrhu vyššie (chyba `OVERENIE_2FA`, čerstvosť, jednorazovosť, audit).

**Pošta (22. 12. 2026):** odosielanie z noreply funguje (test 2 dorazil). **PRED OSTROU PREVÁDZKOU pripomenúť Martinovi:** zapnúť DKIM, sprísniť SPF z `?all` na `~all` a pridať DMARC (začať `p=none` s hlásením). Web zatiaľ e-maily neposiela (`Posta` je vypnutá, lokálne len do logu).


**Dvojfaktor – stav 22. 12. 2026 (noc):** kód hotový lokálne (`Nastavenie2fa`, `nastavenie_2fa.php`, šablóny, záložné kódy pri prihlásení, výzva na úvode). Čaká na schválenie `SQL\012_navrh_dvojfaktor_zalozne_kody.sql` (tabuľka `zalozne_kody`, `sp_dvojfaktor_zapni`, `sp_dvojfaktor_zalozny_kod_pouzi`, `sp_dvojfaktor_zalozne_kody_pocet`). Neskôr: vypnutie 2FA a nové záložné kódy (s čerstvým kódom), QR kód. Pozor: šifrovací kľúč tajomstva musí byť rovnaký lokálne aj na serveri (spoločná DB).

**2FA „zapamätať zariadenie na 30 dní" (návrh 22. 12. 2026, v SQL 012, nespustené):** tabuľka `dovercive_zariadenia` (len HMAC hash tokenu), procedúry `sp_dovercive_zariadenie_pridaj/over`, `sp_dovercive_zariadenia_zrus`. Zneplatnenie: zmena/reset hesla, vypnutie/zapnutie 2FA, deaktivácia, ručné zrušenie. Citlivé akcie vždy čerstvý kód. PHP časť (cookie `__Host-hsh_2fa`, začiarkavacie políčko na stránke 2FA) po schválení SQL.

**Zapamätanie 2FA:** Martin schválil 22. 12. 2026 platnosť 30 dní pre bežných používateľov a **7 dní pre administrátora** (zapracované v SQL 012, nespustené).

**Nastavenia webu meniteľné adminom (návrh 22. 12. 2026, `SQL\012a_navrh_nastavenia.sql`, nespustené; spúšťa sa pred 012):** tabuľka `nastavenia` (kód, hodnota, predvolená, min, max, citlivé, verzia), funkcia `fn_nastavenie`, procedúry `sp_nastavenia_zoznam` (právo `nastavenia.zobrazit`) a `sp_nastavenia_zmen` (právo `nastavenia.spravovat`, rozsah min–max, `KONFLIKT_ZMENY`, pri citlivých čerstvý kód 2FA, audit). 10 počiatočných hodnôt (zapamätanie 30/7 dní, max. zariadení, limity pokusov, zamknutie, IP limit, dĺžka hesla, nečinnosť). SQL 012 už číta hodnoty z nastavení. Zostáva: prepísať pevné čísla v procedúrach prihlasovania a v PHP (samostatné kroky), admin stránka nastavení.

**Zálohovanie (štandard Martina, 22. 12. 2026):** kód dvoma spôsobmi – GitHub a lokálne `Z:\Zálohy\DOMENA\Zaloha_KOD_AI\`; ak Z: nie je dostupné, vykonať hneď po dostupnosti. Databáza do `SQL_DB` (`Z:\Zálohy\DOMENA\SQL_DB\`, umiestnenie na potvrdenie). Na GitHub len kód, bez hesiel, `.env`, konfigurácie s kľúčmi a dumpov DB. Prvá záloha 22. 12. 2026: kód (PHP bez logov a `konfiguracia.php`, SQL bez priečinka zalohy, MD) a DB (tabuľky aj procedúry + staršie zálohy). GitHub záloha zatiaľ nevykonaná (priečinok nie je git repozitár, vetva čaká na zlúčenie).

**Záloha na GitHub (22. 12. 2026):** vetva `zaloha-kod` v AFcsef/DOMENA, commit 92329b2, 68 súborov (overené proti zoznamu, bez hesiel, konfigurácie s kľúčmi, logov, relácií a dumpov). Prihlásenie cez Git Credential Manager je uložené, ďalšie zálohy: `git add -A; git commit; git push` na vetvu `zaloha-kod` (nie do main).

**Budúci modul „AI konektor" (nápad Martina 22. 12. 2026, nerealizuje sa):** špeciálny služobný používateľ bez hesla predvypĺňa návrhy nových hier z preddefinovaných dát; operátor schvaľuje; použitie pre editorov povoľuje správca. Pripraviť do návrhu bez prerábania: stĺpec typu používateľa (človek / služobný účet, služobný účet sa nemôže prihlásiť), komponent `hry`, stav „na schválenie", práva `hry.navrhnut` a `hry.schvalit`, nastavenie zapnutia v `nastavenia`, audit krokov. Otvorené: zdroj dát, platenie volaní, ochrana kľúča.

**Do SQL 013 (spolu s prerobením starších procedúr, najprv ukázať na kontrolu):** stĺpec `pouzivatelia.typ` (clovek / sluzobny; služobný účet bez hesla a bez prihlásenia), príprava komponentu `hry` a práv `hry.navrhnut` / `hry.schvalit`. Rozhodnutie Martina 22. 12. 2026 (aplikovať pri prerábaní).

**AI konektor – model „konektor patrí používateľovi" (návrh 22. 12. 2026, nerealizuje sa):**
- Tabuľka `konektory` (id, `id_pouzivatelia_vlastnik` FK, `id_pouzivatelia_ucet` FK na služobný účet typu `sluzobny`, `povoleny_od`, `povolil` (správca), `zrusene_o`, `verzia`). Jeden aktívny konektor na vlastníka (UNIQUE na vlastníka a aktívny stav).
- Služobný účet nemá heslo ani prihlásenie; volá ho len aplikácia po overení vlastníka v relácii (nie samostatné prihlasovanie). Prístup AI ku kľúčom je mimo DB.
- **Efektívne práva konektora = prienik** práv vlastníka a práv povolených pre konektor (`hry.navrhnut`); nikdy viac než vlastník. Procedúry kontrolujú `fn_ma_pravo(vlastnik)` aj `fn_ma_pravo(ucet)`; zamietnutie vyhráva.
- Povolenie a zrušenie pre každého zvlášť správcom (právo `konektory.spravovat`, zmena sa auditom a čerstvým kódom 2FA); zrušenie používateľa alebo odobratie práva konektor okamžite vyradí. Globálny vypínač a dĺžka platnosti v `nastavenia`.
- Návrhy hier vzniknú v stave „na schválenie" s odkazom na konektor a vlastníka; schvaľuje operátor (iný človek než vlastník, ak sa to nastaví).

**SQL 013 (návrh 22. 12. 2026, nespustené):** `SQL\013_navrh_spolocne_objekty_stare_procedury.sql` – 17 starších procedúr na spoločné objekty (23x `sp_audit_zapis`, 11x `fn_je_hash`), plus `pouzivatelia.typ` (clovek/sluzobny) a práva `hry.navrhnut` / `hry.schvalit` pre budúci AI konektor. Čaká na schválenie.

## Modul správy používateľov a rolí (návrh 22. 12. 2026, Martin: „Ok" na správu rolí; obrazovky ešte schváli, nič sa neprogramuje)
**Obrazovky:** zoznam používateľov (hľadanie, filter stavu, tlačidlo Pozvať); detail (údaje, roly, zabezpečenie, história; deaktivovať, export, anonymizovať); pozvánky; môj profil (heslo, 2FA, záložné kódy, zapamätané zariadenia); číselník rolí; formulár roly s právami zoskupenými podľa komponentov.
**Pravidlá rolí (schválené):**
- Rolí môže byť viac, každá má vlastné práva, správca vytvára nové. Používateľ môže mať viac rolí naraz (pri konflikte platí zákaz).
- Rola `admin` je systémová (`role.systemova = 1`): nedá sa zmazať ani deaktivovať, nedajú sa jej odobrať práva, a nikdy nesmie ostať systém bez aktívneho používateľa s touto rolou (ochrana pred vlastným zamknutím).
- Použitá rola (priradená aspoň jednému používateľovi) sa nemaže, iba deaktivuje (`role.aktivna = 0`); deaktivovaná rola nedáva práva a nedá sa nová priradiť. Nepoužitá nesystémová rola sa dá zmazať (fyzické mazanie len s čerstvým TOTP kódom, podľa štandardu).
- Tabuľky `role` (kod, nazov, popis, systemova, aktivna), `role_prava`, `pouzivatelia_role` už existujú (SQL 006); stĺpec `verzia` pre optimistické zamykanie treba doplniť do `role`.
**Chýbajúce procedúry (v DB je zatiaľ len `fn_ma_pravo` a `sp_pouzivatelia_efektivne_prava`; všetky podľa štandardu: default-deny, audit cez `sp_audit_zapis`, jednotné chybové kódy, `verzia`, bez opakovaného kódu):**
1. `sp_role_zoznam` – zoznam rolí s počtom používateľov a práv (právo `role.zobrazit`).
2. `sp_role_vyber` – detail roly + jej práva zoskupené podľa komponentov.
3. `sp_prava_zoznam` – všetky práva podľa komponentov (pre formulár roly).
4. `sp_role_pridaj` – nová rola (kod, nazov, popis, zoznam práv; validácia kódu, duplicity).
5. `sp_role_zmen` – názov, popis, sada práv (jedna transakcia, `verzia`; systémovej roly sa práva nemenia; zákaz odobrať si poslednú cestu k správe rolí).
6. `sp_role_aktivuj` / `sp_role_deaktivuj` – zapnutie/vypnutie (systémová zamietnutá, kontrola, že nikto neostane bez správcu).
7. `sp_role_zmaz` – len nepoužitá nesystémová rola, vyžaduje čerstvý TOTP (`sp_totp_krok_over`).
8. `sp_pouzivatelia_role_priraď` a `sp_pouzivatelia_role_odober` (názvy bez diakritiky: `..._role_prirad`, `..._role_odober`) – priradenie/odobratie roly používateľovi, voliteľne s `platne_od/platne_do`; odobrať poslednú admin rolu poslednému správcovi sa nesmie; zákaz zmeny vlastných rolí.
9. Nové práva (komponent `role`): `role.zobrazit`, `role.spravovat`, `role.priradit`; admin ich dostane v SQL 014.
10. Pre zoznam/detail používateľov sú potrebné aj `sp_pouzivatelia_zoznam` (existuje), detail s rolami a históriou (`sp_pouzivatelia_vyber_podla_id` existuje; história = audit filtrovaný podľa používateľa – nová `sp_audit_pouzivatela`).
**Poradie:** SQL 014 (role + práva + procedúry, najprv na schválenie) → test v transakcii → PHP stránky po schválení obrazoviek.

## Analýza možných oprávnení podľa modulov (22. 12. 2026, návrh – nič nenaprogramované ani spustené)
Legenda: **DB** = už v databáze, **nové** = navrhnuté (SQL 014 a ďalej). **2FA** = vyžaduje čerstvý TOTP kód pri akcii. Roly dnes: `admin` (systémová, má všetkých 7 existujúcich práv), `pouzivatel` (systémová, žiadne práva; vlastný profil nepotrebuje právo, pozná sa podľa vlastného id). Pravidlá pre všetky: default-deny, deny vyhráva, vlastné údaje vždy dostupné, každá zmena do auditu, správca sa nesmie sám zamknúť.

### 1. Používatelia (`pouzivatelia`)
| právo | dovoľuje | predvolená rola | 2FA | stav |
|---|---|---|---|---|
| pouzivatelia.zobrazit | zoznam a detail cudzích účtov (bez hesla a tajomstiev) | admin, neskôr „moderátor" | nie | DB |
| pouzivatelia.spravovat | meniť údaje, role a stav cudzích účtov | admin | nie | DB |
| pouzivatelia.pozyvat | vytvoriť pozvánku | admin, voliteľne iná rola | nie | DB |
| pouzivatelia.deaktivovat | deaktivovať/aktivovať účet | admin | nie | DB |
| pouzivatelia.gdpr | export osobných údajov, anonymizácia | admin | áno (anonymizácia) | DB |
| pouzivatelia.zmazat | fyzické zmazanie účtu (výnimočne) | len admin | áno | nové (zatiaľ nepotrebné, odporúčam nezavádzať) |
| pouzivatelia.odomknut | zrušiť zámok po zlyhaných prihláseniach | admin | nie | nové |
| pouzivatelia.reset_2fa | vypnúť 2FA cudziemu účtu pri strate zariadenia | admin | áno | nové |
| pouzivatelia.odhlasit | ukončiť cudzie relácie a zapamätané zariadenia | admin | nie | nové (po relačnom registri) |

### 2. Roly a práva (`role`)
| právo | dovoľuje | predvolená rola | 2FA | stav |
|---|---|---|---|---|
| role.zobrazit | zoznam a detail rolí, zoznam práv | admin | nie | nové |
| role.spravovat | vytvoriť, upraviť, (de)aktivovať rolu, meniť jej práva | admin | nie (zmena práv roly admin je zakázaná) | nové |
| role.priradit | priradiť/odobrať rolu používateľovi (vrátane platnosti od-do) | admin | nie | nové |
| role.zmazat | zmazať nepoužitú nesystémovú rolu | admin | áno | nové |
Poznámka: priradenie roly `admin` je citlivé, odporúčam ho obmedziť len na správcov (nie na držiteľa `role.priradit`) a zvážiť čerstvý kód 2FA.

### 3. Pozvánky (`pozvanky`; dnes patria pod `pouzivatelia`)
| právo | dovoľuje | predvolená rola | 2FA | stav |
|---|---|---|---|---|
| pozvanky.zobrazit | zoznam pozvánok a ich história | admin | nie | nové (dnes kryje pouzivatelia.pozyvat) |
| pozvanky.vytvorit (= pouzivatelia.pozyvat) | pozvať s e-mailom a rolou | admin | nie | DB |
| pozvanky.zrusit | zrušiť nevyužitú pozvánku | admin | nie | nové |
| pozvanky.poslat_znova | nový odkaz pre pozvaného | admin | nie | nové |
Pri pozvánke je možné priradiť len role, ktoré pozývajúci sám môže priradiť (nesmie povýšiť).

### 4. Môj profil (`profil`) – bez práv, platí „vlastné vždy"
Zmena hesla (aktuálne heslo), zapnutie/vypnutie 2FA (vypnutie a nové záložné kódy: čerstvý kód 2FA), záložné kódy, zoznam a zrušenie vlastných zapamätaných zariadení, zmena e-mailu (overenie nového), vlastný export údajov. Žiadne právo nie je potrebné; účet bez overeného e-mailu alebo deaktivovaný nič z toho nevykoná. Vypnutie 2FA môže byť pre roly s vysokými právami (admin) zakázané politikou v nastaveniach.

### 5. Nastavenia (`nastavenia`)
| právo | dovoľuje | predvolená rola | 2FA | stav |
|---|---|---|---|---|
| nastavenia.zobrazit | prezeranie hodnôt a limitov | admin | nie | DB |
| nastavenia.spravovat | meniť hodnoty v povolenom rozsahu (min/max v tabuľke) | admin | áno pri bezpečnostných (heslo, zámky, 2FA, zapamätanie) | DB |
| nastavenia.bezpecnost | oddelené právo na bezpečnostné nastavenia (aby ho nemal bežný „správca obsahu") | admin | áno | nové (voliteľné rozdelenie) |

### 6. Audit (`audit`)
| právo | dovoľuje | predvolená rola | 2FA | stav |
|---|---|---|---|---|
| audit.zobrazit | prezeranie záznamov (bez hodnôt a tajomstiev) | admin, neskôr „audítor" (len čítanie) | nie | nové |
| audit.exportovat | export záznamov | admin/audítor | áno | nové |
| audit.vycistit | mazanie starých záznamov podľa retencie | len admin (alebo plánovač) | áno | nové; mazanie ručne neodporúčam |
Audit je len na pridávanie, nikto ho nemôže upraviť; vypnutie auditu vlastných akcií nie je dovolené.

### 7. GDPR (`gdpr`; dnes `pouzivatelia.gdpr`)
Odporúčam rozdeliť na: `gdpr.export` (export údajov používateľa, DB ako súčasť pouzivatelia.gdpr), `gdpr.anonymizovat` (nevratné, 2FA, nové rozdelenie), `gdpr.zobrazit_ziadosti` (evidencia žiadostí a lehôt, nové). Dôvod: audítor/pomocník môže vybavovať export bez práva na nevratnú anonymizáciu.

### 8. Hry (`hry`)
| právo | dovoľuje | predvolená rola | 2FA | stav |
|---|---|---|---|---|
| hry.zobrazit | prezerať katalóg hier | pouzivatel (verejné/prihlásení) | nie | nové |
| hry.navrhnut | vytvoriť návrh hry „na schválenie" | člen s právom, AI konektor | nie | DB (nepriradené) |
| hry.upravit | upravovať vlastné/schválené hry | redaktor | nie | nové |
| hry.schvalit | schváliť/zamietnuť návrh | redaktor/admin | nie | DB (nepriradené) |
| hry.zmazat | zmazať hru | admin | áno | nové |
Zásada: AI konektor má len `hry.navrhnut`; schváliť môže iba človek, nikdy ten istý účet, čo navrhol.

### 9. AI konektor (`konektory`, budúci modul)
| právo | dovoľuje | predvolená rola | 2FA | stav |
|---|---|---|---|---|
| konektory.zobrazit | zoznam konektorov a ich stav | admin | nie | nové |
| konektory.vytvorit | zriadiť konektor pre používateľa s oprávnením | admin | áno | nové |
| konektory.zrusit | okamžite zrušiť/pozastaviť konektor | admin (a vlastník svoj) | nie | nové |
| konektory.pouzit (vlastný) | používateľ spravuje svoj konektor a kľúč | pouzivatel s hry.navrhnut | áno pri vytvorení/obnove kľúča | nové |
Efektívne práva služobného účtu = prienik práv vlastníka a povolených práv konektora; nikdy nezíska práva správy používateľov, rolí, nastavení či auditu. Služobný účet sa nemôže prihlásiť do webu (typ `sluzobny`).

### Odporúčané predvolené roly
- **admin** (systémová): všetko, čo existuje.
- **pouzivatel** (systémová): bez práv, len vlastný profil a `hry.zobrazit`.
- **redaktor** (nová, vytvorí admin): hry.zobrazit/navrhnut/upravit/schvalit.
- **audítor** (nová): audit.zobrazit, pouzivatelia.zobrazit, nastavenia.zobrazit (len čítanie).
- **pomocník správcu** (nová): pouzivatelia.zobrazit/pozyvat/deaktivovat, pozvanky.*; bez rolí, nastavení a GDPR.

### Prierezové otázky pre Martina
1. Chceš rozdeliť bezpečnostné nastavenia (`nastavenia.bezpecnost`) a GDPR práva na jemnejšie, alebo zatiaľ stačia súčasné hrubšie?
2. Môže mať ktokoľvek okrem `admin` právo priradiť rolu `admin` (odporúčam nie)?
3. Má sa 2FA povinne vynútiť pre držiteľov rolí s právami správy (odporúčam áno po zapnutí vlastného 2FA)?
4. Zavedieme role redaktor/audítor/pomocník hneď, alebo až keď budú potrebné?

## Matica rolí a práv (Martinova predstava, 22. 12. 2026; zapísané, nič nenaprogramované ani spustené)
**Princíp:** rola sa vyberie z číselníka, dá sa pridať, upraviť a zmazať (pravidlá: `admin` systémová a nezmazateľná, použitá rola len deaktivovaná, zmazanie nepoužitej roly s čerstvým 2FA). Povolenia každej roly sa nastavujú **zaškrtnutím v matici**: riadky = moduly/komponenty, stĺpce = akcie.
**Stĺpce matice:** `Vidí` (dostupnosť modulu, zobraziť/čítať) · `Pridať` (insert) · `Upraviť` (update) · `Zmazať` (delete, kde to dáva zmysel) · `Osobitné` (zoznam zvláštnych práv modulu, napr. pozvať, exportovať, schváliť).
**Pravidlá matice:** zaškrtnúť `Pridať`/`Upraviť`/`Zmazať` automaticky vyžaduje `Vidí` (server to vynúti, nielen formulár); nezmyselné bunky sú zašednuté a nedajú sa uložiť; zmenu uloží jedna procedúra v jednej transakcii s `verzia` (súbežná úprava = `KONFLIKT_ZMENY`); do auditu ide rozdiel (čo pribudlo/ubudlo).

### Dá sa to na existujúcich tabuľkách? Áno
`komponenty` (riadky matice), `prava` (každé zaškrtnutie = jedno právo s kódom `komponent.akcia`), `role_prava` (priradenie), `role`, `pouzivatelia_role` ostávajú. Stačí malé doplnenie tabuľky `prava` (SQL 014): stĺpec `akcia` ENUM('vidi','prida','upravi','zmaze','osobitne') NOT NULL (podľa neho matica rozloží práva do stĺpcov), `poradie` SMALLINT, `vyzaduje_2fa` TINYINT(1) NOT NULL DEFAULT 0 (čerstvý kód pri akcii, nahradí pevné pravidlo v kóde), a v `role` stĺpec `verzia`. Existujúce kódy sa nemenia (procedúry a testy ich používajú), len sa doplní `akcia`.

### Čo sa rozdelí z dnešných hrubých práv `*.spravovat`
- `pouzivatelia.spravovat` → `pouzivatelia.pridat` (vytvoriť účet priamo; dnes len pozvánkou, takže pravdepodobne nepoužité), `pouzivatelia.upravit` (údaje, stav, role), `pouzivatelia.zmazat` (fyzické, 2FA, zatiaľ nezavádzať). `pouzivatelia.zobrazit` → `pouzivatelia.vidi`.
- `nastavenia.spravovat` → `nastavenia.upravit` (insert/delete nemá zmysel, hodnoty sú pevná sada kódov); `nastavenia.zobrazit` → `.vidi`.
- `pouzivatelia.pozyvat`, `.deaktivovat`, `.gdpr` ostávajú ako osobitné; `gdpr` sa dá neskôr rozdeliť na export/anonymizácia.
- Prechod: staré kódy sa premenujú v jednom kroku spolu s procedúrami a testami (nie dvojitá správa); do SQL 014 sa dá tiež ponechať starý kód ako alias, no odporúčam čistý prechod.

### Matica modulov (✔ dáva zmysel · — nedáva zmysel, zašednuté)
| modul | Vidí | Pridať | Upraviť | Zmazať | Osobitné |
|---|---|---|---|---|---|
| Používatelia | ✔ | ✔ (vzácne) | ✔ | — (nahrádza deaktivácia; fyzické len výnimočne, 2FA) | deaktivovať, odomknúť, reset 2FA (2FA), odhlásiť, GDPR export, anonymizovať (2FA) |
| Roly a práva | ✔ | ✔ | ✔ | ✔ (len nepoužitá nesystémová, 2FA) | priradiť rolu používateľovi, priradiť rolu správca (len správca) |
| Pozvánky | ✔ | ✔ (pozvať) | — (pozvánka sa nemení) | ✔ = zrušiť nevyužitú | poslať znova |
| Nastavenia | ✔ | — (pevná sada) | ✔ (bezpečnostné: 2FA) | — | — |
| Audit | ✔ | — (píše len systém) | — (nikdy) | — (nikdy ručne; čistí retencia/plánovač) | export (2FA) |
| Hry | ✔ | ✔ (= navrhnúť) | ✔ | ✔ (2FA) | schváliť/zamietnuť (nie vlastný návrh) |
| AI konektor | ✔ | ✔ (zriadiť, 2FA) | ✔ (obnoviť kľúč, 2FA) | ✔ (zrušiť) | pozastaviť |
| Môj profil | bez práv, vždy len vlastné | | | | |

### Kontroly, ktoré sa vynucujú nezávisle od zaškrtnutia
- Rola `admin` má vždy všetky práva a nedá sa jej nič odobrať; nesmie ostať systém bez aktívneho správcu.
- Používateľ nemení vlastné roly ani práva; nikto nepridelí právo, ktoré sám nemá (nesmie povýšiť).
- Práva modulu s vypnutým komponentom (`komponenty.aktivny = 0`) sa nedajú použiť (dostupnosť modulu = zapnutý komponent + právo `vidi`).
- Deny vyhráva pri viacerých rolách; individuálne výnimky (`pouzivatelia_prava`) ostávajú.
- Čerstvé 2FA sa riadi stĺpcom `vyzaduje_2fa`, nie rozhodnutím stránky.

### Dopad na plán
SQL 014 = doplnenie stĺpcov (`prava.akcia/poradie/vyzaduje_2fa`, `role.verzia`), premenovanie dnešných `*.spravovat/zobrazit` na `vidi/upravit` s úpravou procedúr a testov, nové práva podľa matice, procedúry rolí a `sp_role_prava_uloz` (uloží celú maticu roly naraz). Pred spustením ukážem SQL a spravím zálohu; stránky matice až po schválení obrazovky.

### Administrátor má povolené všetko (Martin, 22. 12. 2026)
- Rola `admin` dostáva **každé právo automaticky**, aj práva nových modulov a komponentov: pri pridaní práva sa doplní do `role_prava` pre `admin` (pomocná procedúra, nie ručné vkladanie), navyše `fn_ma_pravo` pre rolu `admin` vracia áno na každé existujúce právo. Pravidlo je v databáze, nie v stránkach.
- Adminovi sa nedá nič odobrať (matica jeho riadok zobrazí zaškrtnutý a zamknutý).
- **Kolízie s „všetko povolené" – ostávajú aj pre admina:**
  1. Citlivé akcie vyžadujú čerstvý kód 2FA (nevratná anonymizácia, fyzické mazanie, reset cudzieho 2FA, zmazanie roly, export auditu, zriadenie/obnova AI konektora, zmena bezpečnostných nastavení). Právo ho oprávňuje, 2FA je samostatná podmienka.
  2. Audit sa nedá upraviť ani zmazať nikým, ani adminom (iba retenčné čistenie plánovačom po lehote).
  3. Ochrana pred zamknutím: nesmie ostať systém bez aktívneho správcu; správca nemôže deaktivovať, anonymizovať ani zmazať seba ani poslednú admin rolu.
  4. Schvaľovanie hier: admin nemôže schváliť vlastný návrh (oddelenie rolí).
  5. Prihlásenie sa týka aj admina: zámky po zlyhaných pokusoch, 2FA (odporúčané vynútiť), nastavenie rozsahov min/max.
  6. Služobný účet (AI konektor) s rolou admin nesmie existovať; konektor nezíska práva správy, ani keď jeho vlastník je admin.
  7. Admin nevidí hodnoty tajomstiev (hesla, 2FA kľúče, kľúče konektorov) – nikdy sa nezobrazujú nikomu.

## Hĺbková analýza: rozšíriteľný model rolí a práv (22. 12. 2026; Martin schválil poistky aj maticu; len analýza, nič nenaprogramované ani spustené)
**Cieľ:** nový modul/komponent sa pridá bez prerábania matice, stránok kontroly práv ani existujúcich procedúr; admin ho dostane hneď, ostatné roly nič.

### 1. Dnešný stav (zistené v DB a kóde)
- `fn_ma_pravo(id, kod)`: právo platí, ak komponent je aktívny, používateľ aktívny, a právo je v aktívnej role (s platnosťou od-do) alebo v individuálnej výnimke `povolene = 1`; individuálne `povolene = 0` vyhráva nad všetkým. Je to jediné miesto rozhodovania v DB; procedúry ho volajú (default-deny).
- PHP číta práva cez `Prava.php` → `sp_pouzivatelia_efektivne_prava`; spoločný vstup je teda už jeden.
- **Nedostatky vzhľadom na nové požiadavky:** (a) admin má práva len cez riadky v `role_prava` – nové právo by dostal až po ručnom doplnení; (b) individuálne zakázanie (`povolene = 0`) by dokázalo odobrať právo aj adminovi, čo je v rozpore s „adminovi sa nedá nič odobrať"; (c) 2FA pri citlivých akciách je dnes pevne v procedúrach, nie v údajoch; (d) právo nemá typ akcie, takže matica nemá z čoho zostaviť stĺpce.

### 2. Registrácia nového modulu (jeden skript, idempotentný)
Nový modul sa zaregistruje jednou procedúrou `sp_komponent_registruj(kod, nazov, popis, definicie_prav)`, ktorú volá migračný skript modulu (nie web):
1. vloží/aktualizuje `komponenty` (kod, nazov, aktivny); opakované spustenie nič nezdvojí;
2. pre každé právo vloží/aktualizuje `prava` (kod `komponent.akcia`, nazov, `akcia` = vidi/prida/upravi/zmaze/osobitne, `poradie`, `vyzaduje_2fa`);
3. doplní **všetky práva do `role_prava` pre `admin`** (pomocná `sp_admin_dopln_prava`, volaná aj na konci registrácie, aby sa nikdy nerozišli);
4. ostatné roly nedostanú nič (predvolene zakázané);
5. zapíše audit `komponent.registruj` (kód a zoznam kódov práv, bez hodnôt).
Definícia modulu leží v súbore migrácie (kód → verzia v GitHube), nie je rozptýlená po stránkach. Odstránenie práva z definície ho nemaže automaticky, len ho označí neaktívnym (rola k nemu mohla byť priradená; zachová sa história a audit).

### 3. Matica sa zostaví sama
Procedúra `sp_matica_nacitaj(rola)` vráti všetky aktívne komponenty a ich práva zoradené podľa `poradie` s príznakom zaškrtnutia pre danú rolu. Stránka nekóduje žiadny modul: riadok = komponent, stĺpec podľa `akcia` (Vidí, Pridať, Upraviť, Zmazať), `osobitne` ide do posledného stĺpca ako zoznam. Chýbajúca akcia = šedá bunka (nevyplnená v definícii). Nový modul sa v matici objaví hneď po registrácii. `sp_role_prava_uloz(rola, verzia, zoznam práv)` uloží celú maticu v jednej transakcii; server overí závislosť (pridať/upraviť/zmazať vyžaduje vidi) a že pridávajúci sám také právo má.

### 4. Čo dostane admin, čo ostatné roly
- `admin`: všetko, **vynútené v `fn_ma_pravo`** (ak má používateľ aktívnu rolu `admin` s platnosťou, vráti 1 pre každé právo existujúceho aktívneho komponentu) – už nie len cez riadky v `role_prava`. Riadky v `role_prava` pre admina sa aj tak udržiavajú (zobrazenie v matici, jasné efektívne práva). Individuálne zakázanie sa na admina neuplatní; pokus o zakázanie admina `sp_pouzivatelia_...` odmietne.
- ostatné roly: nič, kým ich správca nezaškrtne (default-deny); nový komponent je pre ne neviditeľný.
- vypnutý komponent (`aktivny = 0`) vypne **všetky** jeho práva pre všetkých vrátane admina (jedinou výnimkou je modul „role a práva", ktorý sa vypnúť nesmie, aby sa dal zapnúť späť). Vypnutie vo webe vyžaduje čerstvé 2FA.

### 5. Dopad na databázu
- `prava`: nové stĺpce `akcia` ENUM, `poradie` SMALLINT, `vyzaduje_2fa` TINYINT(1), `aktivne` TINYINT(1) (zmenené kódy); doplniť existujúce riadky (`*.zobrazit` → vidi, `*.spravovat` → upravi…).
- `komponenty`: stĺpec `poradie`, `systemovy` TINYINT(1) (modul „pouzivatelia", „role", „nastavenia", „audit" sa nesmú vypnúť).
- `role`: `verzia`. `role_prava`: bez zmeny.
- Nové objekty: `sp_komponent_registruj`, `sp_admin_dopln_prava`, `sp_komponent_zapni_vypni`, `sp_matica_nacitaj`, `sp_role_prava_uloz`, `fn_vyzaduje_2fa(kod)`, `fn_ma_pravo` upravená (admin zaručene, deny len pre ne-adminov). Spoločný kód sa vynesie do funkcií podľa štandardu (napr. rozhodnutie „je admin" už existuje ako `fn_je_admin`; použije sa).
- Kódy práv: formát `komponent.akcia` (CHECK/validácia v registračnej procedúre: len malé písmená, číslice, `_` a `.`, max 80), jedinečné.
- Výkon: `fn_ma_pravo` sa volá často; pri desiatkach rolí a práv je to zanedbateľné, indexy `role_prava (id_role,id_prava)` a `prava.kod` už existujú.

### 6. Dopad na PHP (kontrola práv na jednom mieste)
Jedna trieda `Prava` (už existuje) so štyrmi metódami: `ma($kod)`, `vyzaduj($kod)` (HTTP 403 a audit pri zamietnutí), `vyzadujCerstve2fa($kod)` (ak `vyzaduje_2fa`, vyžiada nový kód; platnosť napr. 5 min z nastavenia) a `zoznam()` pre menu. Menu sa generuje z práv `vidi` aktívnych komponentov; stránka modulu nepotrebuje vlastné pravidlá. Každá stránka začína `Prava::vyzaduj('modul.akcia')`; rozhodnutie robí DB, PHP len skrýva tlačidlá (zobrazenie ≠ ochrana, procedúra sa vždy overí znova). Nový modul = nové súbory stránok + migrácia s registráciou, žiadna zmena v jadre ani v matici.

### 7. Migrácie a nasadenie
- Číslované migrácie SQL (013, 014…) a **migrácia modulu** `SQL/moduly/<modul>_registracia.sql` s volaním `sp_komponent_registruj`; spúšťa sa po schválení, s predchádzajúcou zálohou a testami.
- Evidencia verzie schémy (`schema_verzie`: číslo, názov, kedy, kto, kontrolný súčet) – aby sa dalo overiť, čo je na ktorom serveri nasadené (lokál vs. hosting), a nespustiť to dvakrát.
- Pri premenovaní starých práv (`*.spravovat` → `*.upravit`) sa v jednom kroku upravia procedúry, testy a PHP; staré kódy nezostávajú (dvojitá pravda by sa rozišla).
- Nasadenie na hosting: rovnaký skript, najprv záloha DB, FTPS, test po nasadení; registrácia je idempotentná, takže opakovanie neublíži.

### 8. Audit a testy
- Audit: registrácia komponentu, zapnutie/vypnutie, zmena sady práv roly (rozdiel pridané/odobrané kódy práv), priradenie/odobratie roly, zamietnutie prístupu (zhluk, nie každý pokus, aby sa audit nezahltil), neúspešné čerstvé 2FA.
- Testy (v transakcii s ROLLBACK): registrácia modulu je idempotentná; admin dostane nové právo bez zásahu; iná rola nie; vypnutý komponent = zamietnuté aj pre admina; deny sa na admina neuplatní, na iných áno; závislosť vidi↔upravit vynútená serverom; rola s právom, ktoré nemám, sa mi nepriradí; posledný správca sa neodoberie; matica obsahuje nový modul bez zmeny kódu; kód práva s neplatným tvarom sa odmietne; kontrola čerstvého 2FA podľa stĺpca; regresia všetkých existujúcich testov (49/51/52/39).

### 9. Riziká a ako ich pokryť
1. **Zakódované kódy práv v PHP/procedúrach sa rozídu s DB** → test prejde všetky kódy použité v zdrojoch (zoznam z grep) a overí ich existenciu v `prava`; chýbajúce právo = chyba testu.
2. **Admin má „všetko" aj pri chybe v definícii** (napr. nový modul s deštruktívnou akciou bez 2FA) → pravidlo: každá nevratná akcia musí mať `vyzaduje_2fa = 1`; test na registračných definíciách.
3. **Zámok správcu** (vypnutý komponent, zmazaná rola) → systémové komponenty a role sa nedajú vypnúť/zmazať; test.
4. **Eskalácia práv** (správca roly si pridá právo, ktoré nemá) → pridelené môže byť len to, čo sám má (admin má všetko); vlastné roly nemení.
5. **Rozsah roly s mnohými právami je neprehľadný** → v matici filter podľa modulu a súhrn „čo táto rola nesmie"; náhľad efektívnych práv používateľa pri viacerých rolách.
6. **Zmena definície práva (premenovanie kódu)** rozbije priradenia → kód práva je nemenný; zmena = nové právo + migrácia priradení.
7. **Súbeh úprav matice** → `verzia` roly a `KONFLIKT_ZMENY`.
8. **Zabudnutá registrácia na hostingu** (lokálne ide, na serveri nie) → `schema_verzie` + kontrola pri štarte/administrácii a test po nasadení.
9. **Zahltenie auditu** zamietnutiami → zlučovanie opakovaných zamietnutí (rovnaký používateľ + právo za minútu).
10. **AI konektor** → práva konektora sú prienik vlastníka a povolených práv konektora; pravidlo „admin má všetko" sa na typ `sluzobny` neuplatňuje.

### 10. Poradie prác (po schválení)
1. SQL 014: štruktúra (stĺpce `akcia/poradie/vyzaduje_2fa/aktivne`, `komponenty.poradie/systemovy`, `role.verzia`, `schema_verzie`), úprava `fn_ma_pravo`, `sp_komponent_registruj`, `sp_admin_dopln_prava`, zálohy a testy.
2. SQL 015: procedúry rolí, matica (`sp_role_*`, `sp_matica_nacitaj`, `sp_role_prava_uloz`, `sp_pouzivatelia_role_*`), nové práva modulov roly a pozvánky, premenovanie starých kódov.
3. PHP: `Prava::vyzaduj`/`vyzadujCerstve2fa`, generované menu, stránky číselník rolí a matica.
4. Až potom ďalšie moduly (hry, konektor, audit) len registráciou.

### Zobrazenie poistiek v matici (Martin, 22. 12. 2026)
- Poistky a pevne dané bunky sa v matici zobrazia **sivou a nedajú sa upraviť**: celý riadok práv roly `admin` (zaškrtnuté, zamknuté), práva systémových rolí, bunky bez zmyslu (napr. Upraviť/Zmazať pri audite) a bunky zablokované pravidlom (napr. Pridať/Upraviť/Zmazať, kým nie je zaškrtnuté Vidí; právo, ktoré prihlásený sám nemá).
- Sivá = prvok `disabled` + vysvetlenie pri nabehnutí/dotyku (dôvod, napr. „Správca má vždy všetko", „Audit sa nemení"); zaškrtnutá sivá = platí, nezaškrtnutá sivá = nedá sa povoliť. Aj mobilne čitateľné (dôvod pod riadkom, nie len tooltip) a nielen farbou (ikona zámku, kvôli prístupnosti).
- Ochrana je aj na serveri: procedúra `sp_role_prava_uloz` zamknuté bunky ignoruje/odmietne s kódom `PRAVO_ZAMKNUTE`, takže úprava požiadavky v prehliadači nič nezmení. Príznak zamknutia a dôvod vracia `sp_matica_nacitaj` (stĺpce `zamknute`, `dovod`), aby pravidlá boli na jednom mieste a nie v stránke.

### Otvorené otázky k hĺbkovej analýze (čakajú na Martinovu odpoveď; 22. 12. 2026, 15:57)
Odporúčania sú len návrh, nie rozhodnutie. 1) Platnosť čerstvého kódu 2FA pri citlivej akcii: pre každú akciu zvlášť (odporúčané) alebo časové okno? 2) Vypínanie komponentu vo webe s 2FA (odporúčané) alebo len migráciou? 3) Právo, ktoré zmizne z definície modulu: ostane neaktívne (odporúčané) alebo sa zmaže? 4) Premenovanie `spravovat` na `upravit` čistým prechodom bez starých kódov (odporúčané)? Do odpovede sa nič z toho neprogramuje.

### Výmena roly používateľovi (Martin, 22. 12. 2026; len zápis, nič naprogramované)
- Správca môže používateľovi **vymeniť rolu za inú** v detaile používateľa, **jedným krokom**: nová procedúra `sp_pouzivatelia_role_vymen(konajuci, id_pouzivatela, stara_rola, nova_rola, verzia)` odoberie starú a priradí novú v jednej transakcii (buď prebehne celé, alebo nič; nikdy stav „bez roly" ani „s oboma"). Právo: `role.priradit`; priradenie roly `admin` len správca.
- **Audit** zapíše starú aj novú rolu (kódy, nie osobné údaje), kto zmenil a koho.
- **Poistky platia:** vlastnú rolu nemení; nesmie ostať systém bez aktívneho správcu (výmena poslednej admin roly za inú sa odmietne); nepridelí rolu s právami, ktoré sám nemá; neexistujúca, neaktívna alebo rovnaká rola sa odmietne; používateľ typu `sluzobny` nedostane rolu admin; súbežná zmena = `KONFLIKT_ZMENY`.
- **Nová rola platí hneď, aj pre práve prihláseného:** práva sa nekešujú v relácii (`Prava::moje` ich pri každej požiadavke číta z databázy) a procedúry volajú `fn_ma_pravo`, takže najbližšia požiadavka používateľa už používa nové práva; nie je potrebné odhlásenie. Citlivé akcie s čerstvým 2FA ostávajú.
- Tlačidlo „Zmeniť rolu" v detaile používateľa je jedna z akcií pri zozname rolí (vedľa „Pridať rolu" a „Odobrať"); pri viacerých rolách sa vymení vybraná.
- Test: výmena prebehne atómovo (pri chybe nová rola nevznikne ani stará nezanikne), audit obsahuje obe roly, posledný správca a vlastná rola odmietnuté, práva sa u používateľa zmenia okamžite.

### Oznámenie e-mailom pri zmene roly (Martin, 22. 12. 2026; len zápis, nič naprogramované)
- Pri výmene (aj pridaní/odobratí) roly je zaškrtávacie políčko **„Poslať používateľovi oznámenie e-mailom"**; správca ho môže zaškrtnúť a oznámenie sa odošle hneď po uložení zmeny. Predvolene odporúčam zaškrtnuté (používateľ sa dozvie o zmene práv), správca ho môže vypnúť.
- Odosiela sa z `noreply@rodina-ml.com` (SMTP cez Exoweb, už otestované), na overený e-mail používateľa; účet s neoverenou adresou, deaktivovaný alebo typu `sluzobny` oznámenie nedostane (zmena sa uloží a v audite je poznámka „oznámenie neodoslané: dôvod").
- **Obsah:** meno používateľa, stará a nová rola (zobrazené názvy), čas zmeny a veta „ak ste túto zmenu nečakali, kontaktujte správcu". Bez hesiel, kľúčov, zoznamu práv a bez odkazov s tokenmi; prípadný odkaz len na prihlasovaciu stránku.
- **Zmena roly platí aj keď e-mail zlyhá:** zmena v databáze je hotová pred odoslaním (e-mail sa posiela až po úspešnom COMMIT, nikdy v transakcii). Zlyhanie sa zapíše do auditu (`rola.oznamenie` s výsledkom, bez textu správy a bez adresy) a správcovi sa zobrazí upozornenie „Rola zmenená, oznámenie sa nepodarilo odoslať". Bez nekonečných opakovaní; najviac jeden opakovaný pokus (fronta/cron neskôr).
- **Ochrana:** hlavičky sa čistia (žiadne nové riadky v údajoch), obsah sa vždy escapuje, limit odoslaní na používateľa a hodinu (proti zneužitiu na záplavu e-mailov), adresa príjemcu sa berie z databázy, nie z formulára.
- **Podmienka nasadenia:** odosielanie e-mailov z webu je zatiaľ **VYPNUTÉ** do nasadenia na hosting; lokálne sa oznámenie zapíše do `logy/posta_lokalna.log` (rovnako ako ostatné e-maily). Zapnutie až po schválení Martinom.
- Test: políčko vypnuté = žiadny e-mail; zapnuté = správa v lokálnom logu so starou aj novou rolou a bez citlivých údajov; výpadok SMTP nezruší zmenu roly a zapíše sa do auditu; neoverený e-mail = oznámenie sa nepošle.

### Dotaz na oznámenie pri potvrdení zmien (Martin, 22. 12. 2026; nahrádza predvolené políčko; len zápis)
- Namiesto predvolene zaškrtnutého políčka sa **pri potvrdení zmien zobrazí dotaz „Poslať používateľovi oznámenie e-mailom?" s voľbami Áno / Nie** (bez predvolenej voľby, správca musí vybrať vedome; tlačidlo Potvrdiť sa aktivuje až po voľbe).
- Platí pre **potvrdzovanie zmien používateľa vo všeobecnosti** (zmena roly, deaktivácia/aktivácia, zmena údajov, reset 2FA, odhlásenie zariadení), nielen pre rolu. Dotaz sa nezobrazí, ak oznámenie nemá zmysel (neoverený e-mail, deaktivovaný alebo služobný účet) – vtedy sa uvedie „oznámenie nie je možné: dôvod".
- Voľba sa uloží v jednom kroku so zmenou; „Nie" = e-mail sa neodošle, aj to sa zapíše do auditu (`oznamenie: nie`). Obsah, ochrana a pravidlá zlyhania e-mailu ostávajú podľa predchádzajúcej časti (zmena platí aj pri zlyhaní, e-mail až po COMMIT, odosielanie z webu zatiaľ vypnuté).
- Otázka na Martina: či sa dotaz má zobraziť pri každej zmene, alebo len pri zmenách, ktoré sa používateľa týkajú (rola, deaktivácia, reset 2FA); pri drobných úpravách údajov správcom navrhujem dotaz tiež zobraziť, aby nikoho nikto nezaskočil.

### Obsah e-mailu o zmene roly: rola a platné oprávnenia (Martin, 22. 12. 2026; mení skorší bod „bez zoznamu práv"; len zápis)
- E-mail obsahuje **detail: aká je nová rola (všetky aktuálne roly používateľa) a aké oprávnenia sú po zmene platné** – výsledné efektívne práva (po zohľadnení viacerých rolí, platnosti od-do, individuálnych výnimiek a vypnutých komponentov) zo `sp_pouzivatelia_efektivne_prava`, nie len právo jednej roly.
- Zobrazenie: **zrozumiteľné názvy po moduloch** (napr. „Používatelia: zobraziť, pozývať"), nie interné kódy. Údaje berie procedúra z `komponenty.nazov` a `prava.nazov`, takže nový modul sa v e-maile objaví sám. Pri starej role sa uvedie aj čo sa zmenilo (pribudlo/ubudlo), ak je to užitočné.
- Dĺžka: moduly bez práv sa neuvádzajú; pri roli správca sa napíše „všetky oprávnenia" namiesto výpisu. Text je aj ako obyčajný text (nielen HTML), čitateľný na mobile.
- Stále platí: **žiadne heslá, kľúče, tokeny ani odkazy s tokenmi**; všetky hodnoty sa escapujú; príjemca z databázy; e-mail až po COMMIT; zmena platí aj pri zlyhaní odoslania; odosielanie z webu je zatiaľ VYPNUTÉ a lokálne ide do `logy/posta_lokalna.log`.
- Do auditu ide len informácia, že oznámenie bolo/nebolo odoslané (bez zoznamu práv a bez textu správy).
- Test: e-mail obsahuje nové aj ostatné platné roly a práva v mene modulov, neobsahuje kódy práv ani citlivé údaje; používateľ s viacerými rolami dostane zjednotený zoznam; deny výnimka sa v zozname neobjaví; správca = „všetky oprávnenia".

## Štandard: všetky texty sú v databázovej tabuľke, nie v kóde (Martin, 22. 12. 2026; len návrh, nič nenaprogramované ani spustené)
**Rozsah:** texty stránok, nadpisy, popisy polí, tlačidlá, hlášky a chyby, e-maily (predmet aj telo), názvy modulov a práv (už sú v `komponenty.nazov`/`prava.nazov`, ostávajú tam a nepripisujú sa druhýkrát). Mimo rozsahu: technické texty (kódy chýb procedúr, názvy stĺpcov, logy, komentáre v kóde, kódy práv).
**Dnešný stav:** 32 súborov PHP; reťazce sú najmä v `src\pouzivatelia\*` (Overenie, Dvojfaktor, Prihlasenie, Heslo, Nastavenie2fa, ZapamatanieZariadenia), `src\jadro\*` (Db, Relacia, zaklad) a v `sablony\*`; k tomu `bin\instalacia_admin.php`.

### 1. Tabuľka `texty`
| stĺpec | typ | NULL | unikátnosť / predvolené |
|---|---|---|---|
| id | INT UNSIGNED AUTO_INCREMENT | NOT NULL | PK |
| id_komponenty | INT UNSIGNED | NOT NULL | FK `komponenty` (modul, kam text patrí; filter a práva podľa modulu) |
| kluc | VARCHAR(100) | NOT NULL | formát `modul.stranka.prvok`, malé písmená, číslice, `_`, `.`; UNIQUE spolu s `jazyk` |
| jazyk | CHAR(2) | NOT NULL | predvolené `sk`; pripravené na ďalšie jazyky (zatiaľ len sk) |
| typ | ENUM('text','email_predmet','email_telo','hlaska','chyba') | NOT NULL | podľa neho sa určí escapovanie a limity |
| text | TEXT | NOT NULL | aktuálna hodnota (obyčajný text; HTML sa neukladá) |
| predvoleny_text | TEXT | NOT NULL | pôvodná hodnota z migrácie (návrat na predvolené jedným klikom) |
| parametre | VARCHAR(255) | NULL | povolené zástupné symboly, napr. `meno,rola` (whitelist) |
| max_dlzka | SMALLINT UNSIGNED | NOT NULL | predvolené 500; stránka a procedúra ju vynútia |
| popis | VARCHAR(255) | NULL | kde sa text používa (pre správcu) |
| aktivny | TINYINT(1) | NOT NULL | predvolené 1 |
| verzia | INT UNSIGNED | NOT NULL | predvolené 1; optimistické zamykanie (`KONFLIKT_ZMENY`) |
| zmenene_o | DATETIME | NULL | |
| id_pouzivatelia_zmenil | INT UNSIGNED | NULL | FK, ON DELETE SET NULL |
Dôležité: **kľúče vytvára len migrácia** (kód ich pozná), správca upravuje len hodnotu; preto v matici práv modul „Texty" má len `Vidí` a `Upraviť` (Pridať/Zmazať sivé = nemá zmysel). Pre históriu zmien sa neukladá celé telo do auditu (len kľúč a čísla verzií).

### 2. Čítanie a ukladanie (len whitelistované procedúry)
- `sp_texty_nacitaj(jazyk, predpona_klucov)` – vráti dvojice kľúč/hodnota pre stránku naraz (jedno volanie na požiadavku, nie na každý text); bez práva, lebo ide o verejné texty (aj prihlasovacia stránka); nič citlivé v tabuľke nie je.
- `sp_texty_zoznam(konajuci, filter, strana)` – správcovi (právo `texty.vidi`), max 100 riadkov.
- `sp_texty_uloz(konajuci, id, nova_hodnota, verzia)` – právo `texty.upravit`; validácia dĺžky a zástupných symbolov (iba povolené z `parametre`, žiadne iné `{…}`), odmietne HTML značky v textoch typu text/hlaska, audit (kľúč, verzia, bez hodnôt), `KONFLIKT_ZMENY`.
- `sp_texty_obnov_predvoleny(konajuci, id, verzia)` – návrat na `predvoleny_text` (právo `texty.upravit`).
- Pridať do `Db::POVOLENE`. Spoločný kód (kontrola práva, audit) cez existujúce `fn_ma_pravo` a `sp_audit_zapis`.

### 3. PHP: jedno miesto prístupu
Trieda `Hsh\Jadro\Texty`: `Texty::nacitaj('prihlasenie.')` raz na stránku, potom `Texty::t('prihlasenie.nadpis')` a `Texty::t('overenie.vitaj', ['meno' => $meno])`. **Výstup je vždy escapovaný** (`htmlspecialchars`), zástupné symboly sa dosadzujú až po escapovaní hodnoty parametra, takže meno používateľa nemôže vložiť značky ani zmeniť text. Žiadne `eval`, žiadne šablóny s kódom. V e-mailoch sa dosádza do obyčajného textu; hlavičky sa čistia od nových riadkov.

### 4. Náhradné hodnoty a výpadky (fallback)
1. Chýbajúci kľúč v DB → použije sa vstavaná záložná veta z kódu (len pre **kritické** texty: prihlásenie, všeobecná chyba, „služba nedostupná") + zápis do logu „chýba text <kľúč>"; v lokálnom vývoji sa namiesto textu zobrazí `[chýba: kľúč]`, aby chyba bola vidieť.
2. Databáza nedostupná → kód nemá čo zobraziť okrem jednej pevnej vstavanej stránky „Služba je dočasne nedostupná" (jediný text, ktorý zostáva v kóde, ak DB nejde).
3. Neplatná hodnota (prázdna, nad limit) → procedúra ju neuloží; pri načítaní sa prázdny text nahradí `predvoleny_text`.
4. Jednotnosť bezpečnostných hlášok: správca **nemôže** rozlíšiť „zlé meno" od „zlé heslo" – prihlasovacia chyba je jeden kľúč; rovnako zámok a neoverený e-mail majú tú istú všeobecnú hlášku (pravidlo A). Text sa dá meniť, počet variantov nie.

### 5. Výkon a vyrovnávacia pamäť
Jedno volanie `sp_texty_nacitaj` na požiadavku (desiatky riadkov); voliteľne krátka vyrovnávacia pamäť na požiadavku/APCu s platnosťou podľa `verzia` – po uložení správcom sa zruší. Na hostingu sa zapne až po meraní.

### 6. Úprava správcom
Stránka „Texty": zoznam podľa modulu, hľadanie, filter „zmenené oproti predvolenému", úprava v jednom formulári s náhľadom (escapovaným), zobrazenie povolených zástupných symbolov, počítadlo znakov, tlačidlo „Obnoviť predvolený". Oprávnenia: `texty.vidi`, `texty.upravit` (admin automaticky; ostatné roly predvolene nič). Texty typu e-mail pri uložení vyžadujú čerstvý kód 2FA (nesprávny e-mail môže uviesť v omyl), ostatné nie. Zmena platí hneď.

### 7. Presun existujúcich textov (postup)
1. **Inventúra:** skript prejde `src\` a `sablony\`, vypíše reťazce s diakritikou/slovenským textom mimo komentárov; výsledok sa skontroluje ručne a rozdelí na „text pre používateľa" a „technické".
2. **Pomenovanie kľúčov** podľa modulu a stránky (`prihlasenie.nadpis`, `prihlasenie.chyba_vseobecna`, `dvojfaktor.pole_kod`, `email.zmena_roly.predmet` …).
3. **Migrácia SQL 016** (návrh, na schválenie): vloží všetky kľúče s textom aj `predvoleny_text`, aj nový komponent `texty` s právami; zálohy pred spustením, idempotentné (`INSERT … ON DUPLICATE KEY` bez prepisu upravených hodnôt).
4. **Úprava kódu po jednom module** (prihlásenie → 2FA → heslá → overenie e-mailu → úvod), po každom module test; reťazce nahradí `Texty::t()`.
5. **Test úplnosti:** (a) každý kľúč použitý v kóde existuje v DB; (b) každý kľúč v DB je použitý v kóde alebo je označený neaktívny (nezostane mŕtvy text); (c) zástupné symboly v texte zodpovedajú `parametre`; (d) text s HTML sa neuloží; (e) výstup je escapovaný aj pri úmyselne zlom mene používateľa; (f) regresia existujúcich testov (49/51/52/39/15).
6. Nové moduly (správa rolí, matica, e-mail o zmene roly) sa od začiatku píšu s kľúčmi, žiadny nový reťazec do kódu.

### 8. Riziká
- **Správca vloží zavádzajúci text** (napr. falošná výzva na zadanie hesla) → texty sú len obyčajný text bez odkazov a HTML, e-mailové texty s 2FA, zmeny v audite s kľúčom a verziou.
- **XSS** cez texty alebo parametre → vždy escapovanie na výstupe, žiadne HTML v hodnote, whitelist zástupných symbolov.
- **Chýbajúci text pri výpadku/prvom nasadení** → fallback pre kritické texty, test úplnosti, migrácia vkladá všetko naraz.
- **Rozchod DB a kódu** (kľúč premenovaný len na jednej strane) → test úplnosti; kľúč je nemenný, zmena = nový kľúč + migrácia.
- **Dlhé stránky = veľa dotazov** → jedno volanie na stránku, voliteľne cache.
- **Viac jazykov neskôr** → už teraz stĺpec `jazyk` a UNIQUE (`kluc`, `jazyk`), zatiaľ len `sk`.

### 9. Otvorené otázky pre Martina
1. Majú sa názvy modulov a práv ostať v `komponenty`/`prava` (odporúčané, jedna pravda), alebo sa presunú do `texty`?
2. Majú sa e-mailové texty upravovať vo webe s čerstvým 2FA (odporúčané), alebo len migráciou?
3. Zavedieme viac jazykov neskôr (stĺpec už pripravený), alebo zostane len slovenčina?
4. Presun existujúcich textov robiť hneď (pred stránkami rolí) alebo po nich? Odporúčam hneď, aby nové stránky už texty v tabuľke mali.

### Doplnenie k tabuľke textov: bubliny (tooltipy a kontextová nápoveda) (Martin, 22. 12. 2026; len návrh)
- **Bubliny sú v tej istej tabuľke `texty`**: nový typ `bublina` (ENUM sa rozšíri), kľúč `modul.stranka.prvok.napoveda` (pripája sa k kľúču prvku, napr. `prihlasenie.heslo` + `prihlasenie.heslo.napoveda`). Pravidlá ako pri ostatných textoch: obyčajný text bez HTML, limit dĺžky (odporúčam 300 znakov), escapovanie, kľúče len z migrácie, úprava správcom, `predvoleny_text`, fallback. Pri prvku bez bubliny sa nič nezobrazí (bublina je voliteľná, nie kritická).
- **Dôležité informácie nesmú byť len v bubline.** Pravidlo: bublina je doplnok („prečo to pýtame", „v akom tvare"), nie jediný zdroj. Všetko, čo používateľ potrebuje na úspešné vyplnenie (formát, minimálna dĺžka hesla, čo sa stane po akcii, upozornenie na nevratnú akciu, chybová hláška) je v **trvalom texte** (popis pri poli `pomocny_text`, hláška, potvrdzovací text). Test úplnosti to kontroluje pre povinné polia.
- **Mobil a klávesnica (bez myši):** bublina sa otvára **ťuknutím alebo klávesom** na malú ikonu „?" vedľa popisku (tlačidlo `<button type="button">`, nie hover). Ťuknutím sa otvorí/zavrie panel pod poľom (nie vznášajúce okno, ktoré uteká mimo obrazovky), druhé ťuknutie, tlačidlo „Zavrieť" alebo kláves Esc ho zatvorí, otvorená je vždy najviac jedna. Prístupnosť: `aria-expanded`, `aria-controls`, panel `role="note"` s textom v DOM (čítačka ho prečíta), dostatočná veľkosť cieľa (min. 44 px), kontrast, nie je závislé od farby. Pri myši môže hover zobraziť to isté, ale vždy ide aj klikom (hover nikdy nie je jediná cesta). Funguje bez JavaScriptu ako rozbaľovací prvok `<details>/<summary>` (základ), JS len pridáva Esc a zatváranie ostatných; CSP bez inline skriptov (súbor skriptu z vlastného zdroja).
- **Matica práv a bubliny:** názvy a popisy práv v matici majú vysvetlenie rovnakým spôsobom (ikona „?" s dôvodom zámku pod riadkom, už navrhnuté).
- **PHP:** `Texty::bublina('prihlasenie.heslo')` vráti hotový, escapovaný HTML úryvok (tlačidlo + panel s unikátnym id); jediné miesto, kde sa bublina generuje, aby sa správala všade rovnako.
- **Test:** bublina je escapovaná; všetky `.napoveda` kľúče majú rodičovský kľúč; ikona má `aria-*` atribúty; text dôležitého pravidla (napr. minimálna dĺžka hesla) je v trvalom texte, nie len v bubline; panel sa zatvára Esc.

## Rozhodnutia Martina (22. 12. 2026, 16:07: „vsetko ano"; len zápis, nič naprogramované ani spustené)
**Texty (priama odpoveď na 4 otázky):** 1) názvy modulov a práv ostávajú v `komponenty`/`prava` (jedna pravda); 2) e-mailové texty sa upravujú vo webe s čerstvým 2FA; 3) zatiaľ len slovenčina (stĺpec `jazyk` pripravený); 4) existujúce texty sa presunú **pred** stránkami rolí.
**Rozšírenie na skôr otvorené otázky (výklad koordinátora, Martin môže opraviť):** hĺbková analýza rolí – 1) čerstvý kód 2FA platí zvlášť pre každú citlivú akciu, 2) komponent sa vo webe vypína s 2FA, 3) právo, ktoré zmizne z definície modulu, ostane neaktívne, 4) čistý prechod `spravovat` → `upravit` bez starých kódov; dotaz na e-mailové oznámenie sa zobrazuje pri **každej** zmene používateľa (bez predvolenej voľby).
**Poradie prác (nič sa nespúšťa bez ďalšieho schválenia konkrétneho SQL):**
1. Inventúra a kľúče textov, SQL 014 pre `texty` (tabuľka, procedúry, komponent a práva `texty.vidi/upravit`, typy text/hlaska/bublina/email), potom SQL 015 migrácia textov; úprava kódu po moduloch s testami.
2. SQL 016: štruktúra rolí a matice (`prava.akcia/poradie/vyzaduje_2fa/aktivne`, `komponenty.poradie/systemovy`, `role.verzia`, `schema_verzie`, `fn_ma_pravo` s garanciou admina), `sp_komponent_registruj`, procedúry rolí, matica, výmena roly, e-mail o zmene roly.
3. PHP: trieda `Texty` (vrátane bublín), `Prava::vyzaduj`/`vyzadujCerstve2fa`, stránky číselník rolí, matica, detail používateľa.
(Čísla SQL sa môžu posunúť podľa skutočného poradia; pred každým spustením: ukážka SQL, záloha, testy.)

### Rola „Editor textov a vzhľadu správ" (Martin, 22. 12. 2026; len zápis, nič naprogramované)
Výklad: editor upravuje **texty** (stránky, hlášky, bubliny, e-mailové texty) a **vzhľad e-mailových správ** (šablóna: hlavička, päta, farby, logo, rozloženie). Ak Martin myslí aj vzhľad webu (CSS/témy), rozšíri sa o komponent „Vzhľad webu" s rovnakými zásadami; zatiaľ nie je v pláne.
**Rola:** nová nesystémová rola `editor_textov` (vytvorí správca z číselníka, nie je pridelená nikomu predvolene); správca ju má implicitne, lebo má všetko.

**Práva v matici (nový komponent `vzhlad_sprav` popri `texty`):**
| modul | Vidí | Pridať | Upraviť | Zmazať | Osobitné |
|---|---|---|---|---|---|
| Texty (`texty`) | ✔ | — (kľúče len migrácia) | ✔ (okrem e-mailových textov, viď nižšie) | — | obnoviť predvolený text |
| Vzhľad správ (`vzhlad_sprav`) | ✔ | — (šablóny len migrácia) | ✔ (obsah šablóny v povolených prvkoch) | — | náhľad, skúšobný e-mail sebe, obnoviť pôvodnú šablónu |
- Odporúčanie pre citlivé typy: **e-mailové texty a šablóna správ vyžadujú čerstvý kód 2FA pri uložení** (už rozhodnuté pre e-mailové texty); bežné texty stránok a bubliny bez 2FA. Technicky: `prava.vyzaduje_2fa` na právach `texty.upravit_email` a `vzhlad_sprav.upravit`; preto sa `texty.upravit` rozdelí na `texty.upravit` (stránky, hlášky, bubliny) a `texty.upravit_email`.

**Šablóna správ – čo editor smie:** text a poradie blokov z pevnej sady (nadpis, odsek, tlačidlo-odkaz na prihlasovaciu stránku, päta), farby z povolenej palety a písmo z bezpečného zoznamu, logo z vlastného úložiska (nahranie až neskôr, zatiaľ pevné), zástupné symboly z whitelistu (`{meno}`, `{rola}`, `{prava}`, `{cas}`).
**Čo editor nesmie (vynúti server, nielen formulár):**
- vložiť skript, HTML značky mimo povolenej sady, `style`/`on…` atribúty, formuláre, iframe, obrázky z cudzích adries (sledovacie pixely);
- vložiť **cudzí odkaz** – jediný povolený odkaz je na prihlasovaciu stránku našej domény (fixná adresa z nastavenia), nikdy odkaz s tokenom; zákaz zmeniť adresu odosielateľa, predmet mimo kľúča, príjemcu či hlavičky;
- meniť zástupné symboly mimo whitelistu ani odstrániť povinné časti (upozornenie „ak ste zmenu nečakali, kontaktujte správcu", identifikácia odosielateľa);
- upravovať texty bezpečnostných hlášok tak, aby rozlíšil dôvod zlyhania prihlásenia (jednotnosť), ani texty právnych oznámení (GDPR) bez práva `pouzivatelia.gdpr`;
- vidieť alebo meniť heslá, kľúče, nastavenia systému, používateľov a roly, audit; nemá prístup k odosielaniu e-mailov okrem skúšobného sebe.

**Náhľad a skúška:** náhľad sa vykreslí na serveri s ukážkovými údajmi v izolovanom rámci bez skriptov (sandbox, CSP), skúšobný e-mail ide **len na vlastný overený e-mail editora**, s označením „SKÚŠOBNÝ", limit napr. 5 za hodinu; odosielanie z webu je zatiaľ vypnuté, lokálne ide skúška do `logy/posta_lokalna.log`.
**Obnovenie pôvodného:** `predvoleny_text` / pôvodná šablóna z migrácie jedným klikom (s potvrdením), zmena je verzovaná (`verzia`, `KONFLIKT_ZMENY`) a ide do auditu (kľúč, verzie, kto; bez obsahu).
**Dopad na návrh:** tabuľka `texty` má typy `email_predmet`/`email_telo`; šablóna správ sa uloží do tabuľky `sablony_sprav` (id, kod, id_komponenty, hlavicka, paticka, paleta, verzia…, obsah v obmedzenej sade prvkov, nie surové HTML) – detail pri príprave SQL; test: pokus o vloženie skriptu, cudzieho odkazu alebo nepovoleného symbolu sa odmietne, náhľad nevykoná skript, skúšobný e-mail ide len editorovi.

### Do budúcnosti: nastaviteľný vzhľad webu (Martin, 22. 12. 2026; len zápis, nič naprogramované)
**Rozsah:** štýly a komponenty webu, fonty, farby, tmavý/svetlý režim aj „podľa systému" (a podobné voľby). Rozširuje rolu „Editor textov a vzhľadu správ" na „Editor textov a vzhľadu".
**Bezpečnostný princíp:** nikto nezadáva voľné CSS ani skripty. Vzhľad = **sada hodnôt z povolených volieb** (design tokens), z ktorých server vygeneruje CSS. Hodnota mimo povoleného zoznamu sa odmietne (farba len vo formáte `#rrggbb`, písmo len zo zoznamu, veľkosť v rozsahu, režim z `svetly|tmavy|system`). Žiadne `url()`, `@import`, `expression`, vlastné fonty z cudzích adries; písma vlastné (z nášho servera) alebo systémové; CSP ostáva prísne (bez inline štýlov a skriptov, štýl v súbore z vlastného zdroja).
**Úrovne nastavenia:**
1. **Téma webu (správca/editor):** predvolená paleta (farby pozadia, textu, zvýraznenia, chýb), písmo, základná veľkosť, zaoblenie a odsadenie; každá téma má svetlú aj tmavú variantu. Overenie kontrastu (WCAG AA) pri uložení – neprejde = odmietnuté s dôvodom.
2. **Voľba používateľa (môj profil):** režim svetlý / tmavý / podľa systému (`prefers-color-scheme`), veľkosť písma; uloží sa k účtu (alebo len v prehliadači pre neprihlásených). Nezávisí od práv.
3. **Komponenty:** tlačidlá, polia, bubliny, tabuľka, matica práv, hlášky dostanú vzhľad výlučne z tokenov; nový komponent sa len pripojí na existujúce tokeny, bez prerábania témy.
**Dátový návrh (rozšíriteľný):** tabuľka `temy` (id, kod, nazov, aktivna, predvolena, verzia) a `temy_hodnoty` (id, id_temy, token, variant `svetly|tmavy`, hodnota; UNIQUE (id_temy, token, variant)); zoznam povolených tokenov a ich typov/rozsahov je v tabuľke `temy_tokeny` (kod, typ `farba|pismo|velkost|volba`, povolene hodnoty/rozsah) – nový token sa pridá migráciou, validácia sa riadi ňou. Používateľská voľba: stĺpec/tabuľka nastavení používateľa (režim, veľkosť). Čítanie cez whitelistované procedúry; PHP vygeneruje jeden súbor CSS (premenné `--farba-…`), vyrovnávacia pamäť podľa `verzia`.
**Práva (nový komponent `vzhlad_webu`, registrovaný rovnako ako ostatné moduly):** Vidí (zobraziť tému a náhľad), Upraviť (zmeniť hodnoty tokenov), osobitné: náhľad témy, aktivovať tému, obnoviť pôvodnú tému. Pridať/Zmazať tému: len správca (osobitné), predvolená téma sa nedá zmazať. Aktivácia témy pre všetkých a zmena bezpečnostne citlivých tokenov (napr. farby chýb a upozornení, ktoré by mohli zakryť výstrahu) vyžaduje čerstvé 2FA. Admin má všetko; editor len podľa matice; ostatné roly nič. Moduly dostanú vzhľad automaticky z tokenov (nič sa neprerába).
**Poistky:** náhľad v izolovanom rámci; vždy zostáva čitateľný kontrast pre chybové a bezpečnostné hlášky (pevné minimum, editor ho nezníži); jedna téma je „núdzová" (vstavaná v kóde, použije sa pri chybnej alebo nedostupnej téme); zmena je verzovaná a auditovaná (token, verzia, kto; bez obsahu); obnovenie pôvodnej témy jedným krokom.
**Testy (pri realizácii):** neplatná farba/písmo/rozsah sa odmietne; `url()`/`@import` v hodnote sa odmietne; kontrast pod AA sa odmietne; CSP bez inline; núdzová téma pri chybe; tmavý režim „podľa systému" reaguje na `prefers-color-scheme`; používateľská voľba sa uplatní bez práva; nový komponent používa tokeny.
**Poradie:** až po textoch a rolách (SQL 014+); návrh tabuliek sa spresní pri príprave.

### Predvolený vs. osobný vzhľad (Martin, 22. 12. 2026; spresnenie budúceho modulu; len zápis)
- **Správca nastavuje predvolený vzhľad webu** (aktívna téma, komponent `vzhlad_webu`, právo Upraviť/aktivovať; citlivé zmeny s čerstvým 2FA). Platí pre všetkých, kým si používateľ nezvolí vlastný, aj pre neprihlásených.
- **Používateľ si nastaví osobný vzhľad** v „Môj profil" len z povolených volieb, ktoré správca sprístupní (režim svetlý/tmavý/podľa systému, veľkosť písma, výber z povolených tém a písem; farby len ak ich správca povolil). Nepotrebuje právo, platí len pre jeho účet.
- **Poradie platnosti (prekrytie):** núdzová téma (vstavaná) < predvolený vzhľad správcu < osobný vzhľad používateľa; pevné bezpečnostné minimá (kontrast chýb a výstrah) platia vždy a osobná voľba ich nezníži. Osobná voľba prekrýva len tie tokeny, ktoré správca označil ako „používateľ môže meniť" (`temy_tokeny.pouzivatel_meni`).
- **Návrat na predvolený:** tlačidlo „Obnoviť predvolený vzhľad" zmaže osobné hodnoty jedným krokom (aj pre jednu skupinu, napr. len písmo). Ak správca zmení predvolenú tému, používateľ bez osobných hodnôt ju dostane hneď; osobné hodnoty zostanú, kým ich nezruší. Ak správca voľbu neskôr zakáže, osobná hodnota sa ignoruje (neplatná sa nepoužije) a platí predvolená.
- **Dáta:** osobné hodnoty v tabuľke napr. `pouzivatelia_vzhlad` (id, id_pouzivatelia, token, hodnota; UNIQUE (id_pouzivatelia, token); ON DELETE CASCADE; validácia rovnakou procedúrou ako pri téme); čítanie cez whitelistované procedúry (`sp_vzhlad_nacitaj` vráti zlúčený výsledok), CSS sa generuje z výsledku, vyrovnávacia pamäť podľa verzie témy a používateľa. Bez voľného CSS/skriptov, hodnoty len z `temy_tokeny`.
- **Ukladanie pre neprihlásených:** len v prehliadači (cookie/úložisko s nenazývaným kľúčom `vzhlad`, nič citlivé, SameSite, bez osobných údajov), po prihlásení sa ponúkne uložiť do účtu.
- **Testy:** osobná hodnota prekryje predvolenú len pre povolený token; neplatná/zakázaná sa ignoruje; obnovenie vráti predvolený; zmena predvolenej sa prejaví u používateľa bez osobných hodnôt; bezpečnostné minimá kontrastu platia aj pri osobnej voľbe; cudzí používateľ nemôže čítať ani meniť osobný vzhľad iného.

**SQL 014 (návrh 22. 12. 2026, nespustené):** `SQL\014_navrh_texty.sql` – tabuľka `texty` (+ komponent a 3 práva `texty.vidi/upravit/upravit_email`), `fn_texty_symboly_ok`, `sp_texty_over_upravu`, `sp_texty_nacitaj/zoznam/uloz/obnov_predvoleny`. Čaká na Martinovu kontrolu.

## Registrácia bez pozvánky (Martin 22. 12. 2026: „treba pocitat aj z registraciou bez pozvanky do buducna admin nastavy“)
Návrh, zatiaľ nič nie je v databáze ani v kóde:
- **Zapína správca** v nastaveniach webu (s 2FA), predvolene vypnutá. Vypnutá = stránka bez pozvánky ukáže len, že registrácia je na pozvánku. Prepínač stráži aj databáza, nielen stránka.
- **E-mail zadáva cudzí návštevník**, preto je odpoveď vždy rovnaká, či účet existuje alebo nie („ak je adresa voľná, poslali sme na ňu odkaz“). Majiteľ existujúceho účtu dostane e-mail, že sa niekto pokúsil o registráciu.
- **Najprv overenie e-mailu, až potom účet:** z odkazu v e-maile sa otvorí ten istý formulár ako z pozvánky (meno, heslo, 2FA). Kontrola obsadeného mena je tak dostupná len overenej adrese. Využije sa hotový registračný formulár aj postup pozvánky.
- **Limity** na adresu IP, na e-mail a celkový denný strop; ochrana pred robotmi bez cudzích sledovacích služieb. Voliteľne schválenie účtu správcom.
- Nový účet dostane len základnú rolu.

## Rola „Návštevník“ = neprihlásený (Martin 22. 12. 2026: „ano“)
Schválené zaradenie do plánu, v databáze ani v kóde zatiaľ nič nie je:
- **Systémová rola** v matici práv, nedá sa zmazať, vypnúť ani priradiť používateľovi. Predvolene nevidí nič.
- **Správca jej povolí len čítanie** (práva s akciou `vidi`) vybraných modulov, napríklad zoznam hier a pravidlá. Ostatné políčka sú v matici sivé a zamknuté a stráži to aj databáza.
- **Nikdy nie moduly** Používatelia, Nastavenia webu a Texty: návštevník ich nedostane ani na čítanie (osobné údaje, zabezpečenie). Na právach treba príznak, či sa smú dať návštevníkovi, predvolene nie.
- **Kontrola práva** pre neprihláseného pôjde cez vlastnú funkciu; `fn_ma_pravo` s prázdnym používateľom ostáva vždy zamietnuté.
- Zmena vyžaduje čerstvý kód 2FA a zapisuje sa do auditu, tak ako pri iných rolách.
- Robiť spolu s prvým verejným modulom (hry), dovtedy nemá čo sprístupniť. Zmeny databázy najprv ukázať.

## Spôsob druhého overenia podľa roly (Martin 22. 12. 2026: „to som myslel“)
Schválené zaradenie do plánu, v databáze ani v kóde zatiaľ nič nie je:
- V číselníku rolí má každá rola jeden spôsob: **žiadne** (bežný používateľ), **kód e-mailom** (napr. editori), **aplikácia 2FA** (správca, vždy povinne a nedá sa znížiť).
- **Viac rolí naraz = platí najprísnejší spôsob.** Rátajú sa len aktívne a časovo platné roly.
- Rola určuje minimum: kto má dobrovoľne zapnutú aplikáciu, používa ju vždy, aj keď jeho rola nič nevyžaduje.
- **Zmena na vyššiu rolu bez 2FA (Martin 22. 12. 2026: „ostanu mu povodne a po pridani dvojfaktoru sa mu to zmeni“):** používateľ sa ďalej prihlási a ostáva mu pôvodná rola s jej právami. Nová rola čaká. Keď si zapne 2FA, výmena sa dokončí sama. Web ho na to vyzve a správca pri role vidí, že čaká. Čakajúcu zmenu možno zrušiť.
- **Výzva pri prihlásení (Martin 22. 12. 2026):** komu rola vyžaduje 2FA a nemá ho, toho web po každom prihlásení vyzve na jeho zapnutie. Používateľ môže výzvu odložiť (`Teraz nie`) a platia mu pôvodné práva. **Výnimka je správca:** odložiť nemôže, kým 2FA nezapne, dostane sa len na jeho nastavenie a odhlásenie. Platí aj pre toho, komu bola rola správcu práve pridelená.
- **Zmena na nižšiu rolu:** 2FA sa samo nevypne, používateľ si ho smie vypnúť, ak ho už žiadna jeho platná rola nevyžaduje.
- **Keď sa prísnejšie overenie nastaví existujúcej role:** jej držitelia bez 2FA nemajú pôvodnú rolu, na ktorú by sa vrátili, preto práva tejto roly platia až po zapnutí 2FA. Platí aj pre účet správcu; 2FA si môže zapnúť vždy sám, takže sa nezamkne.
- Návrh: `SQL\022_navrh_overenie_podla_roly_a_profil.sql` (nahrádza `022_navrh_profil.sql`, ktorý sa nespúšťa).
- **Kód e-mailom:** náhodný 6-miestny kód, platí krátko (návrh 10 minút) a len raz, v databáze len odtlačok, limit pokusov aj odoslaní. Je slabší než aplikácia (kto má schránku, obnoví aj heslo), preto nestačí na citlivé akcie (roly, práva, nastavenia): tie ďalej vyžadujú kód z aplikácie.
- **Kód e-mailom sa dá zapnúť až so spusteným odosielaním e-mailov z webu**, inak by sa používatelia neprihlásili.
- **Výmena telefónu:** pri povinnej aplikácii sa 2FA nedá vypnúť, len nahradiť novou v jednom kroku (kód zo starej aplikácie alebo záložný kód).
- Zmena spôsobu pri role vyžaduje čerstvý kód 2FA a zapisuje sa do auditu. Zmeny databázy najprv ukázať.

## Prístupový kľúč (passkey / WebAuthn) ako ďalší druhý faktor (Martin 22. 12. 2026: „zarad“)
Zaradené do plánu, v databáze ani v kóde zatiaľ nič nie je:
- Ďalšia možnosť popri kóde z aplikácie, nič sa neruší. Windows Hello, telefón (odtlačok, tvár) alebo USB bezpečnostný kľúč. Každý si vyberie, môže mať oboje aj viac kľúčov.
- Splní aj rolu, ktorá vyžaduje aplikáciu (voľba pri role potom znamená „silné druhé overenie“; text sa upraví). Silnejší proti podvodným stránkam (viaže sa na doménu).
- So sprievodcom krok za krokom, texty v tabuľke `texty`. Správa kľúčov v Môj profil: názov, dátum pridania a posledného použitia, odstránenie (heslo + overenie).
- Server ukladá len verejný kľúč, identifikátor a počítadlo; nová tabuľka a procedúry. Biometria neopustí zariadenie.
- **Podmienky:** HTTPS a pevná doména (lokálne funguje `localhost`, nie `127.0.0.1`); kľúč z lokálneho testu nebude platiť na hostingu. Overenie podpisu v PHP potrebuje overenú knižnicu alebo vlastný kód, rozhodne sa pri návrhu (stiahnutie knižnice sa schvaľuje zvlášť).
- Záložné kódy ostávajú pre stratu zariadenia. Zmeny databázy najprv ukázať.

## Jadro a odoberateľné moduly (Martin 23. 12. 2026: „tento modul je zaklad jadro systemu… dalsie moduly budu zavysle od tohto modulu a budu odoberatelne“; „ano zapracuj zanalizuj“)
**Záväzné:** správa používateľov je jadro. Ostatné moduly závisia od jadra, jadro nezávisí od žiadneho modulu a modul sa dá odobrať.
**Schválené:** jedna spoločná tabuľka textov s id modulu. V databáze to už je (`texty.id_komponenty`, cudzí kľúč na `komponenty`; modul = riadok v `komponenty`).

### Pravidlá pre modul
- Kód modulu `<kod>`: tabuľky `<kod>_*`, procedúry `sp_<kod>_*`, práva `<kod>.*`, kľúče textov `<kod>.*`, priečinky `src\moduly\<kod>` a `public_html\...\<kod>`.
- Cudzie kľúče smú ísť len z modulu do jadra (napr. na `pouzivatelia`), nikdy z jadra do modulu a nie medzi modulmi.
- Modul nepoužíva texty iných modulov okrem spoločných (`jadro.*`). Kľúč ostáva jedinečný v celej tabuľke, takže je jedinečný aj v module.

### Čo jadru chýba
| Č. | Oblasť | Dnes | Treba |
|---|---|---|---|
| 1 | Databáza | `komponenty` bez verzie, `nastavenia` bez modulu, jadro sa dá vypnúť | SQL 027 (návrh) |
| 2 | Menu a úvodná stránka | odkazy napevno v `zaklad.php` | popis modulu (manifest), jadro z neho poskladá menu |
| 3 | Povolené procedúry | zoznam napevno v `Db.php` | jadro si ho doplní z manifestov nainštalovaných modulov |
| 4 | Priečinky a načítanie tried | len `jadro` a `pouzivatelia` | miesto pre moduly, vlastné šablóny, CSS a JS |
| 5 | Stránky modulu | – | jedna spoločná kontrola: modul je zapnutý a používateľ má právo |
| 6 | Inštalácia a odobratie | – | pre každý modul skript „pridaj“ a „odober“ (odober: práva, texty, nastavenia, tabuľky, procedúry, riadok modulu); záloha pred odobratím |
| 7 | Osobné údaje (export, anonymizácia) | poznajú len tabuľky jadra | modul ohlási svoje procedúry, jadro ich zavolá |
| 8 | Plánované úlohy | navrhnuté, nezačaté | registrácia úlohy modulu |
| 9 | Správa modulov vo webe | – | neskôr: zoznam, zapnúť a vypnúť (len správca) |
| 10 | Overenie | – | skúšobný modul: pridať, skontrolovať, odobrať a porovnať, že po ňom v databáze ani v súboroch nič neostalo |

Poradie: 1 → 2 až 5 → 6 a 10 → 7 až 9. Zmeny databázy najprv ukázať.
V databáze je aj tabuľka `test` (jeden stĺpec, prázdna, nepatrí k webu); zmazanie len so súhlasom.

### Roly a oprávnenia ďalších modulov (Martin 23. 12. 2026: „pametaj na role e nove role a opravnenia pre dalsie moduly“)
**Už funguje:** právo patrí modulu (`prava.id_komponenty`), matica rolí sa skladá z databázy, správca má nové práva automaticky, nesprávca nerozdá právo, ktoré sám nemá, vypnutý modul práva nedáva.

**Pravidlá pre modul:**
- Modul pri inštalácii pridá svoje práva `<kod>.*` (akcia, poradie, či vyžaduje 2FA) a môže priniesť vlastné roly s predvolenými právami a spôsobom overenia.
- Inštalácia nikomu rolu nepridelí a nepridá práva do existujúcich rolí (okrem správcu). O tom rozhoduje správca v matici.
- Odobratie zmaže práva modulu zo všetkých rolí. Rolu, ktorú modul priniesol, zmaže len ak ju nikto nemá a nemá práva iných modulov; inak ostane ako vlastná rola.

**Treba doplniť:**
1. `role.id_komponenty` (SQL 027): ktorú rolu priniesol modul.
2. **Viac rolí jedného používateľa na webe** (pridať a odobrať, nie len vymeniť). Databáza to vie, web nie; s viacerými modulmi to bude potrebné.
3. Limity: matica práv číta najviac 100 riadkov a pri uložení posiela zoznam do 200 práv (1000 znakov). Pred rastom modulov zvýšiť alebo ukladať po moduloch, inak by uloženie roly mohlo odobrať nezobrazené práva. Texty sa čítajú najviac po 200 na skupinu kľúčov.
4. Matica po moduloch (skupiny s nadpisom modulu), aby ostala prehľadná.

### Doplnenia k modulom (Martin 23. 12. 2026)
- „nastavenia dalsich modulov budu zvlast v zakladnom module podla toho ake moduly su aktyvovane“: nastavenia sa spravujú v hlavnom module, každý modul má vlastnú časť a zobrazia sa len aktivované moduly.
- „pridat poverenie pre aktivaciu modulov“, „kazdy modul bude mat samostatne poverena“, „zvlast kedze to je modularny projekt“: každý modul má vlastné oprávnenia vrátane vlastného práva na svoju aktiváciu (`<kod>.aktivovat`). Správca ho má hneď, ostatní len po pridelení. Jadro sa nevypína, preto také právo nemá.
- „pribudne sekcia sprava modulov, zatal tam daj len spravu hlavneho modulu“: stránka `moduly/index.php` s nastaveniami hlavného modulu (zobrazenie `nastavenia.zobrazit`, zmena `nastavenia.spravovat` a kód 2FA). Texty: SQL 028.
- „ukladaj si metadata zvlast premoduly“: každý modul má vlastný súbor `HRAME_STOLOVE_HRY_modul_<kod>.md` (časti, práva, roly, nastavenia, texty, tabuľky, procedúry). Po každej zmene databázy obnoviť: `php SQL\metadata_modulov.php`.
