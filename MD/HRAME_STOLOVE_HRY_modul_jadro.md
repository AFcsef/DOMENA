# HRAME_STOLOVE_HRY – metadáta modulu `jadro`
Aktualizované: 23. 12. 2026 11:13 (AFcsef-PC). Vytvorené automaticky z databázy (`SQL\metadata_modulov.php`), neupravovať ručne.

Hlavný modul (jadro): nedá sa vypnúť ani odobrať, ostatné moduly na ňom stoja.

## Časti
| kod | nazov | verzia | aktivny |
|---|---|---|---|
| pouzivatelia | Používatelia | 1.0 | 1 |
| nastavenia | Nastavenia webu | 1.0 | 1 |
| texty | Texty a bubliny | 1.0 | 1 |
| jadro | Spoločné | 1.0 | 1 |

## Oprávnenia
| kod | nazov | akcia | vyzaduje_2fa |
|---|---|---|---|
| nastavenia.spravovat | Meniť nastavenia | upravi | 0 |
| nastavenia.zobrazit | Zobraziť nastavenia | vidi | 0 |
| pouzivatelia.deaktivovat | Deaktivovať používateľov | osobitne | 0 |
| pouzivatelia.gdpr | GDPR (anonymizácia, export) | osobitne | 1 |
| pouzivatelia.pozyvat | Pozývať používateľov | prida | 0 |
| pouzivatelia.spravovat | Spravovať používateľov | upravi | 0 |
| pouzivatelia.zobrazit | Zobraziť používateľov | vidi | 0 |
| texty.upravit | Upraviť texty | upravi | 0 |
| texty.upravit_email | Upraviť e-mailové texty | osobitne | 1 |
| texty.vidi | Zobraziť texty | vidi | 0 |

## Roly, ktoré modul priniesol
Žiadne.

## Nastavenia
| kod | hodnota | predvolena | min_hodnota | max_hodnota | jednotka |
|---|---|---|---|---|---|
| dovercive_dni_admin | 7 | 7 | 1 | 30 | dni |
| dovercive_dni_bezny | 30 | 30 | 1 | 90 | dni |
| dovercive_max_zariadeni | 10 | 10 | 1 | 50 | ks |
| heslo_kontrola_unikov | 1 | 1 | 0 | 1 | áno/nie |
| heslo_min_dlzka | 15 | 15 | 15 | 64 | znaky |
| pozvanky_limit_den | 20 | 20 | 1 | 200 | ks |
| pozvanky_platnost_dni | 7 | 7 | 1 | 30 | dni |
| prihlasenie_ip_okno_min | 15 | 15 | 5 | 240 | minúty |
| prihlasenie_ip_pokusy | 20 | 20 | 5 | 500 | pokusy |
| prihlasenie_pokusy | 5 | 5 | 3 | 20 | pokusy |
| prihlasenie_zamok_max_hod | 24 | 24 | 1 | 168 | hodiny |
| prihlasenie_zamok_min | 15 | 15 | 5 | 1440 | minúty |
| relacia_necinnost_min | 30 | 30 | 5 | 480 | minúty |

## Texty (počet podľa skupiny kľúčov)
| skupina | pocet |
|---|---|
| detail | 18 |
| dvojfaktor | 6 |
| email | 16 |
| heslo | 24 |
| jadro | 25 |
| jednotka | 15 |
| matica | 6 |
| moduly | 2 |
| nastavenia | 9 |
| nastavenie_2fa | 36 |
| overenie | 6 |
| pozvanky | 18 |
| prihlasenie | 5 |
| profil | 7 |
| registracia | 13 |
| role | 31 |
| sprievodca | 3 |
| uvod | 6 |
| zalozne_kody | 7 |
| zoznam | 19 |

## Tabuľky
`audit_zmien`, `dovercive_zariadenia`, `komponenty`, `nastavenia`, `overovacie_tokeny`, `pouzivatelia`, `pouzivatelia_prava`, `pouzivatelia_role`, `pozvanky`, `pozvanky_historia`, `prava`, `prihlasovacie_pokusy`, `role`, `role_prava`, `texty`, `zalozne_kody`

## Procedúry a funkcie
`fn_chraneny_ucet`, `fn_je_admin`, `fn_je_hash`, `fn_je_spravca`, `fn_ma_pravo`, `fn_nastavenie`, `fn_smie_spravovat_rolu`, `fn_texty_povinne_ok`, `fn_texty_symboly_ok`, `fn_vyzadovane_overenie`, `sp_admin_dopln_prava`, `sp_audit_zapis`, `sp_dovercive_zariadenia_zrus`, `sp_dovercive_zariadenie_over`, `sp_dovercive_zariadenie_pridaj`, `sp_dvojfaktor_vypni`, `sp_dvojfaktor_zalozne_kody_pocet`, `sp_dvojfaktor_zalozny_kod_pouzi`, `sp_dvojfaktor_zapni`, `sp_heslo_politika`, `sp_instalacia_prvy_admin`, `sp_matica_nacitaj`, `sp_nastavenia_zmen`, `sp_nastavenia_zoznam`, `sp_overovacie_tokeny_over`, `sp_overovacie_tokeny_poziadaj`, `sp_pouzivatelia_anonymizuj`, `sp_pouzivatelia_deaktivuj`, `sp_pouzivatelia_efektivne_prava`, `sp_pouzivatelia_email_zmen_ziadost`, `sp_pouzivatelia_export`, `sp_pouzivatelia_heslo_reset`, `sp_pouzivatelia_heslo_zmen`, `sp_pouzivatelia_pridaj`, `sp_pouzivatelia_prihlasenie_ok`, `sp_pouzivatelia_prihlasenie_zlyhalo`, `sp_pouzivatelia_relacia_platna`, `sp_pouzivatelia_role_vymen`, `sp_pouzivatelia_role_zoznam`, `sp_pouzivatelia_totp_krok`, `sp_pouzivatelia_vyber_podla_id`, `sp_pouzivatelia_vyber_podla_mena`, `sp_pouzivatelia_zmen`, `sp_pouzivatelia_zoznam`, `sp_pozvanky_over_pravo`, `sp_pozvanky_prijmi`, `sp_pozvanky_vytvor`, `sp_pozvanky_zoznam`, `sp_pozvanky_zrus`, `sp_prihlasovacie_pokusy_pocet_ip`, `sp_prihlasovacie_pokusy_vycisti`, `sp_profil_zmen`, `sp_registracia_over`, `sp_role_dokonci_vymeny`, `sp_role_nacitaj_zamkni`, `sp_role_nastav_aktivna`, `sp_role_overenie_nastav`, `sp_role_over_upravu`, `sp_role_prava_uloz`, `sp_role_pridaj`, `sp_role_zmaz`, `sp_role_zmen`, `sp_role_zoznam`, `sp_texty_nacitaj`, `sp_texty_obnov_predvoleny`, `sp_texty_over_upravu`, `sp_texty_uloz`, `sp_texty_zoznam`, `sp_totp_krok_over`

