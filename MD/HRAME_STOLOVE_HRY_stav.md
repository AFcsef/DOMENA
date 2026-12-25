# HRAME_STOLOVE_HRY – stav a pokračovanie
Aktualizované: 25. 12. 2026 22:42 (AFCSEF-PC)

## Kde pokračovať (stav pred vypnutím PC)
**Hotové (lokálne, na hosting sa nenahralo nič; databáza beží na hostingu, SQL po 122):**
- Mazanie príznakom, stránka Zmazané, podmienky mazania; blok modulu v ľavej lište a upozornenie pri mene.
- Editácia so schvaľovaním: pracovná kópia, stránka žiadostí (schváliť, vrátiť s dôvodom, stiahnuť), e-mail autorovi prepínačom, história verzií, upozornenie pri súbežnej úprave.
- Ceruzka pri každom bloku editora.
- Nepoužité súbory sa mažú pri trvalom zmazaní, zmazaní či nahradení prílohy, zrušení kópie a schválení úpravy.
- Skúšky: editácia 29/29, mazanie 18/18, galéria 12/12, zbierka 22/22 (kópie v PHP\testy\web; bežia z pracovného priečinka relácie, kde sú aj údaje skúšobného účtu).

**Ostáva:**
- Martin vyskúša úpravy a schvaľovanie v prehliadači.
- Skúšobné moduly t_skusobny_1/2 sú ešte v databáze; po vyskúšaní ťahania spustiť SQL\testy\skusobne_moduly_zmazat.sql.
- Pred nasadením: DKIM/SPF/DMARC, zmazať spravca.env, limit nahrávania. Na konci projektu zmazať účet t_test_2fa.
- Nezodpovedaná otázka: ukazovať všetky základné hry na stránke spoločného rozšírenia.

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
| Web: `web_022.ps1` (2FA, profil, roly) | 32/32 |
| Web: `web_role.ps1` (stránky rolí) | 4/4 |

- Staré testy 016, 017b, 022 a kombinácie mali očakávania spred 026 (nesprávca rozdával cudzie práva alebo rolu správcu). Upravené na nové pravidlá.
- `web_022` a `web_role` robia správcovské kroky účtom `t_test_2fa`, preto mu na čas skúšky pridelia rolu správcu a na konci ju zmažú. Posledné zlyhania spôsobilo len kódovanie skriptov (musia byť uložené s BOM).

## Stav databázy
Žiadne skúšobné dáta: 2 účty (správca a trvalý `t_test_2fa` bez roly), 3 roly (admin, používateľ, Martinova `test`), 0 pozvánok. V zázname zmien ostali záznamy zo skúšok.

## Teraz (23. 12.)
- **SQL 027 a 028 spustené** (Martin "spust"): jadro pripravené na moduly, texty Správy modulov. Zálohy `*_uplna_pred_027.sql`, `*_uplna_pred_028.sql`.
- Sekcia **Správa modulov** (`moduly/index.php`, `moduly/nastavenie.php`): nastavenia hlavného modulu. Neoverené: odoslanie formulára zmeny cez web (antivírus zablokoval skúšobný skript `web_028.ps1`); treba vyskúšať ručne.
- **SQL 029 spustené** (Martin "Spust"): jednotky nastavení sa skloňujú. Záloha `*_uplna_pred_029.sql`.
- **Skúška obnovy zo zálohy úspešná** (23. 12.), pozri `HRAME_STOLOVE_HRY_obnova_zo_zalohy.md`; pred mazaním po zálohe sa už netreba pýtať.
- Nové pravidlo: po dohodnutí návrhu SQL a zálohu spúšťať bez otázky (`pravidla_programovania.md`).
- **Nový dizajn nasadený lokálne** (23. 12., SQL 030): lišta s menom a menu, čistá verejná hlavná stránka, svetlý vzhľad, bočný panel v správe, prepínače v právach. **Martin ide testovať.**
- Neskôr (Martin): zmena grafiky webu pre toho, kto na to má právo (modul vzhľadu); odkazy Hry a Rozšírenia v lište až po potvrdení.
- Metadáta modulov: `HRAME_STOLOVE_HRY_modul_*.md`.

