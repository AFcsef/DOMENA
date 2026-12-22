<!-- Aktualizované: 22. 12. 2026, 00:20 · PC: AFCSEF-PC -->
# HRAME_STOLOVE_HRY – návrh štruktúry PHP kostry (NESCHVÁLENÉ, nič nevytvorené)

Princíp: **bezpečnosť na prvom mieste**; PHP 8.4, `declare(strict_types=1)`, bez frameworkov a bez cudzích knižníc v prvej verzii.

## 1. Štruktúra priečinkov
Lokálne `D:\CLAUDE\DOMENA\HRAME_STOLOVE_HRY\PHP\`, na serveri takto:
```
/public_html/HRAME_STOLOVE_HRY/        verejné: len vstupné stránky (tenké) a statické súbory
   index.php, prihlasenie.php, dvojfaktor.php, odhlasenie.php, profil.php
   pouzivatelia/zoznam.php             (komponent pouzivatelia)
   assets/css/styl.css
   .htaccess
/data/HRAME_STOLOVE_HRY/               kód mimo webu
   src/jadro/       Konfiguracia, Db, Relacia, Csrf, Hlavicky, Validacia, Chyby, Zaznam, Sablona
   src/pouzivatelia/ Prihlasenie, Heslo, Dvojfaktor (TOTP), Pouzivatelia (volanie procedúr)
   sablony/         zaklad.php (HTML5), prihlasenie.php, zoznam.php ...
   relacie/         súbory relácií (nie /tmp)
   logy/            chybový log (bez hesiel a osobných údajov)
