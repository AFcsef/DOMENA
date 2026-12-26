<!-- Aktualizované: 24. 12. 2026, 11:35 · PC: AFCSEF-PC -->
# HRAME_STOLOVE_HRY – dizajn a ovládanie (záväzné pravidlá od Martina)

Platia pre všetky terajšie aj budúce stránky a moduly. Pred návrhom alebo úpravou stránky sa tento súbor prečíta; nová pripomienka sa sem hneď dopíše (s dátumom).

## 1. Postup pri zmene vzhľadu
- Keď ide o nový vzhľad alebo ovládací prvok, najprv návrh (pri viacerých možnostiach varianty s obrázkom), Martin vyberie, potom sa zapracuje.
- Po zmene vždy vizuálna kontrola na PC aj telefóne: žiadne orezania, presahy mimo bloku ani vodorovné posúvanie.
- Keď Martin ručne testuje, nespúšťajú sa skúšky, ktoré menia spoločný vzhľad alebo viditeľné údaje.
- Čo sa schváli pre jedno miesto, použije sa všade rovnako (heslá, úpravy v riadku, zvýraznenie, zaoblenie).

## 2. Celkový vzhľad
- Predvolene svetlý (biely). Obsah je v blokoch s oddeleným pozadím, jemne zaoblených, s o niečo väčšími medzerami.
- Bloky sa delia podľa súvislostí, nie každý riadok zvlášť.
- Jemne zaoblené sú aj samotné polia a položky.
- Šetriť miestom: nič veľké ani zbytočne roztiahnuté; dlhé veci sa dajú rozbaliť.
- Hlavná stránka je čistá; hore lišta, vpravo Prihlásiť, po prihlásení meno, ktoré otvorí menu.
- Vzhľad musí fungovať aj na mobilných zariadeniach.

## 3. Navigácia
- Ľavá lišta je jedna spoločná (Môj profil a Správa), nie dve; drží sa na mieste pri posúvaní.
- V úzkom okne sa ľavá lišta zúži na pásik s tlačidlom ☰ a dá sa rozvinúť.
- Stránky profilu majú nadpis (napr. „Môj profil“) a ľavú lištu.
- Po akcii sa stránka nesmie správať nečakane (napr. odskočiť na koniec).

## 4. Úprava údajov
- Upravuje sa priamo v riadku, bez novej stránky či karty: tlačidlo upraviť (ceruzka) → po otvorení zelená ✓ uložiť a ✕ zrušiť.
- Bez práva je tlačidlo sivé a neaktívne.
- Zapnuté / vypnuté sa ukazuje prepínačom (zelený = zapnuté, sivý = vypnuté), nie zaškrtávacou fajkou.

## 5. Zvýraznenie, odkazy, bubliny
- Prvky pri nabehnutí myšou moderne zvýraznené; farby sa dajú upraviť v nastavení vzhľadu.
- Klikateľný je celý riadok, nie len meno; na konci je šípka, aby bolo vidieť, že vedie ďalej.
- Odkaz sa nesmie zalomiť tak, aby vyzeral ako dva odkazy.
- Ikonky majú po chvíli bublinu s popisom; čas oneskorenia sa nastavuje v správe (predvolene 0,7 s).
- Externé odkazy: používateľ si vyberie nová karta (predvolene) alebo táto karta.

## 6. Polia a formuláre
- Heslo: tlačidlo zobraziť priamo v poli a ikonka generátora hesiel; pod heslom podmienky, ktoré sa pri písaní odfajkávajú. Odporúčania nie sú povinné, ale sú v kontrole. Platí pre všetky polia hesla vrátane registrácie.
- Pod poľom nového hesla je rada nepoužívať heslo z iného účtu; kontrola hesla voči iným účtom sa nerobí.
- Textové polia ukazujú počet napísaných a najviac dovolených znakov.
- Viacriadkové pole sa prispôsobí textu a dá sa zväčšiť ťahaním nadol.
- Pridanie dvojfaktorového overenia má sprievodcu krok za krokom (aj s návodom na stiahnutie aplikácie).
- Po odoslaní overenia alebo žiadosti stránka povie, čo sa stalo (odoslané, čaká na potvrdenie).