## Otvorené a ďalšie kroky
1. Ručné skúšky: `HRAME_STOLOVE_HRY_skusky_rucne.md` (robí Martin).
2. Obnova zo zálohy: treba prázdnu skúšobnú databázu z hostingu.
3. Web nevie dať používateľovi dve roly naraz (databáza áno).
4. Neskôr: nastavenia správcu, výmena telefónu, nové záložné kódy, zoznam zariadení, kód e-mailom, passkey, rola Návštevník, otvorená registrácia (podrobnosti v `plan.md`).
5. Na konci projektu zmazať `t_test_2fa`.

## Ako pokračovať po zapnutí PC
- Web: `spusti_lokalny_web.cmd`.
- Kód: vetva `zaloha-kod` na GitHube a `Z:\Zálohy\DOMENA\Zaloha_KOD_AI\`.
- Skúšobné webové skripty sú v dočasnom priečinku relácie; ich kópia je v `PHP\testy\web\`.

## Teraz (23. 12., poobede)
- Všetky stránky majú biele zaoblené bloky zoskupené podľa obsahu; vizuálna kontrola presahov a orezaní hotová (`testy.md`). Lokálne, na hosting nič. **Martin ide pozrieť.**

## Teraz (23. 12., večer)
- **SQL 031 spustené**: tabuľka `vzhlad`, právo `vzhlad.upravit` (má ho admin), stránka `vzhlad/index.php`, farba sa načíta cez `farby.php`. Zvýraznenia pri myši, klávesnici a ťuknutí v `styl.css`. Lokálne, na hosting nič. **Martin ide pozrieť.**

## Teraz (23. 12.) – vzhľad hotový, nasleduje e-mail
- SQL 032 a 033 spustené. Správa → Vzhľad (pre právo `vzhlad.upravit`) a Môj profil → Vzhľad (každý). Lokálne.
- Ďalej: zmena e-mailu správcom (nové právo) a záložný e-mail s overením (Martin: "ano daj doplnit...").

## Teraz (23. 12. večer)
- Hotové lokálne: vzhľad, zmena e-mailu správcom, záložný e-mail (SQL 034), Správa modulov ako zbalené karty. Čaká na Martinovo vyskúšanie.

## 23. 12. 2026 (večer)
Hotové a lokálne overené: úprava priamo v riadku ceruzkou na celom webe (bez práva sivá). Na hosting sa nič nenahrávalo. Ďalej: Martinova ručná skúška.

## 23. 12. 2026 (noc) – heslá, oprávnenia, bubliny, obrazovka Texty a bubliny
- Hotové lokálne (SQL 035–039b spustené po zálohách): ikonky hesla a zoznam pravidiel, „Vaše oprávnenia“ po komponentoch, zvýraznenie a zaoblenie riadkov, bubliny (názov + vysvetlenie, čas `bublina_oneskorenie_ms` v Správe modulov, na telefóne podržanie prsta), obrazovka `texty/index.php` s povoleniami texty.*.
- Nič nie je nahraté na hosting.
- Otvorené: ručné skúšky Martina (skusky_rucne §14); ikonky práv a rolí ešte nevybral.
- SQL 040: ľavá lišta profilu (Osobné údaje, Heslo a overenie, Vzhľad, Vaše oprávnenia); na telefóne je skrytá ako doteraz bočné menu.

## Simulácia roly (SQL 041, 23. 12.)
- Hotové lokálne: ikonka masky v zozname rolí (len správca), štítok „Simulácia: rola ✕“ v hornej lište, kliknutím sa ukončí. Nič na hostingu.
- Ďalej: Martinova ručná skúška.
## 23. 12. 2026 – spoločná lišta, pojmy, klikací riadok (SQL 042, 043, 043a)
- Jedna ľavá lišta (Môj profil + Správa) na všetkých stránkach profilu aj správy; na telefóne sú tie isté skupiny v menu.
- Časti profilu sú samostatné pohľady: profil.php?cast=zabezpecenie | opravnenia (žiadne skrolovanie na kotvy).
- Pojmy zjednotené podľa HRAME_STOLOVE_HRY_slovnik_pojmov.md.
- Celý riadok v zozname Používateľov a Rolí vedie na detail (trieda tr.klik, odkaz a.riadok-odkaz).
- Grafické upozornenie na odkaz navrhuje iné vlákno. Nič nie je na hostingu.

## 24. 12. 2026 (po polnoci) – pozvánka, ikonky rolí, stránkovanie (SQL 044, 045)
- Šípka na konci klikateľného riadku (Používatelia, Roly) a rovný pásik vľavo.
- Pozvánka: upraviteľný úvod textu; upravený text sa nikde neukladá (ani do lokálneho logu pošty). Odkaz na registráciu sa pridáva vždy.
- Zoznam rolí: štítky namiesto áno/nie, skrytý kód roly, v riadku ceruzka, štít (oprávnenia), maska (simulácia).
- Textové polia: výška podľa textu, dajú sa ťahať nadol.
- Stránkovanie vo všetkých zoznamoch (Používatelia, Pozvánky, Roly, Texty): 10/20/50/100 alebo vlastný počet 1–200, pamätá sa pre používateľa.
- Texty: „Modul: …“ sa ukáže, až keď pribudne ďalší modul okrem základu.
- Opravené: po úprave textu s filtrom stránka skončila na úvode (presmerovanie nepustilo parametre).
- Na hosting sa nič nenahralo (databáza beží na hostingu, SQL 044 a 045 sú v nej spustené).

### Čo ostáva
- Martinova ručná skúška (skusky_rucne).
- Neskôr: Hry a Rozšírenia v lište, veci k nahratiu na hosting, na konci projektu zmazať t_test_2fa.
- SQL 046: kratší text tlačidla späť v stránkovaní. Posledná záloha: 24. 12. po SQL 046 (SQL\zalohy a Z:\Zálohy\DOMENA). PC vypnuté po dokončení.

## 24. 12. 2026 – zákaz odkazov v texte pozvánky (SQL 047)
- Vo vlastnom texte pozvánky server odmietne odkaz, webovú aj e-mailovú adresu (Pozvanky::obsahujeOdkaz). Jediný odkaz je registračný.
- Skúšky: PHP\testy\test_pozvanka_odkazy.php 33/33, web_044 16/16, test_015 22/0, meranie bez nálezu. Na hosting nič.

- 24. 12.: SQL 048 – osobná voľba Externé odkazy otvárať (Môj vzhľad, predvolene nová karta); externé odkazy sa vypisujú len cez Sablona::externyOdkaz().
- Webové skúšky menia spoločný vzhľad a dáta: nespúšťať, kým Martin ručne testuje (24. 12. mu ukázali tmavú tému a skúšobný názov).

- 24. 12.: počítadlo znakov pri textových poliach (ponuka.js), tabuľka rolí sa pod 1280 px skladá pod seba, SQL 049 hláška pri registrácii v prihlásenom okne.

- 24. 12.: SQL 050/051 – v profile pripomienka pri e-maile po žiadosti o overenie (aj keď sa adresa nedá použiť, web to neprezradí).

- 24. 12.: SQL 052/053 – obsadený e-mail vyzerá ako úspech, majiteľ adresy dostane upozornenie bez odkazu; limit 5 vlastných žiadostí o e-mail za hodinu (sp_email_ziadost_stav). Správca pri zmene cudzieho e-mailu hlášku o obsadenej adrese vidí.

- 24. 12.: SQL 054 – strata telefónu (Zmeniť telefón v profile, právo pouzivatelia.reset_2fa, núdzový skript nudzove\zrus_2fa.cmd, hláška o záložnom kóde); zoznam oprávnení v detaile používateľa a roly; v úzkom okne zbalená ľavá lišta.

- 24. 12.: SQL 055 – matica oprávnení roly podľa variantu C (rozbaľovacie moduly, popis vedľa prepínača, počet zapnutých).

- 24. 12.: Martinove ručné skúšky OK. SQL 057 (oprava poradia pri 2FA), SQL 058 (rada pri novom hesle: nepoužívať heslo z iného účtu; kontrolu voči iným účtom Martin nechce). Celá sada skúšok prešla. PC nevypínať, kým to Martin nepovie.

## Modul Stolové hry (24. 12., SQL 059–063)
- Postavený lokálne: zoznam, stránka hry, editor s náhľadom (počítač a telefón), vloženie zoznamu, rozpracovaná → na schválení → zverejnená, len pre mňa, správa autorovi. Na hosting nič.
- Kód: `src\stolovehry`, `sablony\stolove_hry_*`, `public_html\HRAME_STOLOVE_HRY\stolove_hry`, `assets\*\stolove_hry.*`. Odobratie: `SQL\moduly\stolove_hry_odinstalovanie.sql` a zmazanie týchto súborov.
- Otvorené: stránky hier vidí len prihlásený; nahrávanie súborov na server nie je (len adresy); prenos hier zo starého webu; AI konektor (samostatný modul, zatiaľ neprogramovaný).
- SQL 064 (skupiny odkazov) a 065 (tlačidlá Späť) spustené 24. 12.
- SQL 066 (rozšírenia a duplicity), 067 (ponuka komponentov), 068 (kto a kedy) spustené 24. 12.
- SQL 069, 070 (filter Vlastník) spustené 24. 12.
- SQL 071 (povolenie na filter vlastníkov) spustené 24. 12.

## Prenos hier zo starého webu (24. 12.)
- Skript SQL\import\import_stare_hry.php <id_pouzivatela> <Hra.html> [zapisat] prenesie hru aj s rozšíreniami (bez „zapisat“ len vypíše, čo by zapísal). Existujúcu hru preskočí.
- Prenesené: Pán Prstenů: Putování po Středozemi (+5 rozšírení), Carcassonne (+10). Obrázky sa neprenášajú, PDF odkazujú na starý web.

## 24. 12. večer – modul Hry po novom (SQL 072–082, lokálne)
- Editor: výberové zoznamy, „od ≤ do“, „Vrátiť zmeny“, Späť hore aj dole, prepínače, okrúhle ikonky.
- Obrázky a PDF dvoch importovaných hier sú uložené ako súbory v `PHP\data\HRAME_STOLOVE_HRY\subory\stolove_hry` (nie sú v gite; pri nasadení ich treba nahrať). Import: `SQL\import\import_stare_subory.php`.
- Prihlásený vidí ako hlavnú stránku zoznam hier: len základné hry, kombinovateľný filter (min–max hráčov = hra zvládne celý rozsah, aj s rozšírením).
- Nastavenia hier (`stolove_hry/nastavenia.php`, právo `stolove_hry.upravit_rozsahy`): ponuky hodnôt filtra a editora.
- Pri žiadnej hre zatiaľ nie je „Mám“, preto sa filter Vlastníci nezobrazuje (otázka na Martina).
- Skúšky SQL a PHP prešli okrem staršej test_011 (tabuľka tokenov po ROLLBACK). Webovú skúšku `web_stolove_hry` po zmenách 075–082 treba pustiť, keď Martin netestuje.- 24. 12.: SQL 083-085 spustené (zoznam rozšírení na stránke hry, Zostať prihlásený, prihlásené zariadenia a odhlásenie ostatných). Pred nasadením na hosting spustiť po poradí; tabuľka prihlasenia.

## Zajtra pokračovať (stav pri vypnutí PC, 25. 12. po polnoci)
- Hotové lokálne: SQL po 085. Na hosting sa nič nenahralo (databáza beží na hostingu, SQL sú v nej spustené).
- Martin má vyskúšať: stránku hry so zoznamom rozšírení, Zostať prihlásený (odhlásiť sa a prihlásiť s prepínačom), upozornenie Ste prihlásený aj inde, zoznam zariadení v Moje heslo a overenie.
- Otvorená otázka na Martina: označiť prenesené hry ako Mám (potom sa zobrazí filter Vlastníci)?
- Na mne: pustiť webovú skúšku hier (web_stolove_hry), keď Martin netestuje (zakladá skúšobné hry), a upraviť ju na nové filtre.
- Známa staršia chyba skúšky: test_011 (tabuľka tokenov po ROLLBACK).
- Po zapnutí PC: spusti_lokalny_web.cmd.
- 25. 12.: SQL 086 (verejné zobrazenie zverejnených hier) a 087 (počty hier a rozšírení) spustené lokálne.
- 25. 12.: SQL 088 (filter typov: vždy stačí jeden) spustené lokálne.
- 25. 12.: SQL 089 (rozloženie sekcií popisu) spustené lokálne.
- 25. 12.: SQL 090 (rozbaľovací filter) spustené lokálne.
- 25. 12.: SQL 091 (text Otvoriť) spustené lokálne.
- 25. 12.: náhľady obrázkov 480 px (subory\stolove_hry\nahlady, vytvárajú sa samy); originály ostávajú. Lokálne PHP má zapnuté gd a exif.
- 25. 12.: náhľady sú WebP 720 px s priehľadným pozadím (adresa subor.php?...&n=2), používa ich aj galéria na stránke hry.

## 25. 12. večer: editácia so schvaľovaním
- Hotové a skúšané lokálne (SQL 119): pracovná kópia, stránka žiadostí, história verzií, e-mail prepínačom.
- Ceruzka pri každom bloku je hotová; pri trvalom zmazaní hry sa mažú aj nepoužité súbory (SQL 120, 121).
