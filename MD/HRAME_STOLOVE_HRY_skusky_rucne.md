# HRAME_STOLOVE_HRY – ručné skúšky
Aktualizované: 24. 12. 2026

## Ako spustiť
- Dvakrát klikni na `D:\CLAUDE\DOMENA\HRAME_STOLOVE_HRY\spusti_lokalny_web.cmd`. Okno nechaj otvorené (zatvorením sa web vypne).
- Adresa: http://127.0.0.1:8081/HRAME_STOLOVE_HRY/prihlasenie.php
- E-maily sa neposielajú. Správy s odkazmi sú na konci súboru `PHP\data\HRAME_STOLOVE_HRY\logy\posta_lokalna.log`.
- Správcovské kroky rob svojím účtom, ostatné skúšobným účtom v anonymnom okne.
- Pri chybe napíš číslo bodu a čo sa stalo.

## A. Pozvánka a registrácia
1. Správa → Pozvánky: do E-mail napíš vymyslenú adresu, Odoslať pozvánku. **Výsledok:** pozvánka je v zozname, v logu je správa s odkazom.
2. Tamže prepíš Text pozvánky (bežný text) a odošli na inú vymyslenú adresu. **Výsledok:** v logu je za „[vlastny uvod pozvanky sa nezapisuje]“ pevná časť s odkazom (tvoj text sa zámerne nezapisuje), v poli je znova pôvodný text.
3. Do textu napíš www.priklad.sk (skús aj adresu a@priklad.sk). **Výsledok:** hláška o zákaze odkazov, nič sa neodošle.
4. Odkaz z logu otvor v anonymnom okne a zaregistruj sa; pri hesle skús kocku (generátor) a oko. **Výsledok:** pravidlá sa fajkajú pri písaní, potom potvrdíš e-mail odkazom z logu a prihlásiš sa.
5. Otvor ten istý odkaz z pozvánky znova. **Výsledok:** odmietnutý.
6. Pošli ďalšiu pozvánku a daj Zrušiť pozvánku. **Výsledok:** jej odkaz neplatí.

## B. Heslá a prihlásenie
7. Pri registrácii alebo zmene hesla skús heslo kratšie ako 15 znakov, známe uniknuté heslo a dve rôzne heslá. **Výsledok:** každé odmietnuté so zrozumiteľnou hláškou.
8. Pri registrácii zadaj už obsadené prihlasovacie meno. **Výsledok:** zrozumiteľná hláška.
9. Skúšobným účtom zadaj 5× zlé heslo. **Výsledok:** účet sa na 15 minút zamkne (rob až po bodoch B a C, alebo počkaj).
10. Na prihlásení zvoľ zabudnuté heslo, použi odkaz z logu a nastav nové. **Výsledok:** nové heslo funguje, odkaz druhý raz neplatí.
11. Zabudnuté heslo s neexistujúcim e-mailom. **Výsledok:** rovnaká odpoveď ako pri existujúcom.

## C. Dvojfaktorové overenie (skúšobný účet)
12. Môj profil → Moje heslo a overenie: zapni overenie, naskenuj QR kód. **Výsledok:** sprievodca skončí a dostaneš záložné kódy.
13. Pri prihlásení zadaj zlý kód, potom ten istý správny kód dvakrát. **Výsledok:** zlý aj opakovaný kód odmietnutý.
14. Prihlás sa záložným kódom, potom skús ten istý znova. **Výsledok:** prvý raz prejde, druhý nie.
15. Zaškrtni „Zapamätať toto zariadenie“, odhlás sa a prihlás. **Výsledok:** kód sa nepýta.
16. Vypni overenie (heslo a kód). **Výsledok:** prihlásenie už kód nepýta.

## C2. Strata telefónu
16a. Pri zadávaní kódu pri prihlásení: **Výsledok:** je tam rada, že pri strate telefónu treba záložný kód.
16b. Môj profil → Moje heslo a overenie → Zmeniť telefón: heslo a kód (môže byť záložný). **Výsledok:** nové QR a nové záložné kódy, starý telefón a staré kódy neplatia.
16c. Správca: detail iného účtu → ceruzka pri 2FA → Zrušiť dvojfaktorové overenie (s kódom). **Výsledok:** účet sa prihlási len heslom a dostane e-mail v logu.
16d. Núdzovo (jediný správca bez telefónu aj kódov): spusti `nudzove\zrus_2fa.cmd` a dvakrát napíš prihlasovacie meno. **Výsledok:** overenie je zrušené. Skúšaj len na skúšobnom účte.
16e. Detail používateľa a stránka roly: **Výsledok:** dole je zoznam oprávnení po moduloch.
16f. Zúž okno: **Výsledok:** z ľavej lišty ostane pásik s tlačidlom ☰, ktoré ju rozvinie.

