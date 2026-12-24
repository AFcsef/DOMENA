<!-- Aktualizované: 22. 12. 2026 · PC: AFCSEF-PC -->
# HRAME_STOLOVE_HRY – závislosti SQL objektov

## Štandard (Martin, 22. 12. 2026)
Opakujúci sa kód v procedúrach a funkciách (v rámci objektu aj medzi objektmi) sa vyberá do samostatnej funkcie alebo procedúry. Platí pre nové aj prepracované SQL.

## Poradie spúšťania
001–011 (spustené) → **012a** nastavenia (spustené 22. 12.) → **012** 2FA a zariadenia (spustené 22. 12.) → **012b** spoločné funkcie (NÁVRH, čaká na „spusti").

## Spoločné objekty
| Objekt | Účel | Používajú |
|---|---|---|
| `fn_ma_pravo(id, kod)` | efektívne právo (zamietnutie vyhráva) | všetky procedúry s právom |
| `fn_nastavenie(kod)` | hodnota nastavenia, neznáma = chyba | zapamätanie zariadenia (a neskôr prihlasovanie) |
| `fn_je_hash(text)` | tvar 64 hex znakov | záložné kódy, zariadenia (012b) |
| `fn_je_admin(id)` | aktívna rola admin | zapamätanie zariadenia (012b) |
| `sp_audit_zapis(...)` | jednotný zápis do `audit_zmien` | všetky nové procedúry (012b) |
| `sp_totp_krok_over(...)` | čerstvosť a jednorazovosť kroku TOTP, uloženie | `sp_nastavenia_zmen`, `sp_dvojfaktor_zapni` (012b); neskôr aj 011 a mazanie |

## Tabuľky a väzby (nové)
- `nastavenia` ← `pouzivatelia` (kto zmenil). Právo `nastavenia.zobrazit`, `nastavenia.spravovat` (rola admin).
- `zalozne_kody` â†’ `pouzivatelia` (CASCADE). `dovercive_zariadenia` â†’ `pouzivatelia` (CASCADE).

## Procedúry (nové) a od čoho závisia
- `sp_nastavenia_zoznam`, `sp_nastavenia_zmen` â† fn_ma_pravo, (012b: sp_audit_zapis, sp_totp_krok_over)
- `sp_dvojfaktor_zapni` ← audit_zmien, `zalozne_kody`, `dovercive_zariadenia`; mení `pouzivatelia`
- `sp_dvojfaktor_zalozny_kod_pouzi`, `sp_dvojfaktor_zalozne_kody_pocet` â† `zalozne_kody`
- `sp_dovercive_zariadenie_pridaj/over`, `sp_dovercive_zariadenia_zrus` â† `fn_nastavenie`, `pouzivatelia.heslo_zmenene_o`

## Známe opakovania v starších objektoch (na prepracovanie v samostatnom kroku)
- zápis do `audit_zmien` priamym INSERT v 007–011 (nahradiť `sp_audit_zapis`)
- kontrola kroku TOTP v `sp_pouzivatelia_totp_krok` (nahradiť `sp_totp_krok_over`)
- pevné čísla limitov prihlasovania (nahradiť `fn_nastavenie`)
