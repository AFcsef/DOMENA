<!-- Aktualizované: 24. 12. 2026, 15:59 · PC: AFCSEF-PC -->
# HRAME_STOLOVE_HRY – pravidlá pre programovanie

Záväzné pravidlá, ktoré určil Martin (zdroje: jeho pokyny v projektovom vlákne, KODEX D:\.env\KODEX.md a schválený plán). Pri konflikte pravidla s funkciou platí bezpečnosť a Martinovi sa to oznámi. Čo tu nie je, sa nedomýšľa, ale sa ho spýtame.

## 1. Bezpečnosť (má prednosť)
- Heslá, kľúče a prístupové údaje sa nikdy nepíšu do kódu, chatu, súborov, súhrnov ani pamäte; `.env` sa otvára len na Martinov pokyn a len na prístup; `.env` ani `D:\.env\` sa nenahrávajú nikam.
- Každý vstup sa čistí a overuje (pripravené dotazy, escapovanie výstupu); všetky stránky len cez HTTPS.
- Nahrávanie na server len cez FTPS (explicitné TLS) s certifikátom CN=*.dnsserver.eu od Sectigo, nikdy obyčajné FTP.
- Podozrenie na únik sa hlási okamžite. Nič sa nemaže ani neprepisuje bez povolenia.
- Zmeny na serveri a v databáze len po schválení; SQL sa najprv ukáže (aj opravy, napr. doplnkový krok), pred zmenou DB je záloha.
- Štandardy: PHP 8.4 so `strict_types`, Argon2id, PDO, HTML5, OWASP ASVS 5.0.0, Top 10:2025, NIST SP 800-63B-4, TOTP RFC 6238, TLS 1.2+, CSP/HSTS.

## 2. Databáza
- PHP nepíše priame SQL. Všetko (čítanie aj zápis) ide cez uložené procedúry povolené v zozname (`Db::POVOLENE`, `Db::POVOLENE_OUT`); čo sa dá, rieši trigger. Aplikačný DB účet neskôr len s právom EXECUTE.
- Pomenovanie: slovensky, bez diakritiky, správnou slovenčinou, okrem `id`. Hlavná tabuľka má `id`; číselníky a prepojovacie tabuľky majú vlastné `id` a odkaz `id_<hlavná_tabuľka>`.
- **Odkazy (Martin 24. 12. 2026:  typ, NULL/NOT NULL, jedinečnosť, predvolená hodnota.
- Spoločný kód sa neopakuje: čo sa v procedúrach alebo funkciách opakuje (v rámci objektu aj medzi objektmi), sa vyberie do samostatnej funkcie alebo procedúry (platí pre nový aj prerábaný SQL kód).
- Štandard procedúr (schválený): zamietnuté pravidlom `default-deny` (`p_id_konajuci` + `fn_ma_pravo`, jednotný `PRISTUP_ZAMIETNUTY`), audit do `audit_zmien` (bez hodnôt a tajomstiev), jednotné chybové kódy, prísna validácia, najviac 100 riadkov, žiadny dynamický SQL, nič citlivé vo výstupe, žiadne vlastné zamknutie; zmeny súbežne cez optimistické zamykanie (`KONFLIKT_ZMENY`, `verzia`), jednorazový token formulára, idempotentnosť, pevné poradie zámkov, opakovanie pri deadlocku. Fyzické mazanie vyžaduje čerstvý TOTP kód.
- Texty a regulárne výrazy: kolácia stĺpcov je `_ci`, preto regulárne výrazy s malými písmenami sa píšu s `(?-i)` (inak prejdú aj veľké).

## 3. Texty a bubliny v tabuľke
- Všetky texty webu (stránky, tlačidlá, hlášky, e-maily, bubliny) sú v tabuľke `texty`, nie v kóde; názvy modulov a práv ostávajú v `komponenty` a `prava`.
- PHP číta texty cez triedu `Texty` (`Texty::text()` obyčajný, `Texty::t()` escapovaný); nový text vždy cez kľúč `modul.stranka.prvok`, nový kľúč vzniká migráciou.
- **Zjednotenie textov (Martin 22. 12. 2026):** texty a frázy s rovnakým účelom sa zjednotia do jedného kľúča a jedného znenia; rovnaké znenie sa nevedie pod dvoma kľúčmi. Pred pridaním textu sa hľadá, či už taký účel existuje. Test kontroluje, že v tabuľke nie sú dva rôzne kľúče s rovnakým textom. **Platí aj do budúcna** (aj pre nové moduly a e-maily) a vedie k šetreniu miesta: nič sa neukladá dvakrát, ak to nie je nevyhnutné.
- Hlášky o chybe prihlásenia ostávajú jedna, ktorá neprezradí dôvod.
- Bubliny sa otvárajú ťuknutím alebo klávesom; dôležitá informácia nesmie byť len v bubline.
- E-mailové texty a vzhľad správ sa upravujú len s čerstvým 2FA; texty sú obyčajný text bez HTML, zástupné symboly len z povolených (povinné sa nesmú odstrániť).

## 4. Testy
- Po každej zmene sa testuje; testy zapisujúce do DB bežia v transakcii s ROLLBACK (výnimky len po výslovnom schválení).
- Výsledok každého testu sa zapisuje do `MD\HRAME_STOLOVE_HRY_testy.md` (dátum, čas, PC, krátky výsledok, bez hesiel).
- Pred zmenou sa overí, že regresné testy prechádzajú rovnako ako predtým; chyba, ktorú test nájde, sa opraví a zapíše.

## 5. Zálohy
- Kód sa zálohuje dvoma spôsobmi: na GitHub (len kód, bez hesiel a bez výpisov DB s osobnými údajmi; vetva `zaloha-kod`, nie `main`, najprv skontrolovať zoznam súborov) a lokálne do `Z:\Zálohy\DOMENA\Zaloha_KOD_AI\`. Ak Z: nie je dostupný, zapamätá sa to a urobí sa hneď po sprístupnení.
- Databáza sa zálohuje do `SQL_DB` (`Z:\Zálohy\DOMENA\SQL_DB\`) vždy pred zmenou DB.

## 6. Dokumentácia
- Všetky .md sa ukladajú do `D:\CLAUDE\DOMENA\HRAME_STOLOVE_HRY\MD\` a kópia do `D:\CLAUDE\MD\`; v hlavičke je dátum, čas a PC (`<!-- Aktualizované: 22. 12. 2026, 18:20 · PC: AFCSEF-PC -->`).
- Prehľad objektov a závislostí (`HRAME_STOLOVE_HRY_objekty_zavislosti.md`) sa aktualizuje po každej zmene objektu (tabuľka, procedúra, trigger, funkcia, udalosť, PHP súbor či trieda, SQL skript).
- Výstupy pre Martina idú do `D:\CLAUDE\DOWNLOAD\`.

## 7. Postup práce
- Nová funkcia: návrh a plán do MD, SQL na schválenie, potom záloha, spustenie, test, zápis testu a aktualizácia prehľadu objektov.
- Nasadenie na server až po lokálnom teste a Martinovom schválení; na server zatiaľ nič nejde (bez verejnej adresy; odkaz z `/public_html/index.html` až neskôr).
- **Zmeny v DB z PHP:** každá meniaca procedúra sa volá cez `Db::zmena()` alebo v `Db::transakcia()`, nikdy cez samotné `Db::vola()` (22. 12. 2026).

## Heslá a vstupy podľa najnovších štandardov (Martin 22. 12. 2026: „vsetko najnovsy standart“)
Zdroj overený 22. 12. 2026: NIST SP 800-63B-4, OWASP Authentication, Password Storage a Input Validation Cheat Sheet. Pri ďalších zmenách znenie znova overiť.
- **Dĺžka:** najmenej 15 znakov (heslo môže byť jediný faktor), najviac 200, heslo sa nikdy neskracuje.
- **Žiadne vynútené zloženie** (veľké písmená, číslice, znaky), žiadna pravidelná výmena, žiadne nápovede ani kontrolné otázky. Zmena len pri podozrení na únik.
- **Blokované heslá:** časté, uniknuté a rovnaké ako meno alebo e-mail. Porovnáva sa celé heslo, nie jeho časti. Používateľ dostane dôvod.
- **Pohodlie:** vkladanie, správca hesiel a zobrazenie hesla musia fungovať; povolené sú medzery a Unicode (pred hashovaním NFC, na hostingu treba `intl`).
- **Uloženie:** Argon2id najmenej 19 MiB, 2 iterácie, 1 vlákno; po zmeraní na hostingu zvýšiť.
- **Pokusy:** obmedzenie na účet aj na adresu, chybové správy bez prezradenia, či účet existuje.
- **Vstupy:** vždy kontrola na serveri (povolený zoznam, dĺžka, rozsah, celá hodnota), neplatná požiadavka sa odmietne celá. Poškodené UTF-8 a nulové znaky odmieta `Vstup`. Výstup sa vždy escapuje, odkazy v e-mailoch sa skladajú z konfigurácie, nie z hlavičky Host.

## Žiadny text v kóde a sprievodca 2FA (Martin 22. 12. 2026)
- Všetky texty (stránky, e-maily, JavaScript) sú v tabuľke `texty`.
- **Jediná výnimka (Martin: „suhlas“):** záložné vety pre výpadok databázy, teda `Texty::ZALOHA` a chybová stránka v `src/zaklad.php`. Ďalšie sa nepridávajú.
- **Pridanie druhého overenia má vždy sprievodcu krok za krokom**, pre každý jeho druh a na každom mieste, kde sa pridáva.

## Spúšťanie SQL (Martin 23. 12. 2026: „Navrhy konzultujeme spustenie sql prikazov a zalohu sa ma uz nedopituj“)
- Návrh (čo sa zmení a prečo) sa s Martinom konzultuje.
- Po dohode sa bez ďalšej otázky urobí úplná záloha DB, spustí SQL, otestuje a oznámi výsledok.
- Po zálohe sa netreba pýtať ani pri mazaní, ktoré patrí k dohodnutému návrhu (Martin 23. 12. 2026; podmienka - úspešná skúška obnovy zo zálohy - splnená v ten istý deň). Mazanie mimo návrhu alebo nečakane veľké sa potvrdzuje. Zálohovať vždy cez `SQL\nastroje\db.php`. Pravidlo neplatí pre nahrávanie na hosting.

## Vizuálna kontrola (záväzné, Martin 23. 12.)
- Po každej zmene, ktorá sa prejaví na webe, urobiť aj vizuálnu kontrolu na PC aj telefóne: žiadne orezania, presahy mimo bloku ani vodorovné posúvanie.
- Postup: `PHP\testy\web\web_dizajn.ps1` (uloží všetky stránky), potom `meranie_vzhladu.ps1` (šírky 320–1920 px, otvorené menu, dlhé texty) a pozrieť snímky obrazovky.
- Novú stránku pridať do `web_dizajn.ps1`.

## Úprava údajov na stránke (záväzné, 23. 12. 2026)
- Upravuje sa priamo v riadku: okrúhla ceruzka → na mieste formulár so zelenou ✓ (Uložiť) a ✕ (Zrušiť, aj Esc). Neotvára sa nová stránka ani karta.
- Bez práva je ceruzka sivá a neaktívna. Právo vždy stráži aj server a databáza.
- Použiť spoločný prvok `src/jadro/Riadok.php` (`Riadok::ceruzka`, `tlacidla`, `koniec`) a triedy `riadky/riadok`; platí aj pre ďalšie moduly.
- Formulár musí fungovať aj bez JavaScriptu; `ponuka.js` pridáva len pohodlie (Esc, zrušenie, náhľad, stav ukladá sa/uložené).

## Dizajn a ovládanie (záväzné, Martin 24. 12. 2026)
- Všetky jeho pripomienky sú v `HRAME_STOLOVE_HRY_dizajn_a_ovladanie.md`; pred úpravou stránky sa čítajú a nové sa tam dopisujú.

## Kódovanie súborov (24. 12.)
- Skript PowerShell s diakritikou musí byť uložený s BOM; SQL, PHP a MD sú UTF-8 bez BOM. Správnosť stráži test_015.