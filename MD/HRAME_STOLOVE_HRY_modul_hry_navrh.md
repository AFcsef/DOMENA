<!-- Aktualizované: 24. 12. 2026, 16:10 · PC: AFCSEF-PC -->
# HRAME_STOLOVE_HRY – návrh údajov modulu Hry

**Stav: len návrh** dohodnutý s Martinom (24. 12. 2026) v projektovom chate. V databáze ani v kóde nič z toho nie je. SQL sa pred spustením ukáže a pred zmenou sa zálohuje.

## Tabuľky

| Tabuľka | Stĺpce | Poznámka |
|---|---|---|
| `stolove_hry` | id, nazov VARCHAR(150), typ TINYINT, rok_originalu, rok_czsk, nahoda, stav, hraci_od, hraci_do, minuty_od, minuty_do, vek_od, popis, id_pouzivatelia_vytvoril, id_pouzivatelia_upravil, vytvorene, upravene, verzia | nazov unikátny; typ predvolene 1 = základná hra, medzi hodnotami aj doplnok (nie je rozšírenie); nahoda 1 až 5 alebo neuvedené; stav návrh / schválená podľa oprávnení „Navrhnúť hru“ a „Schváliť hru“ |
| `stolove_hry_vazby` | id, id_stolove_hry, id_stolove_hry_rozsirenie | dvojica (id_stolove_hry, id_stolove_hry_rozsirenie) unikátna |
| `stolove_hry_pouzivatelia` | id, id_stolove_hry, id_pouzivatelia, mam, chcem, vytvorene, upravene | prepínače „mám“ a „chcem“ priamo na hre, len pre prihlásených |
| `stolove_hry_vydavatelia` | id, nazov, web, aktivny, vytvorene, upravene | web len http/https |
| `stolove_hry_hry_vydavatelia` | id, id_stolove_hry, id_stolove_hry_vydavatelia | prepojenie hry a vydavateľa |
| `stolove_hry_druhy` | id, nazov VARCHAR(60), popis, aktivny, vytvorene, upravene | popis sa ukazuje v bubline; na začiatku 25 typov zo starého webu (bod 6 návodu) |
| `stolove_hry_hry_druhy` | id, id_stolove_hry, id_stolove_hry_druhy | prepojenie hry a druhu |
| `stolove_hry_prilohy` | id, id_stolove_hry, druh, nazov, cesta VARCHAR(500), ulozisko, velkost, jazyk, poradie, hlavny, id_pouzivatelia_vytvoril, vytvorene, upravene | druh: obrázok / súbor / odkaz / video (YouTube); odkazy sa zobrazujú v skupinách web, video, na stiahnutie, počítačová verzia; ulozisko: server / odkaz |
| `stolove_hry_komponenty` | id, id_stolove_hry, id_stolove_hry_komponenty, druh, nazov VARCHAR(150), pocet, viac_nez, poradie, vytvorene, upravene | obsah krabice (odsúhlasené); id_stolove_hry_komponenty = nadradený riadok, nepovinný; druh položka / nadpis; viac_nez áno / nie; pocet nepovinný |
| `stolove_hry_autori` | id, nazov, aktivny, vytvorene, upravene | číselník autorov |
| `stolove_hry_hry_autori` | id, id_stolove_hry, id_stolove_hry_autori | prepojenie hry a autora |
| `stolove_hry_sekcie` | id, id_stolove_hry, nadpis, uvod, stlpce, poradie, vytvorene, upravene | napr. príprava, priebeh, koniec hry; stlpce 1 alebo 2, na telefóne vždy 1 |
| `stolove_hry_sekcie_polozky` | id, id_stolove_hry_sekcie, nazov, text, id_stolove_hry_prilohy, poradie, vytvorene, upravene | obrázok (príloha) je nepovinný |

## Obsah balenia na stránke (odsúhlasené)
- Podriadené položky sú odsadené a majú vľavo čiaru.
- Úprava ceruzkou priamo v riadku (✓ uloží, ✕ zruší), ako inde na webe.
- Šípky menia poradie; tlačidlom sa pridá podriadená položka pod riadok.
- Pri zmazaní nadradeného riadku sa web opýta, či zmazať aj položky pod ním.
- Martin: „bude to trochu pracnejsie ziadne kopirovanie zo zdroja“. 
- **„Vložiť zoznam“ (schválené):** skopírovaný text sa rozdelí na riadky: číslo na začiatku = počet, odsadený riadok = podriadená položka, riadok s dvojbodkou = nadpis, „+“ = viac než. Pred uložením je náhľad s možnosťou opravy.
- **Súvislý text bez riadkov (Martin: „treba pocitat aj z neosadenym textom bez enterov“):** web ho delí podľa čiarok, bodkočiariek, odrážok a čísel. V náhľade sa dajú riadky rozdeliť, spojiť a odsadiť; bez potvrdenia sa nič neuloží a žiadna časť textu sa nezahodí.

## Rozpracovaný záznam (Martin:  (Martin: „treba pridat nahlad v editore ako to bude vyzerat“)
- Editor ukazuje, ako bude výsledok vyzerať na stránke, na PC aj na telefóne.
- Pri obsahu balenia sa náhľad mení priebežne pri písaní a úpravách.
- Rovnako je náhľad celej hry (sekcie, prílohy) pred uložením.

