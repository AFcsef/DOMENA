<!-- Aktualizované: 24. 12. 2026, 15:59 · PC: AFCSEF-PC -->
# HRAME_STOLOVE_HRY – návrh údajov modulu Hry

**Stav: len návrh** dohodnutý s Martinom (24. 12. 2026) v projektovom chate. V databáze ani v kóde nič z toho nie je. SQL sa pred spustením ukáže a pred zmenou sa zálohuje.

## Tabuľky

| Tabuľka | Stĺpce | Poznámka |
|---|---|---|
| `stolove_hry` | id, nazov VARCHAR(150), typ TINYINT, rok_vydania, hraci_od, hraci_do, minuty_od, minuty_do, vek_od, popis, id_pouzivatelia_vytvoril, id_pouzivatelia_upravil, vytvorene, upravene, verzia | nazov unikátny; typ predvolene 1 = základná hra |
| `stolove_hry_vazby` | id, id_stolove_hry, id_stolove_hry_rozsirenie | dvojica (id_stolove_hry, id_stolove_hry_rozsirenie) unikátna |
| `stolove_hry_pouzivatelia` | id, id_stolove_hry, id_pouzivatelia, mam, chcem, vytvorene, upravene | prepínače „mám“ a „chcem“ priamo na hre, len pre prihlásených |
| `stolove_hry_vydavatelia` | id, nazov, web, aktivny, vytvorene, upravene | web len http/https |
| `stolove_hry_hry_vydavatelia` | id, id_stolove_hry, id_stolove_hry_vydavatelia | prepojenie hry a vydavateľa |
| `stolove_hry_druhy` | id, nazov VARCHAR(60), popis, aktivny, vytvorene, upravene | popis sa ukazuje v bubline; na začiatku 23 druhov zo starého webu |
| `stolove_hry_hry_druhy` | id, id_stolove_hry, id_stolove_hry_druhy | prepojenie hry a druhu |
| `stolove_hry_prilohy` | id, id_stolove_hry, druh, nazov, cesta VARCHAR(500), ulozisko, velkost, jazyk, poradie, hlavny, id_pouzivatelia_vytvoril, vytvorene, upravene | druh: obrázok / súbor / odkaz; ulozisko: server / odkaz |
| `stolove_hry_komponenty` | id, id_stolove_hry, nazov VARCHAR(150), pocet, poradie, vytvorene, upravene | obsah krabice; zatiaľ len navrhnutá, aj jej názov (`komponenty` v jadre sú moduly webu) |

## Pomenovanie odkazov
Cudzí kľúč = `id_` + presný názov odkazovanej tabuľky; druhý odkaz na tú istú tabuľku má príponu (`id_stolove_hry_rozsirenie`). Ak sa tabuľka skráti na `hry`, odkazy budú `id_hry` (názov `stolove_hry` / `hry` ešte Martin nevybral).

## Súbory a prílohy
- Predvolene sa ukladá **len odkaz**.
- Nahratie súboru na server je **zvláštne oprávnenie** s limitom v nastaveniach (server je takmer plný).
- Štruktúra priečinkov ako na starom webe: `Hra/image`, `Hra/download`, `Hra/rozsirenia/…`.
- Rozšírenie k viacerým hrám (napr. Rodové línie pri oboch Dunách) sa uloží **len raz**, pod prvou hrou; ďalšie hry naň ukazujú cez databázu (Martin: „ano treba na to mysliet“).

## Treba doriešiť pri príprave SQL
- Predpona: tabuľky sú `stolove_hry*`, ale modul a jeho práva majú kód `hry`; pravidlo pre moduly žiada tabuľky `<kod>_*` a procedúry `sp_<kod>_*`. Zjednotiť pred vytvorením.
- Typy stĺpcov, ktoré nie sú uvedené vyššie, NULL / NOT NULL a predvolené hodnoty (podľa pravidiel programovania sa uvádzajú pri každom stĺpci).
- Všetky texty modulu do tabuľky `texty`; vzhľad podľa `HRAME_STOLOVE_HRY_dizajn_a_ovladanie.md`.