## Vzhľad (SQL 031)
- Komponenta `vzhlad` (súčasť jadra), tabuľka `vzhlad` (1 riadok), procedúry `sp_vzhlad_nacitaj` (verejná, vracia len farbu) a `sp_vzhlad_zmen` (právo `vzhlad.upravit`, audit, verzia).
- Farba musí mať kontrast aspoň 4,5 voči bielej (overuje PHP `Jadro\Vzhlad`), tvar `#rrggbb` stráži aj databáza.

## Vzhľad – voľby (SQL 032, 033)
- `vzhlad`: farba, pozadie, rezim, pismo, velkost, zaoblenie, hustota, logo (PNG ako base64), povolene_farby. Názov webu je text `jadro.web.nazov`.
- `pouzivatelia_vzhlad`: osobné voľby (NULL = podľa webu), animácie.
- Procedúry: `sp_vzhlad_nacitaj`, `sp_vzhlad_logo` (verejné), `sp_vzhlad_zmen`, `sp_vzhlad_farby_povol` (právo `vzhlad.upravit`), `sp_vzhlad_osobny_nacitaj`, `sp_vzhlad_osobny_zmen` (len vlastné).
- Stránky: `vzhlad/index.php`, `vzhlad/moj.php`, `farby.php`, `logo.php`. Voľby sú atribúty na `<html>`, pravidlá v `styl.css`.

## E-mail (SQL 034)
- Práva `pouzivatelia.email_zmenit` (admin) a `pouzivatelia.zalozny_email` (admin, pouzivatel).
- Zmena správcom (detail používateľa): kód 2FA správcu, platí až po potvrdení z odkazu (24 h), oznam na starú adresu; nespráv­ca nesmie meniť účet s právom, ktoré sám nemá.
- Záložný e-mail (`pouzivatelia_zalozny_email`, profil): heslo (+2FA), overenie odkazom; slúži na obnovu hesla; 2FA pri prihlásení ostáva.
- Správa modulov: každý modul je zbalená karta `details.modul`.

## Úprava v riadku (23. 12. 2026)
Vzhľad webu a osobný vzhľad (jedno pole = POST s `pole`, ostatné sa doplnia z uložených), Správa modulov (POST s `vriadku`), zoznam rolí (názov a popis), detail používateľa (e-mail, rola), profil (meno, e-mail, záložný e-mail, heslo, vypnutie 2FA).

## 23. 12. 2026 (noc) – heslá, oprávnenia, bubliny, obrazovka Texty a bubliny
- `HesloPole` – spoločné pole hesla (oko, generátor); pravidlá v `polia_hesla.php` (odporúčané znaky neblokujú).
- Bubliny: `ponuka.js` + `.bublinka`; názov z `title`, vysvetlenie z `data-vysvetlenie` (text z tabuľky `texty`, typ `bublina`).
- Texty a bubliny: `public_html/texty/index.php`, `sablony/texty.php`; procedúry `sp_texty_zoznam`, `sp_texty_pocty`, `sp_texty_uloz`, `sp_texty_obnov_predvoleny`. E-mailové texty vyžadujú čerstvý kód 2FA.
- Pozor na názvy tried CSS: `.karty` patrí tabuľkám na telefóne, `.znacka` hlavičke.

## Simulácia roly (SQL 041)
- Stav drží len relácia webu ($_SESSION['simulacia']); Db ho po pripojení ohlási databáze v @hsh_sim_kto a @hsh_sim_rola. Odhlásenie alebo vypršanie relácie simuláciu zruší.
- fn_simulacia: platí len pre toho istého skutočného správcu (rola admin + 2FA) a nie pre rolu admin. fn_ma_pravo potom dáva presne práva simulovanej roly, fn_je_admin vracia 0. Vie iba ubrať.
- Zmeny sa ukladajú naozaj; sp_audit_zapis ich označí „[simulacia roly N]“. Spustenie a koniec sú v audite (simulacia.zacni, simulacia.ukonci).
- Vlastné 2FA a relácia správcu sa riadia skutočnými rolami.
- Ďalšie moduly: práva overovať cez fn_ma_pravo, inak sa na ne simulácia nevzťahuje.

## Stránkovanie (24. 12.)
Spoločné pre všetky moduly: trieda Hsh\Jadro\Strankovanie a šablóna sablony/strankovanie.php. Nový zoznam zavolá Strankovanie::spracuj a naStranu a pred šablónou nastaví $str.