## Schvaľovanie (Martin 24. 12.)
- Stavy: **rozpracovaná** (vidí len editor) → **na schválení** (editor a schvaľovateľ) → **zverejnená** (všetci s právom zobraziť).
- Editor si hru môže zverejniť aj bez schválenia; vtedy ju vidí **iba on**, s označením 
Cudzí kľúč = `id_` + presný názov odkazovanej tabuľky; druhý odkaz na tú istú tabuľku má príponu (`id_stolove_hry_rozsirenie`). Martin vybral predponu `stolove_hry` (24. 12. 2026).

## Súbory a prílohy
- Predvolene sa ukladá **len odkaz**.
- Nahratie súboru na server je **zvláštne oprávnenie** s limitom v nastaveniach (server je takmer plný).
- Štruktúra priečinkov ako na starom webe: `Hra/image`, `Hra/download`, `Hra/rozsirenia/…`.
- Rozšírenie k viacerým hrám (napr. Rodové línie pri oboch Dunách) sa uloží **len raz**, pod prvou hrou; ďalšie hry naň ukazujú cez databázu (Martin: „ano treba na to mysliet“).
- Údaje zo starých stránok sa preberajú podľa `D:\CLAUDE\DOMENA\MD\STOLOVE_HRY_pridanie_hry.md` (parametre, typy, obsah balenia, odkazy a videá).

## Skupiny odkazov (Martin: „pri odkazoch moznost pridania nadpisu napr. pocitacove verzie“)
- Odkaz, video alebo súbor môže mať vlastný nadpis skupiny; rovnaké nadpisy sa zobrazia spolu. Bez nadpisu sa zaradí podľa druhu.
- Editor ponúka už použité nadpisy tejto hry.

## Kto a kedy (Martin: „Db si bude pamatat aj kto editoval a kto schvalil a datum“)
- Pri hre sa pamätá kto a kedy ju vytvoril, naposledy upravil a schválil. Zmena stavu sa neráta ako úprava.
- Každá zmena je aj v zázname zmien (audit), teda celá história, nielen posledný stav.
- Na stránke hry a v editore to vidí len ten, kto hru upravuje, schvaľuje alebo ju založil.

## Rozšírenia, duplicity a komponenty (Martin 24. 12.)
- Rozšírenie sa nedá odoslať ani zverejniť bez základnej hry; pri zverejnení pre všetkých musí byť zverejnená aj základná hra.
- Rovnaký názov hry (bez ohľadu na veľkosť písmen, diakritiku a medzery) sa druhýkrát nezapíše; rovnaká väzba tiež nie.
- Pri komponente sa ponúkajú najprv komponenty tej istej hry, jej základnej hry a rozšírení, potom ostatné; vždy sa dá napísať nový.

## Filter Vlastník (Martin 24. 12.)
- Zoznam hier sa dá filtrovať podľa toho, kto hru má, aj viacerých naraz. Ponúkajú sa len tí, ktorí nejakú hru majú.
- Predvolene stačí, že hru má aspoň jeden z vybraných; prepínač „Len hry, ktoré majú všetci vybraní“ to sprísni.
- Rozbaľovací výber s hľadaním mena a prepínačmi; v lište najviac dve mená a „+N“ (kvôli veľkému počtu vlastníkov).
- Filtrovať podľa iných vlastníkov (a vidieť ich mená vo filtri) smie len ten, kto má povolenie „Filtrovať hry podľa vlastníka“ (predvolene len administrátor). Ostatní majú len prepínač „Len moje hry“. Kontroluje to aj databáza (SQL 071).

## AI konektor (Martin: „nezabudni na ai konektor ktory predpripravy edit automaticky“)
- Samostatný odoberateľný modul, **zatiaľ sa neprogramuje** a nič sa nepripája na externé služby.
- Naplní editor z vopred určených zdrojov cez tie isté procedúry ako človek (`sp_stolove_hry_uloz`, `_komponenty_vloz`, `_sekcia_uloz`, `_polozka_uloz`, `_priloha_uloz`), služobným účtom s právom „navrhnúť“.
- Výsledok je vždy **rozpracovaný**, nikdy nie zverejnený; operátor ho skontroluje, doplní a schváli.
- Pôvod údajov (zdroj, dátum) si konektor uloží do vlastnej tabuľky naviazanej na hru, aby sa dal odobrať bez zásahu do modulu Hry.
## Treba doriešiť pri príprave SQL
- Počítačová verzia: prehrávač priamo na stránke alebo len odkaz (nerozhodnuté, predvolene odkaz).
- Rok CZ/SK má v starom návode aj hodnoty „nevydané“ a „neoverené“; treba ich vedieť uložiť.
- **Predpona je `stolove_hry` (rozhodol Martin).** Podľa pravidla pre moduly má rovnaký byť aj kód modulu: tabuľky `stolove_hry_*`, procedúry `sp_stolove_hry_*`, kód komponentu a práva `stolove_hry.*`. Ak je v databáze už modul alebo právo s kódom `hry`, premenuje sa pri SQL modulu (zatiaľ sa nič nemení).
- Typy stĺpcov, ktoré nie sú uvedené vyššie, NULL / NOT NULL a predvolené hodnoty (podľa pravidiel programovania sa uvádzajú pri každom stĺpci).
- Všetky texty modulu do tabuľky `texty`; vzhľad podľa `HRAME_STOLOVE_HRY_dizajn_a_ovladanie.md`.