## 7. Zoznamy a oprávnenia
- Stránkovanie s voliteľným počtom záznamov (najviac 200), pamätá sa používateľovi.
- Správa modulov: malé karty, ktoré sa rozbaľujú, aby stránka nebola pri ďalších moduloch dlhá.
- Oprávnenia sú rozdelené po komponentoch (moduloch); v prehľadoch sa ukazujú len povolené. Komponent sa ukáže, ak v ňom má človek aspoň jedno právo.
- Matica oprávnení roly (variant C): rozbaľovacie moduly, popis vždy vedľa prepínača (na telefóne sa zalamuje vedľa), „Vyžaduje overovací kód“ ako malý štítok, v hlavičke počet zapnutých, tlačidlo Rozbaliť / Zbaliť všetko; moduly sa otvárajú nezávisle.
- Detail používateľa aj stránka roly ukazujú zoznam oprávnení po moduloch.
- Simulácia roly: spúšťa sa pri rolách; v hlavnej lište je len informácia vedľa účtu s názvom roly, kliknutím sa ukončí.

## 8. Texty
- Žiadny text v kóde, všetko v tabuľke textov; rovnaký účel = jeden text.
- Pojmy sa používajú všade rovnako; správna slovenčina.
- Hlášky musia byť zrozumiteľné; nejasný text sa prepíše.
- V prehľade textov je uvedený aj názov modulu.

## 9. Vzhľad webu a osobné nastavenia
- Správca (s povolením) mení predvolený vzhľad: farby, písmo, názov, logo, režim.
- Každý používateľ si nastaví osobný vzhľad (predvolene „podľa webu“).

## 10. Komunikácia s Martinom
- Stručne, po slovensky; pri voľbe ponúknuť varianty a odporúčanie.

- Rozpísaná práca sa nesmie stratiť: rozpracovaný záznam sa ukladá priebežne a pri odchode s neuloženými zmenami web upozorní.
- Editor má náhľad presne ako na stránke (počítač aj telefón).

## Tlačidlo Späť (Martin 24. 12.)
- Šípka s textom, ktorý hovorí kam: „Späť na zoznam hier“, „Späť na zoznam rolí“ a podobne. Rovnaké na všetkých stránkach (`Sablona::spat`).
- Po nabehnutí myšou (na telefóne po podržaní) bublina povie, kam sa vraciame. Texty aj bubliny sú v tabuľke textov.

## Výber z veľa možností vo filtri (24. 12.)
- Rozbaľovací výber s hľadaním a prepínačmi; v lište najviac dve vybrané hodnoty a „+N“. Na telefóne sa rozbalí pod poľom, na PC prekryje obsah.

