# HRAME_STOLOVE_HRY – metadáta modulu `jadro`
Aktualizované: 26. 12. 2026 12:22 (AFcsef-PC). Vytvorené automaticky z databázy (`SQL\metadata_modulov.php`), neupravovať ručne.

Hlavný modul (jadro): nedá sa vypnúť ani odobrať, ostatné moduly na ňom stoja.

## Časti
| kod | nazov | verzia | aktivny |
|---|---|---|---|
| pouzivatelia | Používatelia | 1.0 | 1 |
| nastavenia | Nastavenia webu | 1.0 | 1 |
| vzhlad | Vzhľad | 1.0 | 1 |
| texty | Texty a bubliny | 1.0 | 1 |
| jadro | Spoločné | 1.0 | 1 |

## Oprávnenia
| kod | nazov | akcia | vyzaduje_2fa |
|---|---|---|---|
| nastavenia.rozlozenie | Meniť rozloženie hlavnej stránky | osobitne | 0 |
| nastavenia.spravovat | Spravovať nastavenia | upravi | 0 |
| nastavenia.zobrazit | Zobraziť nastavenia | vidi | 0 |
| pouzivatelia.deaktivovat | Deaktivovať účty | osobitne | 0 |
| pouzivatelia.email_zmenit | Zmeniť e-mail používateľa | osobitne | 0 |
| pouzivatelia.gdpr | Export a anonymizácia údajov (GDPR) | osobitne | 1 |
| pouzivatelia.pozyvat | Pozývať nových používateľov | prida | 0 |
| pouzivatelia.reset_2fa | Zrušiť dvojfaktorové overenie používateľa | osobitne | 1 |
| pouzivatelia.spravovat | Spravovať používateľov | upravi | 0 |
| pouzivatelia.zalozny_email | Zmeniť môj záložný e-mail | osobitne | 0 |
| pouzivatelia.zobrazit | Zobraziť používateľov | vidi | 0 |
| texty.upravit | Upraviť texty | upravi | 0 |
| texty.upravit_email | Upraviť texty e-mailov | osobitne | 1 |
| texty.vidi | Zobraziť texty | vidi | 0 |
| vzhlad.upravit | Upraviť vzhľad webu | upravi | 0 |

## Roly, ktoré modul priniesol
Žiadne.

## Nastavenia
| kod | hodnota | predvolena | min_hodnota | max_hodnota | jednotka |
|---|---|---|---|---|---|
| bublina_oneskorenie_ms | 700 | 700 | 0 | 3000 | ms |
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
| zostat_prihlaseny_dni | 30 | 30 | 1 | 90 | dni |
| zostat_prihlaseny_dni_admin | 7 | 7 | 1 | 30 | dni |

## Texty (počet podľa skupiny kľúčov)
| skupina | pocet |
|---|---|
| detail | 25 |
| dvojfaktor | 7 |
| email | 28 |
| heslo | 41 |
| jadro | 49 |
| jednotka | 15 |
| matica | 9 |
| moduly | 42 |
| nastavenia | 9 |
| nastavenie_2fa | 36 |
| overenie | 6 |
| pozvanky | 22 |
| prihlasenie | 15 |
| profil | 28 |
| registracia | 14 |
| role | 36 |
| simulacia | 7 |
| sprava_textov | 27 |
| sprievodca | 3 |
| strankovanie | 7 |
| uvod | 6 |
| vzhlad | 50 |
| zalozne_kody | 7 |
| zoznam | 19 |

## Tabuľky
`audit_zmien`, `dovercive_zariadenia`, `komponenty`, `nastavenia`, `overovacie_tokeny`, `pouzivatelia`, `pouzivatelia_prava`, `pouzivatelia_role`, `pouzivatelia_vzhlad`, `pouzivatelia_zalozny_email`, `pouzivatelia_zoznamy`, `pozvanky`, `pozvanky_historia`, `prava`, `prazdne_zalozky`, `prihlasenia`, `prihlasovacie_pokusy`, `role`, `role_prava`, `texty`, `vzhlad`, `zalozne_kody`