## D. Profil17. Môj profil → Moje údaje: ceruzkou zmeň zobrazené meno; skús ✕ aj zelenú ✓. **Výsledok:** ✕ nič nezmení, ✓ uloží.
18. Tamže zmeň e-mail. **Výsledok:** platí až po potvrdení odkazom z logu.
19. Záložný e-mail pridaj a potvrď, potom Zabudnuté heslo na záložnú adresu; nakoniec ho odstráň. (Potrebuje oprávnenie na záložný e-mail.)
20. Prihlás skúšobný účet v dvoch oknách a v jednom zmeň heslo. **Výsledok:** druhé okno sa odhlási.
21. Môj profil → Môj vzhľad: zmeň voľbu. **Výsledok:** platí len pre tento účet. Moje oprávnenia sú rozdelené po moduloch.

## E. Roly a používatelia (správca)
22. Správa → Roly → Pridať rolu, štítom nastav Oprávnenia roly. **Výsledok:** rola je v zozname, ikonky (ceruzka, štít, maska) majú po nabehnutí myšou bublinu.
23. Správa → Používatelia → klik na riadok skúšobného účtu → Zmeniť rolu na novú. **Výsledok:** v menu skúšobného účtu je len to, na čo má oprávnenie.
24. V detaile roly daj Povinné overenie „Kód z overovacej aplikácie“ a priraď ju účtu bez overenia. **Výsledok:** rola čaká, po zapnutí overenia začne platiť. Čakajúcu zmenu vieš aj zrušiť.
25. Deaktivuj skúšobnú rolu. **Výsledok:** jej oprávnenia prestanú platiť.
26. Klikni na masku pri roli. **Výsledok:** hore je štítok „Simulácia“, menu zodpovedá roli, cudzia stránka je zamietnutá; klik na štítok vráti plné práva.
27. Detail iného účtu → zmena e-mailu (kód z aplikácie). **Výsledok:** nová adresa platí až po potvrdení odkazom z logu.
28. Skúšobným účtom bez oprávnení otvor http://127.0.0.1:8081/HRAME_STOLOVE_HRY/pouzivatelia/zoznam.php. **Výsledok:** odmietnutý.
29. Odhlás sa, stlač v prehliadači Späť a obnov stránku. **Výsledok:** chránené údaje sa neukážu.

## F. Texty, nastavenia, vzhľad
30. Správa → Texty a bubliny: nájdi text, uprav ho a potom vráť pôvodný. Pole potiahni za roh nadol. **Výsledok:** pole sa zväčší, text sa uloží aj vráti.
31. E-mailový text ulož bez kódu z aplikácie. **Výsledok:** neuloží sa.
32. Dole v zozname textov prepni strany a „Na stranu“; vlastný počet 75 a potom 350. **Výsledok:** 75 sa použije aj po návrate na stránku, 350 sa odmietne.
33. Správa → Správa modulov: rozbaľ kartu, „Najviac pozvánok za 24 hodín“ zmeň (s kódom) a vráť na 20; skús hodnotu mimo rozsahu. **Výsledok:** správna sa uloží, nesprávna nie.
34. Tamže zmeň čas bubliny a nabehni myšou na ceruzku. **Výsledok:** bubliny sa ukazujú po novom čase (predtým 0,7 s).
35. Správa → Vzhľad webu: ceruzkou zmeň farbu, potom veľmi svetlú žltú. **Výsledok:** bežná farba zmení celý web, svetlá sa odmietne. „Obnoviť predvolené“ vráti pôvodný vzhľad.
36. Tamže skús tmavý režim, písmo, názov a logo (PNG). **Výsledok:** prejaví sa aj na prihlasovacej stránke.

## G. Celkový dojem
37. Neprihlásený na hlavnej stránke: čistá stránka, vpravo hore Prihlásiť. Po prihlásení klik na meno otvorí menu, klik mimo zatvorí.
38. Zúž okno prehliadača na šírku telefónu a prejdi stránky. **Výsledok:** nič sa neposúva do strany, stránkovanie má Predošlá / Ďalšia.
39. Skontroluj pravopis a zrozumiteľnosť textov.

40. Môj profil → Môj vzhľad → Externé odkazy otvárať: v sprievodcovi overenia klikni na odkaz do obchodu s aplikáciami. **Výsledok:** predvolene sa otvorí nová karta, po zmene tá istá.

Skutočný telefón sa dá skúsiť až po nahratí na hosting (lokálny web beží len na tomto PC).
