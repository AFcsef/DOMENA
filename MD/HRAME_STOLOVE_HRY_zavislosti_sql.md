<!-- AktualizovanĂ©: 22. 12. 2026 Â· PC: AFCSEF-PC -->
# HRAME_STOLOVE_HRY â€“ zĂˇvislosti SQL objektov

## Ĺ tandard (Martin, 22. 12. 2026)
OpakujĂşci sa kĂłd v procedĂşrach a funkciĂˇch (v rĂˇmci objektu aj medzi objektmi) sa vyberĂˇ do samostatnej funkcie alebo procedĂşry. PlatĂ­ pre novĂ© aj prepracovanĂ© SQL.

## Poradie spĂşĹˇĹĄania
001â€“011 (spustenĂ©) â†’ **012a** nastavenia (spustenĂ© 22. 12.) â†’ **012** 2FA a zariadenia (spustenĂ© 22. 12.) â†’ **012b** spoloÄŤnĂ© funkcie (NĂVRH, ÄŤakĂˇ na â€žspusti").

## SpoloÄŤnĂ© objekty
| Objekt | ĂšÄŤel | PouĹľĂ­vajĂş |
|---|---|---|
| `fn_ma_pravo(id, kod)` | efektĂ­vne prĂˇvo (zamietnutie vyhrĂˇva) | vĹˇetky procedĂşry s prĂˇvom |
| `fn_nastavenie(kod)` | hodnota nastavenia, neznĂˇma = chyba | zapamĂ¤tanie zariadenia (a neskĂ´r prihlasovanie) |
| `fn_je_hash(text)` | tvar 64 hex znakov | zĂˇloĹľnĂ© kĂłdy, zariadenia (012b) |
| `fn_je_admin(id)` | aktĂ­vna rola admin | zapamĂ¤tanie zariadenia (012b) |
| `sp_audit_zapis(...)` | jednotnĂ˝ zĂˇpis do `audit_zmien` | vĹˇetky novĂ© procedĂşry (012b) |
| `sp_totp_krok_over(...)` | ÄŤerstvosĹĄ a jednorazovosĹĄ kroku TOTP, uloĹľenie | `sp_nastavenia_zmen`, `sp_dvojfaktor_zapni` (012b); neskĂ´r aj 011 a mazanie |

## TabuÄľky a vĂ¤zby (novĂ©)
- `nastavenia` â† `pouzivatelia` (kto zmenil). PrĂˇvo `nastavenia.zobrazit`, `nastavenia.spravovat` (rola admin).
- `zalozne_kody` â†’ `pouzivatelia` (CASCADE). `dovercive_zariadenia` â†’ `pouzivatelia` (CASCADE).

## ProcedĂşry (novĂ©) a od ÄŤoho zĂˇvisia
- `sp_nastavenia_zoznam`, `sp_nastavenia_zmen` â† fn_ma_pravo, (012b: sp_audit_zapis, sp_totp_krok_over)
- `sp_dvojfaktor_zapni` â† audit_zmien, `zalozne_kody`, `dovercive_zariadenia`; menĂ­ `pouzivatelia`
- `sp_dvojfaktor_zalozny_kod_pouzi`, `sp_dvojfaktor_zalozne_kody_pocet` â† `zalozne_kody`
- `sp_dovercive_zariadenie_pridaj/over`, `sp_dovercive_zariadenia_zrus` â† `fn_nastavenie`, `pouzivatelia.heslo_zmenene_o`

## ZnĂˇme opakovania v starĹˇĂ­ch objektoch (na prepracovanie v samostatnom kroku)
- zĂˇpis do `audit_zmien` priamym INSERT v 007â€“011 (nahradiĹĄ `sp_audit_zapis`)
- kontrola kroku TOTP v `sp_pouzivatelia_totp_krok` (nahradiĹĄ `sp_totp_krok_over`)
- pevnĂ© ÄŤĂ­sla limitov prihlasovania (nahradiĹĄ `fn_nastavenie`)
