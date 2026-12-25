<!-- Aktualizované: 25. 12. 2026 22:42 · PC: AFCSEF-PC -->
# HRAME_STOLOVE_HRY – prehľad objektov a závislostí

Zdroj: súbory `SQL\001–012`, `PHP\…` a MD súbory v `HRAME_STOLOVE_HRY\MD` (stav k hlavičke). Nič nebolo overované priamo v databáze ani na serveri; „spustené" znamená podľa záznamu v `HRAME_STOLOVE_HRY_testy.md`. Heslá a kľúče sa tu neuvádzajú (konfigurácia sa nečítala, použitý bol len `konfiguracia.priklad.php`).

**Pravidlo údržby:** po každej zmene objektu (tabuľka, procedúra, trigger, funkcia, udalosť, PHP súbor/trieda, SQL skript) sa aktualizuje tento súbor a jeho hlavička.

## 1. Stav vrstiev (skrátene)
- **Databáza (MariaDB, sql16.dnsserver.eu):** spustené SQL 001–011 (okrem prvého admina, ktorý vznikol cez `sp_instalacia_prvy_admin`). SQL 012 je len návrh, **nespustený**.
- **PHP:** vyvíja sa lokálne (127.0.0.1:8081), na server verejne nenahrané; web nie je odkazovaný z `index.html`.
- **Udalosti MariaDB (EVENT):** žiadna nie je vytvorená (event_scheduler je ON, právo EVENT existuje; plánovač zatiaľ len schválený ako návrh).
- **Princíp:** PHP nepíše priame SQL; všetko ide cez uložené procedúry povolené v zozname v `Db.php`.

## 2. Databáza – tabuľky
| Tabuľka | Skript | Účel | Väzby (FK) |
|---|---|---|---|
| `pouzivatelia` | 001, +stĺpce 011 | Účty: meno, email, hash hesla (Argon2id), 2FA (zapnutie, šifrované tajomstvo, posledný krok TOTP), počítadlo zlyhaní, zamknutie, posledné prihlásenie, `heslo_zmenene_o` | – (rodič pre ostatné) |
| `pozvanky` | 002 | Pozvánky emailom (token len ako hash, platnosť, stav `odoslana`/`prijata`/`zrusena`) | `id_pouzivatelia_pozval`→pouzivatelia; `id_pouzivatelia_pozvany`→pouzivatelia (SET NULL) |
| `pozvanky_historia` | 002 | História udalostí pozvánky | `id_pozvanky`→pozvanky; `id_pouzivatelia`→pouzivatelia (SET NULL) |
| `prihlasovacie_pokusy` | 005 | Pokusy o prihlásenie (hash IP a mena, úspech, čas) na limity | – |
| `komponenty` | 006 | Komponenty webu (zatiaľ `pouzivatelia`) | – |
| `role` | 006 | Roly (`admin`, `pouzivatel`; systémová/aktívna) | – |
| `prava` | 006 | Práva (kód, napr. `pouzivatelia.zobrazit`) | `id_komponenty`→komponenty |
| `role_prava` | 006 | Rola ↔ právo | →role, →prava (CASCADE) |
| `pouzivatelia_role` | 006 | Používateľ ↔ rola s platnosťou od/do | →pouzivatelia, →role (CASCADE) |
| `pouzivatelia_prava` | 006 | Individuálne výnimky práv (povoliť/zakázať, platnosť) | →pouzivatelia, →prava (CASCADE) |
| `audit_zmien` | 007 | Audit zmien (len pridávanie, bez hodnôt, len názvy stĺpcov) | `id_pouzivatelia_konajuci`→pouzivatelia (SET NULL) |
| `overovacie_tokeny` | 011 | Tokeny pre registráciu, zmenu emailu, reset hesla (len hash, jednorazové; CHECK na účel) | →pouzivatelia (CASCADE) |
| `zalozne_kody` | 012 (návrh) | Záložné kódy 2FA ako HMAC hash | →pouzivatelia (CASCADE) – **nevytvorená** |

Poznámka: v pamäti projektu je spomenutá aj tabuľka `test`; v SQL súboroch sa nenachádza (neoverené).

## 3. Databáza – triggery
| Trigger | Skript | Čo robí |
|---|---|---|
| `tr_pozvanky_po_vlozeni` | 003 | Po vložení pozvánky zapíše do `pozvanky_historia` udalosť `vytvorena` |
| `tr_pozvanky_po_zmene` | 003 | Po zmene stavu pozvánky zapíše do histórie nový stav (zmena inej hodnoty nezapíše nič) |

