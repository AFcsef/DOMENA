# HRAME_STOLOVE_HRY – záloha a obnova databázy

Aktualizované: 23. 12. 2026 (AFCSEF-PC)

## Skúška obnovy 23. 12. 2026: úspešná (0 rozdielov)
- Cieľ: prenosný MariaDB 11.4.13 (`D:\CLAUDE\NASTROJE\mariadb`), len 127.0.0.1, po skúške vypnutý a dáta kópie zmazané. Ostrá databáza sa len čítala.
- Zhoda: 17 tabuliek (štruktúra aj 1329 riadkov), 69 procedúr a funkcií, 219 parametrov, 2 triggery; procedúra v kópii funguje.

## Nájdené a opravené chyby zálohy
- Chýbalo predvolené porovnávanie databázy: po obnove procedúry padali (`Illegal mix of collations`).
- Chýbal `sql_mode` a porovnávanie pripojenia pri procedúrach a triggeroch.
- Obnova klientom bez `--comments` by z procedúr odstránila komentáre.
- **Zálohy staršie ako 23. 12. 12:44** tieto údaje nemajú: dáta sú v nich celé, ale pred obnovou treba nastaviť porovnávanie databázy na `utf8mb4_unicode_ci` (skontrolovať) a `sql_mode` bez `STRICT_TRANS_TABLES`.

## Postup
- Záloha: `php SQL\nastroje\db.php zaloha <súbor.sql>` (kópia do `Z:\Zálohy\DOMENA\SQL_DB\`).
- Skúška obnovy: `SQL\nastroje\obnova.ps1` (urobí zálohu aj priečinok `Zaloha_KOD_AI\HRAME_STOLOVE_HRY_<čas>\SQL_DB\`, obnoví a porovná).
- Obnova naostro: `mariadb --default-character-set=utf8mb4 --binary-mode --comments <databáza> < záloha.sql` (len po dohode).
## Opakovaná skúška 23. 12. 2026 13:24
- Nová záloha, obnova 0 rozdielov; navyše všetkých 19 súborov databázových skúšok prešlo nad obnovenou kópiou (`obnova.ps1` ich odteraz spúšťa vždy).