## Filtre a editor (Martin 24. 12.)
- Filter musí byť kombinovateľný a jednoznačne pomenovaný; počet hráčov ako minimum a maximum (hra zvládne celý rozsah).
- Hodnota „do“ nesmie byť menšia ako „od“.
- Vo formulári je pri Uložiť aj „Vrátiť zmeny“ a Späť je po ruke aj dole.
- Ponuky hodnôt sa menia v nastaveniach modulu (osobitné právo), nie v kóde.
- Zmazať a poradie sú okrúhle ikonky v rovnakom štýle ako ceruzka.
- Stránka hry (24. 12.): obrázky cez celú šírku, pod nimi obsah a vpravo stĺpec rozšírení ako v starej verzii (obálky s číslom, názvom a rokom, aktuálne zvýraznené); na rozšírení odkaz späť na základnú hru. Na úzkej obrazovke pod obsahom.
- Hlavná stránka (zoznam hier) sa otvára klikom na názov webu, v bočnom menu sa neopakuje.
- Prihlásenie (24. 12.): prepínač Zostať prihlásený (bez odhlásenia pre nečinnosť, doby v nastaveniach hlavného modulu); po prihlásení blok Ste prihlásený aj inde s tlačidlami Ponechať a Odhlásiť ostatné; zoznam zariadení v Moje heslo a overenie. Voľby áno/nie sú prepínače (trieda prepinac), nie fajky.
- Hlavná stránka (25. 12.): neprihlásený vidí schválené a zverejnené hry a rozšírenia bez filtra vlastníkov a osobných volieb. V hlavičke je počet hier a rozšírení, pri filtrovaní aj počet nájdených.
- Filter typov hier (25. 12.): vždy stačí jeden zo zvolených typov, prepínač na to vo filtri nie je.
- Popis hry (25. 12.): položky sekcií sa zobrazujú ako v pôvodnom webe (obrázok vedľa textu, voliteľne dva stĺpce). Rozloženie sa volí v editore pri sekcii.
- Filter „Čo zobraziť“ (25. 12.): len základné hry, alebo hry aj rozšírenia; vtedy má každá hra so svojimi rozšíreniami samostatný blok. Voľba „len rozšírenia“ nie je.
- Ikonky druhu (25. 12., variant 6): základná hra je krabica, rozšírenie a doplnok krabica s odznakom puzzle; sú v rohu obrázka v zozname aj pri rozšíreniach (sablony/stolove_hry_znacka.php).
- Filter hier (25. 12.): hľadanie a tlačidlo Filter s počtom; panel je zbalený, na telefóne sa vysúva zospodu. Použité filtre sú štítky s krížikom. Filter sa použije tlačidlom Zobraziť, nie hneď po zmene voľby.
- Ikonky filtra podľa návrhu dizajnu; ikonka Vek bez výberu je dospelý s dieťaťom, po výbere krúžok so zvoleným vekom.
- Druh hry vo filtri (25. 12.): pole s ikonkou, po rozbalení mriežka tlačidiel, dá sa vybrať viac (stačí jeden). Názov poľa je „Druh hry“.
- Ikonky nesmú zakrývať obrázky (25. 12.): obálky rozšírení sú bez ikonky, namiesto nadpisu „Rozšírenia“ je jedna ikonka rozšírenia a počet.
- Každá ikonka má bublinu s popisom z tabuľky textov, aj každá budúca (atribút title; na telefóne podržaním prsta).
- Karty hier a rozšírení pri nabehnutí myšou vystúpia do popredia (zdvihnutie a tieň), bez podčiarknutia a podfarbenia.
- Ikonky sú jednofarebné čiarové (farba zvýraznenia), žiadne farebné emoji; platí aj pre nové.
- Náhľady obrázkov majú priehľadné pozadie: pri pridaní sa automaticky odstráni biele pozadie spojené s okrajom; originály sa nemenia.

## Karty hier (2026-12-25)
- Pozadie za obálkou sa riadi témou (tmavé v tmavom, jemné neutrálne vo svetlom), bez farebných prechodov.
- Údaje pod obálkou (rok, hráči, dĺžka, vek, číslo rozšírenia) sú jednofarebné ikonka + hodnota s bublinou; názov ostáva textom.
- Názov hry má v karte miesto na dva riadky, aby údaje boli v kartách v jednej výške.
- Náhoda (1 až 5) sa vyberá a zobrazuje hracími kockami.