## 4. Databáza – funkcie
| Funkcia | Skript | Čo robí | Závisí od |
|---|---|---|---|
| `fn_ma_pravo(id, kod)` | 007 | 1/0: má aktívny používateľ právo (z rolí a výnimiek; zákaz má prednosť; platnosť; aktívny komponent a rola) | prava, komponenty, pouzivatelia, pouzivatelia_role, role, role_prava, pouzivatelia_prava |

## 5. Databáza – uložené procedúry
Označenie: **K** = kontrola práva konajúceho cez `fn_ma_pravo`; **A** = zapisuje do `audit_zmien`. Chyby sú jednotné kódy cez SIGNAL (napr. `PRISTUP_ZAMIETNUTY`, `NEPLATNA_HODNOTA`, `POZVANKA_NEPLATNA`, `TOKEN_NEPLATNY`).

### Používatelia a prihlásenie
| Procedúra | Skript | Čo robí | Tabuľky / závislosti | Volá PHP |
|---|---|---|---|---|
| `sp_pouzivatelia_pridaj` | 008 (nahrádza 004) | Pridá používateľa (validácia mena, emailu, formátu hashu) | pouzivatelia; K `pouzivatelia.spravovat`; A | nie |
| `sp_pouzivatelia_vyber_podla_id` | 008 (nahrádza 004) | Údaje používateľa bez hesla (vlastné, alebo právo `zobrazit`) | pouzivatelia; fn_ma_pravo | áno |
| `sp_pouzivatelia_vyber_podla_mena` | 008 (nahrádza 004) | Jediná procedúra vracajúca hash hesla a šifrované tajomstvo 2FA; na prihlásenie, 1 riadok | pouzivatelia | áno |
| `sp_pouzivatelia_efektivne_prava` | 008 (nahrádza 006) | Zoznam kódov práv používateľa | prava, komponenty; fn_ma_pravo | áno |
| `sp_pouzivatelia_zoznam` | 007 | Stránkovaný zoznam (hľadanie, filter aktívny, max. 100 na stranu) | pouzivatelia; K `pouzivatelia.zobrazit` | áno |
| `sp_pouzivatelia_zmen` | 007 | Zmena mena, emailu, zobrazeného mena, aktivity (nedá sa zablokovať sám seba; zmena emailu zruší overenie) | pouzivatelia; K `pouzivatelia.spravovat`; A | nie |
| `sp_pouzivatelia_deaktivuj` | 007 (nahrádza 004) | Deaktivuje účet (nie seba) | pouzivatelia; K `pouzivatelia.deaktivovat`; A | nie |
| `sp_pouzivatelia_prihlasenie_zlyhalo` | 008 (nahrádza 004) | Zapíše neúspešný pokus, zvýši počítadlo, zamkne (5./10./15. pokus = 15/30/60 min…); audit pri zamknutí | prihlasovacie_pokusy, pouzivatelia; A | áno |
| `sp_pouzivatelia_prihlasenie_ok` | 008 (nahrádza 004) | Vynuluje počítadlo, zapíše prihlásenie; odmietne zamknutý/neaktívny účet | pouzivatelia, prihlasovacie_pokusy | áno |
| `sp_prihlasovacie_pokusy_pocet_ip` | 008 (nahrádza 004) | Počet zlyhaní z IP (hash) v okne minút | prihlasovacie_pokusy | áno |
| `sp_prihlasovacie_pokusy_vycisti` | 008 (nahrádza 004) | Zmaže pokusy staršie ako 30 dní; zapíše počet | prihlasovacie_pokusy; K `pouzivatelia.spravovat`; A | nie |
| `sp_pouzivatelia_relacia_platna` | 011 | 1/0: účet aktívny a relácia nie je staršia ako posledná zmena hesla | pouzivatelia | áno |
| `sp_pouzivatelia_totp_krok` | 011 | Atómovo uloží krok TOTP; opakovaný/starší kód odmietne | pouzivatelia; A pri zamietnutí | áno (OUT) |