/conf/HRAME_STOLOVE_HRY/konfiguracia.php   DB, tajné kľúče (HMAC, šifrovanie), SMTP; práva 600
```
- Každá verejná stránka len načíta `zaklad.php` z `/data` a zavolá obsluhu komponentu.
- **Treba overiť** testom, či hosting dovolí PHP čítať `/data` a `/conf` mimo `public_html` (obmedzenie `open_basedir`). Ak nie, náhrada: kód v chránenom podpriečinku s `Require all denied` (slabšie, vopred sa spýtať Martina).
- Komponenty = priečinok v `src/` aj v `public_html/` (prvý: `pouzivatelia`); spoločné jadro: prihlásenie, práva, DB.

## 2. Konfigurácia a tajomstvá
- `konfiguracia.php` vracia pole; nikdy v repozitári. Lokálne rovnaká štruktúra mimo projektu (`D:\.env\`), generovaná z `.env` plus nové náhodné kľúče (`random_bytes`).
- Kľúče: HMAC (IP a meno do `prihlasovacie_pokusy`), šifrovanie tajomstva 2FA (libsodium `secretbox`), SMTP.
- Pri nahrávaní na server sa hodnoty nikdy nevypisujú.

## 3. Databáza
- PDO, `ERRMODE_EXCEPTION`, `EMULATE_PREPARES=false`, utf8mb4.
- Jediná trieda `Db` s funkciou `vola('sp_nazov', [parametre])`, povolený zoznam názvov procedúr, žiadny iný SQL.
- Odporúčanie: samostatný DB účet aplikácie len s právom EXECUTE (vytvorí Martin v Exoweb; kým nie je, beží s existujúcim účtom a to sa zapíše ako dočasné riziko).
- Chyby procedúr (`PRISTUP_ZAMIETNUTY` a pod.) sa mapujú na všeobecné hlášky; detail len do logu.

## 4. Prihlásenie (postup)
1. POST s CSRF tokenom, validácia vstupu, limit z IP (`sp_prihlasovacie_pokusy_pocet_ip`, 20 za 15 min), IP a meno ako HMAC hash.
2. `sp_pouzivatelia_vyber_podla_mena`; ak nenájde, aj tak sa vykoná overenie voči fiktívnemu hashu (rovnaký čas).
3. `password_verify`; chyba = `sp_pouzivatelia_prihlasenie_zlyhalo`, rovnaká hláška pre zlé meno, heslo aj zamknutie.
4. Ak je zapnutá 2FA: stav „čaká na 2FA" platí 5 minút, TOTP (RFC 6238, vlastná implementácia cez `hash_hmac`, okno ±1 krok, `hash_equals`), zlý kód sa počíta ako neúspech.
5. Úspech: `sp_pouzivatelia_prihlasenie_ok`, nová relácia (`session_regenerate_id(true)`), nový CSRF token, `password_needs_rehash`.
- Na ochranu pred opakovaným použitím TOTP kódu treba nový stĺpec (napr. `dvojfaktor_posledny_krok`), navrhnem zvlášť po jednom.

## 5. Heslá
Argon2id (`PASSWORD_ARGON2ID`, začiatok 19 MiB, 2 iterácie, 1 vlákno podľa OWASP; po zmeraní na hostingu zvýšiť), dlhé heslá (min. dĺžka podľa NIST, overiť), žiadne povinné kombinácie znakov, vkladanie zo schránky povolené.

## 6. Relácie
Cookie `__Host-hsh`: `Secure`, `HttpOnly`, `SameSite=Strict`, cesta `/`; `use_strict_mode`, `use_only_cookies`, vlastný priečinok relácií, nečinnosť 20 min, celkovo 8 h, zničenie pri odhlásení (aj cookie), nová relácia po prihlásení a po 2FA.

## 7. CSRF a výstup
CSRF token na reláciu (`random_bytes`, `hash_equals`), každý zápis len POST, kontrola `Origin`/`Host`. Všetok výstup cez `e()` (`htmlspecialchars` s `ENT_QUOTES|ENT_SUBSTITUTE`), žiadny inline JS ani CSS.

## 8. Hlavičky (posiela PHP aj `.htaccess`)
- `Content-Security-Policy: default-src 'none'; style-src 'self'; script-src 'self'; img-src 'self' data:; form-action 'self'; frame-ancestors 'none'; base-uri 'none'` (v prvej verzii bez JavaScriptu).
- `Strict-Transport-Security` najprv `max-age=300`, po overení zvýšiť; **bez `includeSubDomains`**, kým iné časti rodina-ml.com nie sú všetky na HTTPS.
- `X-Content-Type-Options: nosniff`, `Referrer-Policy: no-referrer`, `Permissions-Policy` (všetko zakázať), `Cross-Origin-Opener-Policy: same-origin`, `Cache-Control: no-store` na prihlásených stránkach.
- `.htaccess`: `Options -Indexes`, zákaz súborov začínajúcich bodkou a `*.inc`/`*.sql`/`*.md`, presmerovanie na HTTPS.

## 9. HTML5 šablóna
`<!DOCTYPE html>`, `lang="sk"`, UTF-8, viewport, `<title>`, odkaz „preskočiť na obsah", `header`/`nav`/`main`/`footer`; formuláre s `label`, `autocomplete` (`username`, `current-password`, `one-time-code`, `new-password`); responzívne CSS bez frameworkov (mobile first, CSS premenné, `prefers-color-scheme`, viditeľné zameranie); bez JavaScriptu v prvej verzii.

## 10. Chyby a logy
`display_errors=0`, vlastný obsluhovač výnimok = všeobecná stránka 500, log v `/data/.../logy` bez hesiel a osobných údajov, rotácia.

## 11. Prvá verzia (kostra) a druhá
- **Prvá:** jadro (konfigurácia, DB, relácie, CSRF, hlavičky, šablóna), prihlásenie, 2FA overenie, odhlásenie, úvodná stránka, zoznam používateľov (len čítanie).
- **Druhá:** pozvánky (vytvorenie, odoslanie emailom, registrácia z pozvánky), nastavenie 2FA (QR neskôr, najprv text a `otpauth` odkaz), zmena hesla, zabudnuté heslo, správa rolí.

## 12. Lokálny test
`php -S 127.0.0.1:8080` z `PHP\public_html\HRAME_STOLOVE_HRY`, prehliadač na `http://localhost` (Secure cookie na localhost funguje v Chrome a Firefoxe). Testy: kontrola hlavičiek, CSRF, relácií, prihlásenia s limitom pokusov, výstupu bez úniku údajov. Po nahratí: HTTPS, presmerovanie, hlavičky, PHP 8.4, prístup k `/data` a `/conf`, neprístupnosť citlivých súborov.

## Rozhodnutia, ktoré potrebujem od Martina
1. Kód a konfigurácia mimo `public_html` (`/data`, `/conf`), ak to hosting dovolí (overí sa testom).
2. HSTS bez `includeSubDomains`, zatiaľ krátka platnosť.
3. Prvá verzia bez JavaScriptu.
4. TOTP vlastnou implementáciou bez knižnice; QR kód neskôr s overenou knižnicou.
5. Samostatný DB účet len s EXECUTE.
6. Nový stĺpec na ochranu TOTP proti opätovnému použitiu.
