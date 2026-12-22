# HRAME_STOLOVE_HRY – stav a pokračovanie
Aktualizované: 23. 12. 2026 00:45 (AFCSEF-PC)

## Kde sme
- Lokálny web (správa používateľov, prihlásenie, roly, pozvánky, 2FA, profil). Na hosting sa nič nenahralo, len databáza beží na hostingu.
- **SQL 026 spustené** (Martin „Ano“, 23. 12. 00:18): 3 nové funkcie, 7 procedúr. Záloha pred ním: `SQL\zalohy\zaloha_2026-12-23_*_uplna_pred_026.sql` a kópia v `Z:\Zálohy\DOMENA\SQL_DB\`.
- Súbor `026_navrh_prava_v_rolach.sql` je spustený (názov ostal).

## Výsledky skúšok po 026
| Skúška | Výsledok |
|---|---|
| Všetky `SQL\testy\test_*.php` a `PHP\testy\test_*.php` | prešli (roly a kombinácie 39/39) |
| Súbeh `soubeh_2026-12-22.php` | 4/4 |
| Web: roly a kombinácie (14 účtov, 6 rolí, zmazané) | 100/100 |
| Web: hranice nesprávcu (nová, `web_026.ps1`) | 4/4 |
| Web: útoky a vstupy | 35/35 |
| Web: `web_022.ps1` a `web_role.ps1` | **neoverené po 026**, pozri nižšie |

- Staré testy 016, 017b, 022 a kombinácie mali očakávania spred 026 (nesprávca rozdával cudzie práva alebo rolu správcu). Upravené na nové pravidlá.
- `web_022` a `web_role` robia správcovské kroky účtom `t_test_2fa`, ktorý nie je správca, čo 026 zakazuje. Po dočasnom pridelení roly správcu (skript ju na konci zmaže) stále zlyhávajú hneď pri úprave roly; príčina sa zisťuje. Nie je to potvrdená chyba webu.

## Stav databázy
Žiadne skúšobné dáta: 2 účty (správca a trvalý `t_test_2fa` bez roly), 3 roly (admin, používateľ, Martinova `test`), 0 pozvánok. V zázname zmien ostali záznamy zo skúšok.

## Otvorené a ďalšie kroky
1. Dokončiť `web_022.ps1` a `web_role.ps1`.
2. Ručné skúšky: `HRAME_STOLOVE_HRY_skusky_rucne.md` (robí Martin).
3. Obnova zo zálohy: treba prázdnu skúšobnú databázu z hostingu.
4. Web nevie dať používateľovi dve roly naraz (databáza áno).
5. Neskôr: nastavenia správcu, výmena telefónu, nové záložné kódy, zoznam zariadení, kód e-mailom, passkey, rola Návštevník, otvorená registrácia (podrobnosti v `plan.md`).
6. Na konci projektu zmazať `t_test_2fa`.

## Ako pokračovať po zapnutí PC
- Web: `spusti_lokalny_web.cmd`.
- Kód: vetva `zaloha-kod` na GitHube a `Z:\Zálohy\DOMENA\Zaloha_KOD_AI\`.
- Skúšobné webové skripty sú v dočasnom priečinku relácie; ich kópia je v `PHP\testy\web\`.