## Karty hier, veľkosť a zoradenie (25. 12., schválené)
- Karta: veľký obrázok, pod ním názov (najviac 2 riadky; základná hra bez ikonky, rozšírenie s ikonkou), typ a ďalšie údaje na celú šírku pod názvom (nie v úzkom stĺpci); dole 6 údajov s ikonkami v jednom rade (rok, hráči, dĺžka, vek, náhoda ako kocka, počet rozšírení: neprihlásený „na webe“, prihlásený „moje“ = z jeho zbierky). Nič neprekrýva obrázok.
- Veľkosť náhľadov: PC malé / stredné (predvolené) / veľké, telefón 1 alebo 2 stĺpce; pamätá sa, predvolenú mení správa.
- Zoradenie: výber s ikonkami a šípka smeru, na telefóne panel zospodu; hry bez údaja na konci.
- Hry bez rozšírení sa radia vedľa seba zľava doprava a potom po riadkoch.
- Náhľady (obrázky) majú jemne zaoblené rohy ako polia, bez orezania.
- Zoznamy odkazov, videí, súborov a záznamov nemajú holé odrážky: každá položka je riadok s jemným podkladom; odkaz je klikateľný celý riadok so šípkou.
- Prológ (odsek celý v úvodzovkách „...“) sa zobrazuje kurzívou.
- Ľavá lišta (25. 12. 2026): ikonka + text; zbalená len ikonky s bublinou, skupiny oddelí čiara; tlačidlo Zbaliť/Rozbaliť dole; aktívna položka jemný podklad vo farbe zvýraznenia. Na úzkom okne je zbalená a rozbalí sa cez obsah; voľba na širokom sa pamätá (cookie `lista`). Ikonky: `sablony/ikona_lista.php`.
- Nový odoberateľný modul: vlastné právo `<kod>.aktivovat` a karta v Správe modulov; ikonka jeho nastavení v `menu.php`.
- Jednotné ikonky (25. 12. 2026): jedna sada `src/jadro/Ikona.php` (mriežka 24, obrys 2, farba textu), jeden význam = jedna ikonka. Ikonka patrí k položke ponuky, tlačidlu s textom, štítku, nadpisu poľa a karte modulu. Tlačidlá „Späť“, parametre hry a okrúhle gombíky v Rolách ostávajú. Žiadne farebné emoji.
- Zbalenie a rozbalenie lišty: okrúhle tlačidlo len s ikonkou (bublina) v strede výšky na hrane lišty, nie dole s textom.
- Nastavenia modulu sú priamo v jeho karte v Správe modulov (rovnaká tabuľka ako pri hlavnom module).
- Nastavenia modulu nemajú vlastnú položku v lište, sú len v karte modulu. Kartam sa nepridava stitok o nastaveniach (zruseny 25. 12. 2026).
- Tabuľky nastavení v Správe modulov majú jemný zvislý oddeľovač stĺpcov; na telefóne nie.
- Stránka sa volá „Správa modulov s nastaveniami“. Zapnutie modulu je prepínač v hlavičke jeho karty vpravo, klik hneď uloží (bez rozbaľovania a bez tlačidla Uložiť). Hlavný modul prepínač nemá.
- Doplnky (žetóny, figúrky, sady) nie sú rozšírenia: na stránke hry majú vlastný blok „Doplnky“ (ako na pôvodnom webe) a nerátajú sa do počtu rozšírení. Na hlavnej stránke v blokoch hier sa neukazujú. Názvy sa nelámu uprostred slova.
- Zobrazenie modulov sa nastavuje presúvaním (myš aj prst, za bodky) na samostatnej stránke „Rozloženie hlavnej stránky“ (podpoložka pod Správou modulov); bez ťahania slúžia šípky. Úprava zobrazenia ceruzkou v karte modulu je zrušená. Záložky na webe sa ukážu až od dvoch.
- Vypnutý modul je v správe zošednutý a má štítok „vypnutý“; prepínač v hlavičke karty ostáva.
- Rozloženie hlavnej stránky je jedno pre celý web a mení ho len ten, kto má oprávnenie „Meniť rozloženie hlavnej stránky“ (predvolene správca).
- Obrázky hry sú galéria: tri bloky naraz (na telefóne necelé dva), nekonečné točenie (ťahanie myšou aj prstom, šípky, koliesko), klik otvorí celú obrazovku. Správa obrázkov v editore: poradie ťahaním, prvý je titulný, pridanie viacerých naraz, zmazanie.
- Z volieb „Mám“ a „Chcem“ môže byť zapnutá najviac jedna.
- Zbierka u ostatných: na stránke hry blok „Majú / Chcú“, v profile „Moju zbierku vidia ostatní“ (predvolene zapnuté), neprihlásený nič z toho nevidí.
- Výber ľudí vo filtri: skupiny a „Obľúbení“ ako štítky nad poľom, vybraní ako štítky s krížikom, hviezdička pri mene, režim „majú všetci / má aspoň jeden“. Skupiny vidí len ich vlastník.
- Sekcie na stránke hry majú vždy viditeľný nadpis (nielen ikonku).

