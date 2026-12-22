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
