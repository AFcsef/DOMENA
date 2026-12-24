# HRAME_STOLOVE_HRY – ručné skúšky (kontrolný zoznam pre Martina)
Aktualizované: 22. 12. 2026 (AFCSEF-PC)

Web spustíš súborom `spusti_lokalny_web.cmd`. E-maily sa neodosielajú, odkazy z nich sú na konci súboru
`PHP\data\HRAME_STOLOVE_HRY\logy\posta_lokalna.log`. Na druhý účet použi anonymné okno prehliadača.
Správcovské kroky rob svojím účtom, ostatné skúšobným účtom. Ku každej chybe napíš číslo bodu a čo si videl.

## 1. Pozvánka a registrácia
- [ ] 1.1 Pozvánky → nová pozvánka na vymyslenú adresu, odkaz z logu sa otvorí.
- [ ] 1.2 Registrácia: meno, heslo (skús „Vygenerovať“), potvrdenie e-mailu odkazom z logu, prihlásenie.
- [ ] 1.3 Ten istý odkaz z pozvánky druhý raz: odmietnutý.
- [ ] 1.4 Zrušená pozvánka: odkaz neplatí.

## 2. Heslá
- [ ] 2.1 Kratšie ako 15 znakov: odmietnuté.
- [ ] 2.2 Známe uniknuté heslo (dlhá známa fráza): odmietnuté.
- [ ] 2.3 Dve rôzne heslá pri opakovaní: odmietnuté.
- [ ] 2.4 Obsadené prihlasovacie meno pri registrácii: zrozumiteľná hláška.

## 3. Druhé overenie (skúšobný účet)
- [ ] 3.1 Zapnutie v sprievodcovi, QR kód sa naskenuje.
- [ ] 3.2 Zlý kód: odmietnutý. Ten istý kód druhý raz: odmietnutý.
- [ ] 3.3 Prihlásenie záložným kódom; ten istý kód druhý raz neprejde.
- [ ] 3.4 „Zapamätať zariadenie“: ďalšie prihlásenie kód nepýta.
- [ ] 3.5 Vypnutie v Môj profil (heslo + kód).

## 4. Zabudnuté heslo a profil
- [ ] 4.1 Zabudnuté heslo: odkaz z logu, nové heslo, odkaz druhý raz neplatí.
- [ ] 4.2 Neexistujúci e-mail: rovnaká odpoveď ako pri existujúcom.
- [ ] 4.3 Zmena hesla: druhé prihlásené okno sa odhlási.
- [ ] 4.4 Zmena zobrazeného mena a e-mailu (potvrdenie odkazom z logu).

## 5. Roly
- [ ] 5.1 Pridať rolu, nastaviť jej práva (kód z aplikácie).
- [ ] 5.2 Priradiť ju skúšobnému účtu; v menu vidí len to, na čo má právo.
- [ ] 5.3 Roli nastaviť „Kód z overovacej aplikácie“: účet bez 2FA ju vidí ako čakajúcu, po zapnutí 2FA začne platiť.
- [ ] 5.4 Čakajúcu zmenu roly zrušiť.
- [ ] 5.5 Deaktivovať rolu: jej práva prestanú platiť.

## 6. Prístup bez práv
- [ ] 6.1 Skúšobný účet bez práv otvorí adresu `.../pouzivatelia/zoznam.php`: odmietnutý.
- [ ] 6.2 Po odhlásení tlačidlo „Späť“ neukáže chránené údaje po obnovení stránky.

## 7. Vzhľad a texty
- [ ] 7.1 PC: úzke aj široké okno, nič sa neposúva do strany.
- [ ] 7.2 Telefón: dá sa až po nahratí na hosting (lokálny web beží len na tomto PC).
- [ ] 7.3 Pravopis a zrozumiteľnosť textov, svetlý aj tmavý režim.

## 8. Správa modulov
- [ ] 8.1 Ponuka „Správa modulov“: vidno 13 nastavení hlavného modulu.
- [ ] 8.2 Uprav „Najviac pozvánok za 24 hodín“ (s kódom z aplikácie), skontroluj hlášku a vráť pôvodnú hodnotu 20.
- [ ] 8.3 Hodnota mimo rozsahu alebo zlý kód: zmena sa neuloží a je zrozumiteľná hláška.
- [ ] 8.4 Účet bez práva „Zobraziť nastavenia“ položku v ponuke nevidí.

