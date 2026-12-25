# Obrázky – opravené verzie a nasadenie

## Kde sú
- Originály (nemeniť): `PHP\data\HRAME_STOLOVE_HRY\subory\stolove_hry\<hash>.<prípona>`
- Ručne opravené kópie v plnom rozlíšení: `PHP\data\HRAME_STOLOVE_HRY\subory\stolove_hry\opravene\<rovnaký hash>.png`
- Náhľady (to, čo vidí návštevník): `PHP\data\HRAME_STOLOVE_HRY\subory\stolove_hry\nahlady\<hash>.webp`
- Záloha originálov, opravených kópií a náhľadov: `Z:\Zálohy\DOMENA\Obrazky\` (git ani záloha kódu priečinok `subory` neobsahujú).

## Pri nasadzovaní (publikovaní)
- Na hosting nahrať celý priečinok `subory\stolove_hry` VRÁTANE `opravene\` a `nahlady\`.
- Publikovať sa majú opravené verzie: `Subory::nahlad` berie `opravene\<hash>.png` prednostne pred originálom. Ak náhľady na hostingu chýbajú, vytvoria sa z opravených kópií.
- Po nasadení skontrolovať 9 opravených obrázkov na webe.

## Opravené (2026-12-25)
| hash (začiatok) | hra |
|---|---|
| 0baf10 | Pán Prstenů: Putování po Středozemi – Stínové cesty |
| 1eb8a3, 8f954a | Carcassonne: Mosty a hrady |
| 36b7a4 | Carcassonne |
| 3dd4f4 | Carcassonne: Ovce a kopce |
| a9a207 | Pán Prstenů: Putování po Středozemi |
| c23229 | Carcassonne: Hostince a katedrály (ručný obrys: `HRAME_STOLOVE_HRY_obrys_c23229.txt`) |
| e2cada | Carcassonne: Věž |
| f8490f | Carcassonne: Cirkus |

| 5d1158, a65d73, ed59d9, f7183b, 1dc4a4 | Duna: obsah hier, Nesmrtelnost obsah, Deluxe, žetóny |
| 110485, e7bbc8 | Duna: krabice Nesmrtelnost a Rodové linie (orezané podľa obrysu) |

## Prázdny obrázok
`6b7fa434…e2bbcd0.png` (1×1 bod, 70 B, z importu 2026-12-24) nepatrí k žiadnej hre – v databáze naň nie je odkaz. Nezmazaný.