### Pozvánky, overenie emailu, heslo
| Procedúra | Skript | Čo robí | Tabuľky / závislosti | Volá PHP |
|---|---|---|---|---|
| `sp_pozvanky_prijmi` | 010, **nahradená 011** (CREATE OR REPLACE, nový parameter `p_overovaci_hash`) | Registrácia z pozvánky v transakcii: účet s neoverený emailom, rola `pouzivatel`, pozvánka `prijata`, token `registracia` (24 h) | pozvanky, pouzivatelia, pouzivatelia_role, role, overovacie_tokeny; A; spúšťa trigger `tr_pozvanky_po_zmene` | áno (OUT) |
| `sp_overovacie_tokeny_poziadaj` | 011 | Nový odkaz (registrácia, reset hesla); neznámy email = bez chyby; max. 3/hodinu | pouzivatelia, overovacie_tokeny; A | áno (OUT) |
| `sp_overovacie_tokeny_over` | 011 | Jednorazové overenie tokenu (registrácia, zmena emailu) v transakcii; nastaví `email_overeny_o` | overovacie_tokeny, pouzivatelia; A | áno (OUT) |
| `sp_pouzivatelia_email_zmen_ziadost` | 011 | Žiadosť o zmenu emailu (len za seba, overený email, limit) | pouzivatelia, overovacie_tokeny; A | **nie** (nie je v zozname `Db.php`) |
| `sp_pouzivatelia_heslo_zmen` | 011 | Zmena hesla za seba; zneplatní reset tokeny; nastaví `heslo_zmenene_o` | pouzivatelia, overovacie_tokeny; A | áno |
| `sp_pouzivatelia_heslo_reset` | 011 | Reset hesla tokenom v transakcii; 2FA ostáva | overovacie_tokeny, pouzivatelia; A | áno |

### Inštalácia a GDPR
| Procedúra | Skript | Čo robí | Tabuľky / závislosti | Volá PHP |
|---|---|---|---|---|
| `sp_instalacia_prvy_admin` | 010 | Vytvorí prvého admina len ak je tabuľka `pouzivatelia` prázdna; rola `admin` | pouzivatelia, pouzivatelia_role, role; A | len `bin\instalacia_admin.php` (CLI) |
| `sp_pouzivatelia_anonymizuj` | 009 | Nevratná anonymizácia (potvrdenie `ANONYMIZUJ`; nie seba); zruší pozvánky | pouzivatelia, pozvanky, pozvanky_historia; K `pouzivatelia.gdpr`; A | nie |
| `sp_pouzivatelia_export` | 009 | Export údajov používateľa (6 sád, bez hesla a tajomstva 2FA) | pouzivatelia, pouzivatelia_role, role, pouzivatelia_prava, prava, pozvanky, audit_zmien; K `pouzivatelia.gdpr`; A | nie |

### Návrh (SQL 012, nespustené)
| Procedúra | Čo má robiť | Poznámka |
|---|---|---|
| `sp_dvojfaktor_zapni` | Atómové zapnutie 2FA: uloží šifrované tajomstvo, krok a 10 hashov záložných kódov; len s overeným emailom | `Db.php` ju **už má v zozname povolených** a volá ju `Nastavenie2fa::potvrd`, v DB zatiaľ neexistuje |
| `sp_dvojfaktor_zalozny_kod_pouzi` | Jednorazové použitie záložného kódu | volá `Prihlasenie::overDvojfaktor` (v zozname `Db.php`), v DB zatiaľ neexistuje |
| `sp_dvojfaktor_zalozne_kody_pocet` | Počet nepoužitých záložných kódov | v zozname `Db.php`, zatiaľ nepoužité v kóde |

### Začiatočné dáta (SQL 010)
Komponent `pouzivatelia`; práva `pouzivatelia.zobrazit`, `.spravovat`, `.pozyvat`, `.deaktivovat`, `.gdpr`; roly `admin` (všetkých 5 práv) a `pouzivatel` (bez práv). Podľa testov po spustení: 1 komponent, 5 práv, 2 roly, 5 prepojení.

## 6. Matica práv → procedúry
`pouzivatelia.zobrazit` → zoznam, vyber_podla_id (cudzie), efektivne_prava (cudzie) · `.spravovat` → pridaj, zmen, vycisti · `.deaktivovat` → deaktivuj · `.gdpr` → anonymizuj, export · `.pozyvat` → zatiaľ nepoužité (procedúra na vytváranie pozvánok neexistuje).