## 9. Nový dizajn
- [ ] 9.1 Neprihlásený: čistá hlavná stránka, vpravo hore „Prihlásiť“.
- [ ] 9.2 Po prihlásení: vpravo hore meno; klik otvorí menu, klik mimo ho zatvorí.
- [ ] 9.3 Položky menu vedú na správne stránky; v správe je na PC bočný panel.
- [ ] 9.4 Práva roly: zelený prepínač = zapnuté, sivý = vypnuté; uloženie funguje.
- [ ] 9.5 To isté na telefóne alebo v úzkom okne.

## 10. Vzhľad a zvýraznenie
1. Nabehnite myšou na tlačidlo, odkaz, položku menu, riadok zoznamu, blok, pole a prepínač: má sa jemne zvýrazniť.
2. Na telefóne pri ťuknutí sa tlačidlo a riadok na chvíľu zafarbia.
3. Správa → Vzhľad: vyberte farbu a Uložiť; zmení sa celý web, aj prihlásenie.
4. Vyberte veľmi svetlú (žltú): má sa odmietnuť. Potom „Vrátiť pôvodnú farbu“.

## 11. Nastavenia vzhľadu
1. Správa → Vzhľad → Upraviť: menite voľby, náhľad sa mení hneď; Zrušiť nič neuloží.
2. Uložte tmavý režim, iné písmo, názov a logo (PNG); skontrolujte aj prihlasovaciu stránku.
3. „Obnoviť predvolené“ vráti farby, písmo a tvary (názov a logo ostanú).
4. Môj profil → Vzhľad: svoje voľby platia len pre váš účet.

## 12. E-mail a moduly
1. Používatelia → detail iného účtu → Zmeniť e-mail (kód z aplikácie); odkaz je v miestnom logu pošty; adresa sa zmení až po potvrdení.
2. Môj profil → Záložný e-mail: pridať, potvrdiť, potom „Zabudnuté heslo“ na záložnú adresu; odstrániť.
3. Správa modulov: kliknutím sa karta modulu rozbalí.

## 13. Úprava v riadku
1. Vzhľad: ceruzka pri farbe, zmeňte farbu, ✕ vráti pôvodnú; zelená ✓ uloží a krátko sa ukáže potvrdenie.
2. Profil a Správa modulov: to isté, na PC aj telefóne.
3. Profil: ceruzka pri 2FA je pri povinnom overení sivá.

## 14. Heslá, bubliny, texty (23. 12.)
- [ ] Registrácia: oko ukáže heslo, kocka ho vygeneruje, body sa fajkajú pri písaní.
- [ ] Podržte myš na ceruzke: po 0,7 s sa ukáže bublina; na telefóne podržte prst.
- [ ] Správa modulov: zmeňte čas bubliny.
- [ ] Texty a bubliny: nájdite text, upravte ho, vráťte pôvodný.
- [ ] E-mailový text sa bez kódu 2FA neuloží.
- [ ] Môj profil: oprávnenia rozdelené po komponentoch.

## 15. Simulácia roly
- V Rolách kliknite na masku pri roli: v lište sa objaví štítok a menu zodpovedá roli.
- Skúste otvoriť stránku, na ktorú rola nemá právo: má byť zamietnutá.
- Kliknite na štítok: vrátia sa plné práva.
- Na telefóne je štítok len ikonka masky s krížikom.

## Pozvánka, roly, stránkovanie (24. 12.)
1. Pozvánky: uprav text, odošli pozvánku sebe; v e-maile je tvoj text a odkaz; po odoslaní je v poli znova pôvodný.
2. Roly: skontroluj ikonky (ceruzka, štít, maska) a bubliny na PC aj telefóne.
3. Texty a bubliny: stránkovanie, „Na stranu“, vlastný počet (skús aj 350), ťahanie textového poľa.

## Pozvánka bez odkazov (24. 12.)
1. Pozvánky: do textu napíš www.priklad.sk a odošli: má sa ukázať hláška a nič sa neodošle.