- Detail hry nemá nad obrázkami nadpis ani ceruzku; správa obrázkov patrí do editácie.
- Mazanie hier, rozšírení a komponentov je len príznak: položka ide do Zmazaných, odtiaľ sa obnoví alebo s kódom 2FA zmaže natrvalo.
- Pred zmazaním sa web spýta „naozaj?“.

- Editačné položky modulu (pridať, na schválenie, rozpracované, zmazané) nepatria na hlavnú stránku modulu: sú v ľavej lište a v ponuke pod menom v jemne oddelenom bloku „Modul …“, len podľa oprávnení (kľúč „blok“ v menu.php).
- Čakajúce veci: červený počet pri mene a v ponuke zoznam „Na schválenie“ a „Vrátené na dopracovanie“ (kľúč „upozornenia“ v menu.php).

## Editácia a schvaľovanie (25. 12.)

- Zverejnenú hru bežný prispievateľ mení v pracovnej kópii; hra sa zmení až schválením.
- Editor: hore pás „Režim úprav“ so stavom, zmenený blok má zelenú značku, dole prilepená lišta (Náhľad, Zrušiť moje zmeny, Poslať na schválenie); na telefóne sú prvé dve len ikony.
- Žiadosti: vľavo zoznam, vpravo Pôvodne/Navrhované po blokoch, história žiadosti, dôvod pri vrátení je povinný, prepínač e-mailu autorovi.
- Každý blok editora ukazuje obsah a ceruzku vpravo hore; po otvorení je krížik (zahodí neuložené zmeny) a tlačidlo Uložiť. Zmenený blok má štítok „Upravené“ a zelený pruh.

## Ľavá lišta (26. 12.)
- Lišta si pamätá polohu posunu medzi stránkami; aktuálna položka ostáva viditeľná.
- Každá skupina správy a modulu je v rovnakom bloku s nadpisom; položky sa neodsadzujú.
- Platí aj pre „Môj profil“ a každú ďalšiu skupinu v lište aj v hornom menu.
- Bloky a nadpisy skupín sú neutrálne; farbou sa zvýrazňuje len aktívna položka.
- Zvýraznenie (variant A): aktívna položka je vyplnená farbou témy s bielym písmom a tieňom, blok s ňou má farebný rám, nadpisy sú neutrálne. Nábeh myšou ostáva: svetlé pozadie a farebný pásik.

## Rozloženie hlavnej stránky (26. 12.)
- Bez šípok; presúva sa ťahaním, na mieste vloženia sa vopred uvoľní medzera veľká ako ťahaný modul.
- „Pridať modul“ presunie modul bez ťahania; názov záložky sa mení okrúhlou ceruzkou.
- Záložky sú v jednom rade s vodorovným posúvaním.
- Celá záložka sa presúva ťahaním za nadpis (na telefóne za bodky) doľava a doprava; poradie platí aj na hlavnej stránke.
- Presuny sa robia hneď na obrazovke bez obnovenia; uložia sa naraz tlačidlom Uložiť a pri odchode s neuloženými zmenami web upozorní.
- Záložky môžu byť prázdne (návštevníci ich nevidia), každá sa dá odobrať; ak obsahuje moduly, web sa najprv opýta na potvrdenie a moduly presunie do susednej.
- Pri ťahaní záložky ide pod kurzorom celá záložka aj s obsahom.