## 7. SQL skripty
| Súbor | Obsah | Stav |
|---|---|---|
| 001 | `pouzivatelia` | spustené |
| 002 | `pozvanky`, `pozvanky_historia` | spustené |
| 003 | 2 triggery pozvánok | spustené |
| 004 | prvé procedúry (pridaj, výbery, pokusy, deaktivuj) | spustené, neskôr nahradené 007/008 |
| 005 | `prihlasovacie_pokusy` | spustené |
| 006 | komponenty, role, prava, väzbové tabuľky, `sp_pouzivatelia_efektivne_prava` | spustené |
| 007 | `audit_zmien`, `fn_ma_pravo`, zoznam, zmen, deaktivuj | spustené |
| 008 | prepracovanie procedúr 004/006 na štandard | spustené |
| 009 | GDPR (anonymizuj, export) | spustené |
| 010 | počiatočné dáta, `sp_instalacia_prvy_admin`, `sp_pozvanky_prijmi` | spustené |
| 011 | `overovacie_tokeny`, 2 nové stĺpce, nové procedúry, nová verzia `sp_pozvanky_prijmi` | spustené (Martin „spusti"), 51 testov OK |
| 012 | `zalozne_kody`, 3 procedúry 2FA | **návrh, nespustené** |
| `SQL\testy\` | `db.php` (spúšťač SQL cez PDO), `kontrola_prveho_admina.php`, `test_procedury_2026-12-22.php` (41 kontrol), `test_011_2026-12-22.php` (51 kontrol) | pomocné |
| `SQL\zalohy\` | zálohy pred 001, 005/006/004, 007–010, 011 (tabuľky a procedúry) | archív |

## 8. PHP – štruktúra a závislosti
Koreň: `PHP\` → na serveri `/public_html/HRAME_STOLOVE_HRY/` (verejné), `/data/…` (mimo verejného), `/conf/…` (konfigurácia). Menný priestor `Hsh\`, automatické načítanie tried v `src\zaklad.php`.

### Verejné stránky (`public_html\HRAME_STOLOVE_HRY\`)
| Súbor | Čo robí | Používa |
|---|---|---|
| `index.php` | Úvod po prihlásení (práva, „naposledy prihlásený", odkaz na 2FA) | zaklad, Relacia, Prava, Db (`vyber_podla_id`), šablóna `uvod` |
| `prihlasenie.php` | Formulár prihlásenia (1. krok) | Csrf, Prihlasenie::spracuj, šablóna `prihlasenie` |
| `dvojfaktor.php` | 2. krok: TOTP alebo záložný kód | Csrf, Prihlasenie::overDvojfaktor, šablóna `dvojfaktor` |
| `odhlasenie.php` | Odhlásenie (len POST + CSRF) | Csrf, Relacia::znic |
| `nastavenie_2fa.php` | Zapnutie 2FA (tajomstvo, potvrdenie kódom, zobrazenie záložných kódov) | Nastavenie2fa, Db (`vyber_podla_id`), šablóny `nastavenie_2fa`, `zalozne_kody`, `chyba` |
| `pouzivatelia/zoznam.php` | Zoznam používateľov s filtrom | Db (`sp_pouzivatelia_zoznam`), Prava, šablóny `zoznam`, `chyba` |
| `.htaccess` | Len HTTPS, bez výpisu adresárov, zákaz citlivých prípon | – |
| `assets/css/styl.css` | Štýly | – |

### Jadro (`data\…\src\jadro\`)
| Trieda | Čo robí | Závisí od |
|---|---|---|
| `Konfiguracia` | Číta konfiguráciu mimo verejného priečinka (`HRAME_KONFIGURACIA` alebo `/conf/…/konfiguracia.php`); `daj("db.host")` | – |
| `Db` | Jediný prístup k DB (PDO), zoznam povolených procedúr (`POVOLENE`, `POVOLENE_OUT`), `vola`, `volaOut`, `transakcia`; preklad chýb na `DbChyba` | Konfiguracia, DbChyba |
| `DbChyba` | Výnimka s jednotným kódom z procedúry | – |
| `Relacia` | Relácia: cookie (`__Host-`), limity (20 min nečinnosť, 8 h celkom, 5 min čakanie na 2FA), prihlásenie, `vyzadujPrihlasenie` (volá `sp_pouzivatelia_relacia_platna`) | Hlavicky, Konfiguracia, Csrf, Db |
| `Csrf` | CSRF token + kontrola Origin voči `povolene_hosty` | Konfiguracia, Sablona |
| `Hlavicky` | Bezpečnostné hlavičky (CSP, HSTS…) | Konfiguracia |
| `Sablona` | Vykresľovanie šablón, escapovanie `e()`, presmerovanie len na interné cesty | Relacia, Csrf |
| `Zaznam` | Chybový log bez tajných údajov (`logy\chyby.log`, `udalosti.log`) | – |
| `Posta` | Odosielanie emailov – **zatiaľ vypnuté** (lokálne len zápis do logu); skladanie odkazov | Konfiguracia |
| `zaklad.php` | Spoločný základ: autoload, chybové obsluhy, hlavičky, štart relácie | Hlavicky, Relacia, Zaznam |

### Komponent používatelia (`src\pouzivatelia\`)
| Trieda | Čo robí | Závisí od / volá procedúry |
|---|---|---|
| `Prihlasenie` | Postup prihlásenia (limit IP, rovnaký čas odpovede, pravidlo A pre neoverený email, 2FA krok) | Db: `pocet_ip`, `vyber_podla_mena`, `vyber_podla_id`, `prihlasenie_zlyhalo`, `prihlasenie_ok`, `totp_krok`, `zalozny_kod_pouzi`; Heslo, Dvojfaktor, Relacia, Konfiguracia |
| `Dvojfaktor` | TOTP (RFC 6238), Base32, záložné kódy, šifrovanie tajomstva (libsodium), HMAC hash záložného kódu | Konfiguracia (`kluce.hmac`, `kluce.sifrovanie`) |
| `Nastavenie2fa` | Zapnutie 2FA: tajomstvo v relácii, potvrdenie kódom, 10 záložných kódov | Dvojfaktor, Db: `sp_dvojfaktor_zapni` |
| `Heslo` | Argon2id hash/overenie, pravidlá hesla (min. 15 znakov, NFC), fiktívny hash | – (súbor `fiktivny_hash.txt`) |
| `Overenie` | Registrácia z pozvánky, overenie emailu, nový odkaz, reset a zmena hesla | Db: `pozvanky_prijmi`, `overovacie_tokeny_over/poziadaj`, `heslo_reset`, `heslo_zmen`, `vyber_podla_id/mena`, `prihlasenie_zlyhalo`; Heslo, Posta, Relacia, Prihlasenie |
| `Prava` | Práva prihláseného (načítajú sa pri každej požiadavke) | Db: `sp_pouzivatelia_efektivne_prava` |

### Šablóny (`data\…\sablony\`)
`zaklad` (rámec), `prihlasenie`, `dvojfaktor`, `uvod`, `zoznam`, `chyba`, `nastavenie_2fa`, `zalozne_kody`.

### Pomocné skripty a testy
- `bin\instalacia_admin.php` (CLI): vytvorí prvého admina cez `sp_instalacia_prvy_admin`; `bin\instaluj_admina.ps1`: PowerShell obal (skryté zadanie hesla). Súbor `D:\.env\spravca.env` už nemá existovať.
- `PHP\testy\`: `test_totp.php` (9 kontrol), `test_totp_krok.php` (6), `test_dvojfaktor_nastavenie.php` (15), `test_prihlasenie_db.php` (36, proti DB v transakcii s ROLLBACK).
- Konfigurácia: `conf\…\konfiguracia.priklad.php` (zástupné hodnoty), `konfiguracia.php` a `konfiguracia.lokalna_db.php` (skutočné hodnoty, tu nečítané).
- Dáta za behu: `data\…\relacie\` (súbory relácií), `logy\`, `fiktivny_hash.txt`.

## 9. Nejasnosti a nezrovnalosti zistené pri zostavovaní
1. `Db.php` povoľuje `sp_dvojfaktor_zapni` a `sp_dvojfaktor_zalozny_kod_pouzi`, ktoré v DB zatiaľ nie sú (SQL 012 nespustený). Prihlásenie záložným kódom a stránka `nastavenie_2fa.php` by na DB zlyhali.
2. `Posta::odkaz` odkazuje na stránky `overenie.php` a `reset_hesla.php`, ktoré neexistujú; metódy `Overenie::*` zatiaľ nemajú stránky. `sp_pouzivatelia_email_zmen_ziadost` nie je v zozname `Db.php`.
3. Hlavičky starších SQL súborov (001–010) stále uvádzajú „NÁVRH, NESPUSTENÉ", hoci podľa záznamu testov boli spustené.
4. Na zariadení je navyše súbor `SQL\011_navrh_overenie_heslo_totp.sql` s rovnakou veľkosťou (14102 B) ako `011_overenie_heslo_totp.sql`; obsah som neporovnával (stiahol som len druhý). Pravdepodobne duplikát.
5. Právo `pouzivatelia.pozyvat` existuje, no procedúra na tvorbu pozvánok nie je.
6. Procedúra `sp_pouzivatelia_pridaj` sa v PHP nepoužíva (používatelia vznikajú pozvánkou alebo inštaláciou).
7. Tabuľka `test` z pamäte projektu nie je v SQL súboroch; neoverené, či v DB ešte existuje. Počet objektov v živej DB som nekontroloval.
8. V `test_totp.php` je pevná cesta `D:/CLAUDE/DOMENA/...`.

## 13. Zmeny 22. 12. 2026 (SQL 013, 014, 014a, 015; PHP Texty)
| Objekt | Skript | Čo robí | Závislosti |
|---|---|---|---|
| `pouzivatelia.typ` (clovek/sluzobny) | 013 | príprava na AI konektor | pouzivatelia |
| komponenty `hry`, `jadro`, `texty`; práva `hry.navrhnut`, `hry.schvalit`, `texty.vidi`, `texty.upravit`, `texty.upravit_email` | 013, 014 | moduly a práva (admin má `texty.*`) | komponenty, prava, role_prava |
| tabuľka `texty` (+ `povinne_parametre`) | 014, 015 | všetky texty webu; 96 záznamov | komponenty, pouzivatelia |
| `fn_texty_symboly_ok`, `fn_texty_povinne_ok` | 014/014a, 015 | kontrola zástupných symbolov (povolené, povinné) | – |
| `sp_texty_over_upravu` | 014 | spoločná kontrola práva a 2FA pri úprave textu | fn_ma_pravo, sp_audit_zapis, sp_totp_krok_over |
| `sp_texty_nacitaj` (verejná), `sp_texty_zoznam`, `sp_texty_uloz`, `sp_texty_obnov_predvoleny` | 014/014a, 015 | čítanie a úprava textov | texty, fn_texty_*, sp_texty_over_upravu |
| 17 procedúr 007–011 prepísaných na `sp_audit_zapis` a `fn_je_hash` | 013 | bez zmeny správania | pozri skripty |
| PHP `Hsh\Jadro\Texty` (`src/jadro/Texty.php`) | – | čítanie textov z DB po skupinách, escapovanie, zálohy pre kritické texty | `Db` (`sp_texty_nacitaj`) |
| Prepísané na texty z tabuľky: šablóny `prihlasenie`, `dvojfaktor`, `uvod`, `zaklad`; stránky `prihlasenie.php`, `dvojfaktor.php`, `index.php` | – | 28 kľúčov | `Texty` |
| Testy | – | `SQL\testy\test_014_texty.php`, `test_015_texty_obsah.php`, `PHP\testy\test_texty.php` | – |

- SQL 015a (22. 12. 2026): zjednotenie textov, tabuľka 	exty má 92 riadkov; kľúče uvod.titulok, zoznam.titulok, uvod.odkaz_2fa, email.novy_odkaz.predmet zrušené, email.registracia.predmet → email.overenie_emailu.predmet.

## 14. SQL 016 (22. 12. 2026) – roly a matica práv
| Objekt | Čo robí | Závislosti |
|---|---|---|
| `prava` + `akcia`, `poradie`, `vyzaduje_2fa`, `aktivne`; `komponenty` + `poradie`, `systemovy`; `role` + `verzia` | matica práv (riadok = právo, stĺpec = akcia) | – |
| `fn_je_admin` | 1, ak má používateľ aktívnu rolu `admin` | pouzivatelia, pouzivatelia_role, role |
| `fn_ma_pravo` (prepísaná) | admin má každé aktívne právo aktívneho modulu; ostatní ako predtým (deny vyhráva) | prava, komponenty, fn_je_admin |
| `sp_admin_dopln_prava` | doplní roli `admin` všetky aktívne práva; volať pri každom novom práve | role, prava, role_prava |
| `sp_role_over_upravu` | spoločné: právo `pouzivatelia.zobrazit`/`spravovat` + voliteľne čerstvé 2FA | fn_ma_pravo, sp_audit_zapis, sp_totp_krok_over |
| `sp_role_nacitaj_zamkni` | spoločné: načítanie roly FOR UPDATE + kontrola verzie | role |
| `sp_role_zoznam`, `sp_matica_nacitaj` | čítanie (≤100 riadkov) | role, prava, komponenty, role_prava |
| `sp_role_pridaj`, `sp_role_zmen`, `sp_role_nastav_aktivna`, `sp_role_zmaz`, `sp_role_prava_uloz` | zápis rolí a práv (2FA pri zmene práv, deaktivácii, zmazaní), audit | pomocné procedúry vyššie |
| Test | `SQL\testy\test_016_roly.php` | – |

## 15. Stránky rolí a matice (22. 12. 2026)
| Súbor | Čo robí | Volá |
|---|---|---|
| `public_html/.../pouzivatelia/role.php` + šablóna `role_zoznam` | zoznam rolí | `sp_role_zoznam` |
| `.../rola.php` + `role_formular` | nová rola, úprava, aktivácia/deaktivácia, zmazanie (2FA) | `sp_role_pridaj`, `sp_role_zmen`, `sp_role_nastav_aktivna`, `sp_role_zmaz` |
| `.../rola_prava.php` + `matica` | matica práv roly (zamknutá pre admina), uloženie s 2FA | `sp_matica_nacitaj`, `sp_role_prava_uloz` |
| `src/pouzivatelia/Role.php`, `Cerstve2fa.php`, `src/jadro/Hlaska.php` | mapovanie chýb na texty, krok TOTP pre citlivé akcie, jednorazová hláška | – |
| SQL 017 (`017_texty_roly.sql`) | 41 textov pre stránky rolí a matice | `texty` |

## Doplnené 22. 12. 2026 (SQL 017b–018)
- `sp_pozvanky_over_pravo` ← `sp_pozvanky_vytvor`, `sp_pozvanky_zoznam`, `sp_pozvanky_zrus` (PHP `Pozvanky`, stránka `pouzivatelia/pozvanky.php`); limity z `fn_nastavenie`.
- `registracia.php`, `overenie.php` → `Overenie` → `sp_pozvanky_prijmi`, `sp_overovacie_tokeny_*`; `pouzivatelia/detail.php` → `sp_pouzivatelia_role_vymen`, `OznamenieRoly`.
- `Db::zmena()` = meniaca procedúra v transakcii; `Vstup` = kontrola vstupu na každej stránke.
- (019) `Heslo` → `sp_heslo_politika` (nastavenia) a `UnikleHesla` (haveibeenpwned.com); `sablony/polia_hesla.php` + `assets/js/heslo.js` = spoločné polia nového hesla; `Prihlasenie::ciel()` ← `pouzivatelia.dvojfaktor_ziadany`.
- (020) `Overenie::zaregistruj` → `sp_registracia_over` (meno a e-mail, len s platnou pozvánkou).
- (022) Stĺpce `role.overenie`, `pouzivatelia_role.id_role_nahradza`. `fn_vyzadovane_overenie` ← `sp_pouzivatelia_vyber_podla_id`, `sp_dvojfaktor_vypni`. `sp_role_dokonci_vymeny` ← `sp_dvojfaktor_zapni`, `sp_role_overenie_nastav` (PHP ju nevolá).
- (022) `StavOverenia` ← `Relacia`, `Sablona`, `Prihlasenie`, `index.php`, `nastavenie_2fa.php`, `profil.php`. `Profil` ← `profil.php` → `sp_profil_zmen`, `sp_pouzivatelia_email_zmen_ziadost`, `sp_dvojfaktor_vypni`. `rola.php` → `sp_role_overenie_nastav`.
- (023) `nastavenie_2fa.php` + šablóny `nastavenie_2fa`, `zalozne_kody` = sprievodca 4 krokov; texty `sprievodca.*`, `nastavenie_2fa.*`, `zalozne_kody.*`.
- `QrKod` (src/jadro) → `Sablona::e`; použije ho šablóna `nastavenie_2fa` po SQL 024. Test `PHP/testy/test_qr.php`.

## SQL 044 a 045 (24. 12. 2026)
| Objekt | Druh | Používa ho | Závisí od |
|---|---|---|---|
| pouzivatelia_zoznamy | tabuľka | sp_strankovanie_nacitaj, sp_strankovanie_uloz | pouzivatelia |
| sp_strankovanie_nacitaj, sp_strankovanie_uloz | procedúry | src/jadro/Strankovanie.php | pouzivatelia_zoznamy |
| sp_pouzivatelia_zoznam, sp_pozvanky_zoznam | procedúry (limit 200) | zoznam.php, pozvanky.php | ako doteraz |
| sp_texty_zoznam (nový parameter počtu), sp_texty_pocty (systemovy) | procedúry | texty/index.php | texty, komponenty |
| email.pozvanka.uvod | text | src/pouzivatelia/Pozvanky.php | texty |
| sablony/strankovanie.php, sablony/ikona.php, sablony/sipka.php | šablóny | zoznamy | styl.css, ponuka.js |

## SQL 054–057 (24. 12. 2026) – strata telefónu, matica oprávnení
- Právo `pouzivatelia.reset_2fa` (054). Texty: 054 (strata telefónu), 055–056 (matica).
- `sp_dvojfaktor_over_udaje` (057) ← `sp_dvojfaktor_zapni`, `sp_dvojfaktor_zmen`. `sp_dvojfaktor_uloz_udaje` ← tie isté dve. `sp_dvojfaktor_zrus_udaje` ← `sp_dvojfaktor_vypni`, `sp_dvojfaktor_zrus_spravcom`, `sp_dvojfaktor_zrus_nudzovo`.
- `sp_dvojfaktor_zmen_over` ← `Profil::zmenTelefon` (`profil.php`). `sp_dvojfaktor_zmen` ← `Nastavenie2fa::potvrd`. `sp_dvojfaktor_zrus_spravcom` ← `Nastavenie2fa::zrusSpravcom` (`pouzivatelia\detail.php`). `sp_dvojfaktor_zrus_nudzovo` ← iba `nudzove\zrus_2fa.php` (mimo webu, nenahráva sa).
- Zoznam oprávnení: `sablony\opravnenia.php` ← `profil.php`, `sablony\detail.php`, `sablony\role_formular.php` (`rola.php` → `sp_matica_nacitaj`).
- Matica: `sablony\matica.php` (moduly `<details>`), `ponuka.js` (počet zapnutých, Rozbaliť/Zbaliť všetko, ľavá lišta v úzkom okne).

## Modul Stolové hry (SQL 059–063)
- Tabuľky a rutiny s predponou `stolove_hry`; zoznam v `HRAME_STOLOVE_HRY_modul_stolove_hry.md`.
- Závisí od jadra: `pouzivatelia`, `komponenty`, `prava`, `role_prava`, `texty`, `fn_ma_pravo`, `sp_audit_zapis`. Jadro od modulu nezávisí.
- Do jadra pribudlo (všeobecne pre moduly): `Db` číta `src/*/procedury.php`, `Sablona` číta `src/*/menu.php`, `zaklad.php` pripája štýl a skript modulu, `Hlavicky::posli(true)` povolí volania na tento web (len editor).

## Modul Hry: mazanie, upozornenia, schvaľovanie (SQL 115–122)
| Objekt | Volá ho | Závisí od |
|---|---|---|
| `stolove_hry.zmazane*`, `id_pouzivatelia_zmazal`, `stav_pred`, `id_stolove_hry_povodna`, `povodna_verzia` | procedúry modulu | `pouzivatelia` |
| `stolove_hry_priebeh`, `stolove_hry_verzie` | `sp_stolove_hry_priebeh`, `_verzie`, `_rozhodni`, `_verzia_uloz` | `stolove_hry`, `pouzivatelia`, nastavenie `stolove_hry.historia_verzii` |
| `sp_stolove_hry_kos`, `_obnov`, `_zmaz_natrvalo` | `stolove_hry\zmazane.php` | `sp_totp_krok_over` |
| `sp_stolove_hry_subory_hry`, `_subor_volny` | `Subory::zmazVolne` (`zmazane.php`, `uprava.php`, `ziadosti.php`) | `stolove_hry_prilohy`, `stolove_hry_verzie` |
| `sp_stolove_hry_kopia` | `hra.php` | komponenty, prílohy, sekcie, väzby |
| `sp_stolove_hry_kopia_zrus`, `_upravuju` | `uprava.php` | `stolove_hry` |
| `sp_stolove_hry_rozhodni`, `_ziadosti` | `ziadosti.php` | `sp_stolove_hry_stav`, `Hra::zmeny` |
| `sp_stolove_hry_upozornenia`, `_vratene`, `_schvalene` | `menu.php` → `Sablona`, `sablony\menu_upozornenia.php` | `stolove_hry_priebeh` |
| `stolove_hry\ziadosti.php`, `sablony\stolove_hry_ziadosti.php` | ľavá lišta, upozornenia | `Hra`, `Subory` |