## Procedúry a funkcie
`fn_chraneny_ucet`, `fn_je_admin`, `fn_je_hash`, `fn_je_spravca`, `fn_ma_pravo`, `fn_nastavenie`, `fn_otlacok_uctu`, `fn_prihlasenie_platne_do`, `fn_simulacia`, `fn_smie_spravovat_rolu`, `fn_texty_povinne_ok`, `fn_texty_symboly_ok`, `fn_vyzadovane_overenie`, `sp_admin_dopln_prava`, `sp_audit_zapis`, `sp_bublina_nacitaj`, `sp_dovercive_zariadenia_zrus`, `sp_dovercive_zariadenie_over`, `sp_dovercive_zariadenie_pridaj`, `sp_dvojfaktor_over_udaje`, `sp_dvojfaktor_uloz_udaje`, `sp_dvojfaktor_vypni`, `sp_dvojfaktor_zalozne_kody_pocet`, `sp_dvojfaktor_zalozny_kod_pouzi`, `sp_dvojfaktor_zapni`, `sp_dvojfaktor_zmen`, `sp_dvojfaktor_zmen_over`, `sp_dvojfaktor_zrus_nudzovo`, `sp_dvojfaktor_zrus_spravcom`, `sp_dvojfaktor_zrus_udaje`, `sp_email_ziadost_stav`, `sp_heslo_politika`, `sp_instalacia_prvy_admin`, `sp_komponenty_aktivne`, `sp_komponenty_moduly`, `sp_komponenty_nastav_aktivny`, `sp_komponenty_nastav_zobrazenie`, `sp_komponenty_zalozky`, `sp_matica_nacitaj`, `sp_nastavenia_zmen`, `sp_nastavenia_zoznam`, `sp_overovacie_tokeny_over`, `sp_overovacie_tokeny_poziadaj`, `sp_pouzivatelia_anonymizuj`, `sp_pouzivatelia_deaktivuj`, `sp_pouzivatelia_efektivne_prava`, `sp_pouzivatelia_email_zmen_spravca`, `sp_pouzivatelia_email_zmen_ziadost`, `sp_pouzivatelia_export`, `sp_pouzivatelia_heslo_reset`, `sp_pouzivatelia_heslo_zmen`, `sp_pouzivatelia_pridaj`, `sp_pouzivatelia_prihlasenie_ok`, `sp_pouzivatelia_prihlasenie_zlyhalo`, `sp_pouzivatelia_relacia_platna`, `sp_pouzivatelia_role_vymen`, `sp_pouzivatelia_role_zoznam`, `sp_pouzivatelia_totp_krok`, `sp_pouzivatelia_vyber_podla_id`, `sp_pouzivatelia_vyber_podla_mena`, `sp_pouzivatelia_zmen`, `sp_pouzivatelia_zoznam`, `sp_pozvanky_over_pravo`, `sp_pozvanky_prijmi`, `sp_pozvanky_vytvor`, `sp_pozvanky_zoznam`, `sp_pozvanky_zrus`, `sp_prazdne_zalozky_nastav`, `sp_prazdne_zalozky_zoznam`, `sp_prihlasenia_zoznam`, `sp_prihlasenia_zrus_ostatne`, `sp_prihlasenie_obnov`, `sp_prihlasenie_otlacok`, `sp_prihlasenie_platne`, `sp_prihlasenie_pridaj`, `sp_prihlasenie_zrus`, `sp_prihlasovacie_pokusy_pocet_ip`, `sp_prihlasovacie_pokusy_vycisti`, `sp_profil_zmen`, `sp_registracia_over`, `sp_role_dokonci_vymeny`, `sp_role_nacitaj_zamkni`, `sp_role_nastav_aktivna`, `sp_role_overenie_nastav`, `sp_role_over_upravu`, `sp_role_prava_uloz`, `sp_role_pridaj`, `sp_role_zmaz`, `sp_role_zmen`, `sp_role_zoznam`, `sp_simulacia_smie`, `sp_simulacia_ukonci`, `sp_simulacia_zacni`, `sp_strankovanie_nacitaj`, `sp_strankovanie_uloz`, `sp_texty_nacitaj`, `sp_texty_obnov_predvoleny`, `sp_texty_over_upravu`, `sp_texty_pocty`, `sp_texty_uloz`, `sp_texty_zoznam`, `sp_totp_krok_over`, `sp_vzhlad_farby_povol`, `sp_vzhlad_logo`, `sp_vzhlad_nacitaj`, `sp_vzhlad_osobny_nacitaj`, `sp_vzhlad_osobny_zmen`, `sp_vzhlad_zmen`, `sp_zalozny_email_nacitaj`, `sp_zalozny_email_odstran`, `sp_zalozny_email_ziadost`
