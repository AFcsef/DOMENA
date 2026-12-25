# HRAME_STOLOVE_HRY – metadáta modulu `stolove_hry`
Aktualizované: 25. 12. 2026 21:42 (AFcsef-PC). Vytvorené automaticky z databázy (`SQL\metadata_modulov.php`), neupravovať ručne.

Odoberateľný modul, závisí od jadra.

## Časti
| kod | nazov | verzia | aktivny |
|---|---|---|---|
| stolove_hry | Hry | 1.0 | 1 |

## Oprávnenia
| kod | nazov | akcia | vyzaduje_2fa |
|---|---|---|---|
| stolove_hry.aktivovat | Zapnúť a vypnúť modul | osobitne | 0 |
| stolove_hry.filter_vlastnikov | Filtrovať hry podľa vlastníka | vidi | 0 |
| stolove_hry.navrhnut | Navrhnúť hru | prida | 0 |
| stolove_hry.schvalit | Schváliť hru | osobitne | 0 |
| stolove_hry.upravit | Upravovať hry | upravi | 0 |
| stolove_hry.upravit_rozsahy | Upraviť ponuky hodnôt (rozsahy) | osobitne | 0 |
| stolove_hry.zmazat | Zmazať hru | zmaze | 1 |
| stolove_hry.zobrazit | Zobraziť katalóg hier | vidi | 0 |

## Roly, ktoré modul priniesol
Žiadne.

## Nastavenia
| kod | hodnota | predvolena | min_hodnota | max_hodnota | jednotka |
|---|---|---|---|---|---|
| stolove_hry.historia_verzii | 10 | 10 | 1 | 100 |  |

## Texty (počet podľa skupiny kľúčov)
| skupina | pocet |
|---|---|
| stolove_hry | 313 |

## Tabuľky
`stolove_hry`, `stolove_hry_autori`, `stolove_hry_druhy`, `stolove_hry_hry_autori`, `stolove_hry_hry_druhy`, `stolove_hry_hry_vydavatelia`, `stolove_hry_komponenty`, `stolove_hry_oblubeni`, `stolove_hry_pouzivatelia`, `stolove_hry_priebeh`, `stolove_hry_prilohy`, `stolove_hry_rozsahy`, `stolove_hry_sekcie`, `stolove_hry_sekcie_polozky`, `stolove_hry_skupiny`, `stolove_hry_skupiny_clenovia`, `stolove_hry_sukromie`, `stolove_hry_vazby`, `stolove_hry_verzie`, `stolove_hry_vydavatelia`, `stolove_hry_zobrazenie`

## Procedúry a funkcie
`fn_stolove_hry_otlacok`, `fn_stolove_hry_smie_upravit`, `fn_stolove_hry_verejne`, `fn_stolove_hry_vidi`, `fn_stolove_hry_zbierka_verejna`, `sp_stolove_hry_casti`, `sp_stolove_hry_cast_zmaz`, `sp_stolove_hry_druhy`, `sp_stolove_hry_komponenty_ponuka`, `sp_stolove_hry_komponenty_vloz`, `sp_stolove_hry_komponent_uloz`, `sp_stolove_hry_kopia`, `sp_stolove_hry_kopia_zrus`, `sp_stolove_hry_kos`, `sp_stolove_hry_mam_chcem`, `sp_stolove_hry_mena_uloz`, `sp_stolove_hry_nacitaj`, `sp_stolove_hry_nazvy`, `sp_stolove_hry_oblubeny_uloz`, `sp_stolove_hry_obnov`, `sp_stolove_hry_obrazky_poradie`, `sp_stolove_hry_otlacky`, `sp_stolove_hry_over_citat`, `sp_stolove_hry_over_upravu`, `sp_stolove_hry_over_zaklad`, `sp_stolove_hry_oznamenia`, `sp_stolove_hry_pocty`, `sp_stolove_hry_podla_nazvu`, `sp_stolove_hry_polozka_uloz`, `sp_stolove_hry_posun`, `sp_stolove_hry_precitane`, `sp_stolove_hry_priebeh`, `sp_stolove_hry_priloha_uloz`, `sp_stolove_hry_riadok_over`, `sp_stolove_hry_rozhodni`, `sp_stolove_hry_rozsahy`, `sp_stolove_hry_rozsah_uloz`, `sp_stolove_hry_schvalene`, `sp_stolove_hry_sekcia_uloz`, `sp_stolove_hry_skupina_uloz`, `sp_stolove_hry_skupina_zmaz`, `sp_stolove_hry_skupiny`, `sp_stolove_hry_skupiny_poradie`, `sp_stolove_hry_stav`, `sp_stolove_hry_subor`, `sp_stolove_hry_subory_hry`, `sp_stolove_hry_subor_volny`, `sp_stolove_hry_sukromie`, `sp_stolove_hry_sukromie_uloz`, `sp_stolove_hry_uloz`, `sp_stolove_hry_upozornenia`, `sp_stolove_hry_upravuju`, `sp_stolove_hry_vazba_pridaj`, `sp_stolove_hry_verzia_uloz`, `sp_stolove_hry_verzie`, `sp_stolove_hry_vlastnici`, `sp_stolove_hry_vratene`, `sp_stolove_hry_zakaz`, `sp_stolove_hry_zaklad_pridaj`, `sp_stolove_hry_zaznam`, `sp_stolove_hry_zbierky`, `sp_stolove_hry_ziadosti`, `sp_stolove_hry_zmaz`, `sp_stolove_hry_zmaz_natrvalo`, `sp_stolove_hry_zobrazenie`, `sp_stolove_hry_zobrazenie_uloz`, `sp_stolove_hry_zoznam`
