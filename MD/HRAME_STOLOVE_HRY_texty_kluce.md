<!-- Aktualizované: 22. 12. 2026 · PC: AFCSEF-PC -->
# Texty webu – návrh kľúčov pre SQL 015 (96 textov)

Stav: NÁVRH, nič nespustené. Stĺpce: kľúč · typ · text (predvolená hodnota) · zástupné symboly. Povinné symboly (e-maily: {odkaz}, {cas}, {pocet}, {strana}, {spolu}, {min}) správca nemôže odstrániť.

| kľúč | typ | text | symboly |
|---|---|---|---|
| `jadro.web.nazov` | text | Hráme stolové hry |  |
| `jadro.zaklad.preskocit` | text | Preskočiť na obsah |  |
| `jadro.zaklad.menu_popis` | text | Hlavná ponuka |  |
| `jadro.menu.uvod` | text | Úvod |  |
| `jadro.menu.pouzivatelia` | text | Používatelia |  |
| `jadro.menu.odhlasit` | text | Odhlásiť |  |
| `jadro.zaklad.pata` | text | Interná vývojová verzia. |  |
| `jadro.chyba.server_nadpis` | chyba | Nastala chyba |  |
| `jadro.chyba.server_sprava` | chyba | Požiadavku sa nepodarilo spracovať. Skúste to neskôr. |  |
| `jadro.chyba.csrf` | chyba | Požiadavku sa nepodarilo overiť. Skúste to znova. |  |
| `jadro.chyba.prilis_pokusov` | chyba | Príliš veľa pokusov. Skúste to neskôr. |  |
| `jadro.chyba.bez_opravnenia_nadpis` | chyba | Nemáte oprávnenie |  |
| `jadro.chyba.bez_opravnenia_sprava` | chyba | K tejto stránke nemáte prístup. |  |
| `jadro.hodnota.ano` | text | áno |  |
| `jadro.hodnota.nie` | text | nie |  |
| `prihlasenie.nadpis` | text | Prihlásenie |  |
| `prihlasenie.pole_meno` | text | Prihlasovacie meno alebo email |  |
| `prihlasenie.pole_heslo` | text | Heslo |  |
| `prihlasenie.tlacidlo` | text | Prihlásiť |  |
| `prihlasenie.chyba_vseobecna` | chyba | Prihlásenie sa nepodarilo. Skontrolujte údaje a skúste to znova. |  |
| `dvojfaktor.nadpis` | text | Overenie kódom |  |
| `dvojfaktor.popis` | text | Zadajte šesťmiestny kód z overovacej aplikácie alebo jeden zo záložných kódov. |  |
| `dvojfaktor.pole_kod` | text | Kód z aplikácie alebo záložný kód |  |
| `dvojfaktor.zapamataj` | text | Zapamätať toto zariadenie (kód sa na ňom nebude pýtať niekoľko dní) |  |
| `dvojfaktor.tlacidlo` | text | Overiť |  |
| `dvojfaktor.chyba_kod` | chyba | Kód nie je správny. |  |
| `nastavenie_2fa.nadpis` | text | Zapnutie dvojfaktorového overenia |  |
| `nastavenie_2fa.uvod` | text | Dvojfaktorové overenie chráni účet aj vtedy, keď niekto zistí vaše heslo. Potrebujete overovaciu aplikáciu v telefóne (napríklad Google Authenticator, Microsoft Authenticator, Aegis alebo FreeOTP). |  |
| `nastavenie_2fa.krok1` | text | V aplikácii pridajte nový účet a zvoľte ručné zadanie kľúča (QR kód pribudne neskôr). |  |
| `nastavenie_2fa.krok2` | text | Zadajte tento kľúč (typ: časový, 6 číslic, 30 sekúnd): |  |
| `nastavenie_2fa.kluc_upozornenie` | text | Kľúč nikomu nehovorte a nikam ho neposielajte. Ak aplikácia chce adresu, použite: |  |
| `nastavenie_2fa.krok3` | text | Prepíšte sem šesťmiestny kód, ktorý aplikácia ukazuje. Dvojfaktor sa zapne až po správnom kóde. |  |
| `nastavenie_2fa.pole_kod` | text | Kód z aplikácie |  |
| `nastavenie_2fa.tlacidlo` | text | Zapnúť dvojfaktorové overenie |  |
| `nastavenie_2fa.chyba_vyprsalo` | chyba | Nastavenie vypršalo. Začnite znova. |  |
| `nastavenie_2fa.chyba_limit` | chyba | Príliš veľa nesprávnych kódov. Začnite znova (vygeneruje sa nové tajomstvo). |  |
| `nastavenie_2fa.chyba_kod` | chyba | Kód nie je správny. Skontrolujte čas v telefóne a skúste nový kód. |  |
| `nastavenie_2fa.chyba_uz_zapnute` | chyba | Dvojfaktorové overenie je už zapnuté. |  |
| `nastavenie_2fa.chyba_kod_neplatny` | chyba | Kód už nie je platný. Zadajte nový kód z aplikácie. |  |
| `nastavenie_2fa.chyba_zlyhalo` | chyba | Zapnutie sa nepodarilo. Skúste to znova. |  |
| `nastavenie_2fa.nadpis_uz_zapnute` | text | Dvojfaktorové overenie |  |
| `zalozne_kody.titulok` | text | Záložné kódy |  |
| `zalozne_kody.nadpis` | text | Dvojfaktorové overenie je zapnuté |  |
| `zalozne_kody.dolezite` | text | Uložte si tieto záložné kódy na bezpečné miesto. |  |
| `zalozne_kody.popis` | text | Každý sa dá použiť raz, keď nemáte telefón. Zobrazia sa len teraz a potom ich už nikto nevie zistiť (v databáze je len ich odtlačok). |  |
| `zalozne_kody.pokracovat` | text | Pokračovať na úvod |  |
| `uvod.nadpis` | text | Vitajte medzi stolovými hrami |  |
| `uvod.text` | text | Obsah hlavnej stránky pribudne neskôr. |  |
| `uvod.naposledy` | text | Naposledy ste sa prihlásili: {cas} (čas servera). Ak to nebolo vaše prihlásenie, ihneď zmeňte heslo a upovedomte správcu. | cas |
| `uvod.prve_prihlasenie` | text | Toto je vaše prvé prihlásenie. |  |
| `uvod.upozornenie_2fa` | text | Váš účet zatiaľ nemá zapnuté dvojfaktorové overenie. |  |
| `uvod.prava_nadpis` | text | Vaše oprávnenia |  |
| `zoznam.hladat` | text | Hľadať (meno, email) |  |
| `zoznam.stav` | text | Stav |  |
| `zoznam.stav_vsetci` | text | Všetci |  |
| `zoznam.stav_aktivni` | text | Aktívni |  |
| `zoznam.stav_neaktivni` | text | Neaktívni |  |
| `zoznam.filtrovat` | text | Filtrovať |  |
| `zoznam.najdenych` | text | Nájdených: {pocet} | pocet |
| `zoznam.ziadni` | text | Žiadni používatelia. |  |
| `zoznam.popis_tabulky` | text | Zoznam používateľov |  |
| `zoznam.stlpec_meno` | text | Meno |  |
| `zoznam.stlpec_email` | text | Email |  |
| `zoznam.stlpec_zobrazene` | text | Zobrazené meno |  |
| `zoznam.stlpec_aktivny` | text | Aktívny |  |
| `zoznam.stlpec_2fa` | text | 2FA |  |
| `zoznam.stlpec_posledne` | text | Posledné prihlásenie |  |
| `zoznam.strankovanie` | text | Stránkovanie |  |
| `zoznam.predchadzajuca` | text | Predchádzajúca |  |
| `zoznam.dalsia` | text | Ďalšia |  |
| `zoznam.strana` | text | Strana {strana} z {spolu} | strana,spolu |
| `heslo.chyba_kratke` | chyba | Heslo má mať aspoň {min} znakov. Najlepšie je dlhá veta. | min |
| `heslo.chyba_dlhe` | chyba | Heslo môže mať najviac 200 znakov. |  |
| `heslo.chyba_medzery` | chyba | Heslo nesmie obsahovať len medzery. |  |
| `heslo.chyba_rovnake_s_menom` | chyba | Heslo nesmie byť rovnaké ako prihlasovacie meno alebo e-mail. |  |
| `heslo.chyba_jednoduche` | chyba | Heslo je príliš jednoduché. |  |
| `heslo.chyba_ciste` | chyba | Toto heslo je príliš časté. Zvoľte iné. |  |
| `registracia.chyba_pozvanka` | chyba | Pozvánka je neplatná alebo už bola použitá. |  |
| `registracia.chyba_prihlaseny` | chyba | V tomto okne ste už prihlásený, preto sa registrácia neotvorila. Otvorte odkaz z pozvánky v anonymnom okne, alebo sa odhláste a otvorte ho znova. |  |
| `registracia.chyba_meno_format` | chyba | Prihlasovacie meno má mať 3 až 50 znakov: písmená bez diakritiky, číslice, bodku, podčiarkovník alebo pomlčku. |  |
| `registracia.chyba_pouzivatel_existuje` | chyba | Toto prihlasovacie meno alebo e-mail už existuje. Zvoľte iné meno. |  |
| `registracia.chyba_meno_neplatne` | chyba | Prihlasovacie meno nie je platné. |  |
| `heslo.chyba_nezhoduju` | chyba | Heslá sa nezhodujú. |  |
| `heslo.chyba_nove_nezhoduju` | chyba | Nové heslá sa nezhodujú. |  |
| `heslo.chyba_sucasne` | chyba | Súčasné heslo nie je správne. |  |
| `heslo.chyba_nove_ine` | chyba | Nové heslo musí byť iné ako súčasné. |  |
| `heslo.chyba_zmena_zlyhala` | chyba | Zmenu sa nepodarilo vykonať. |  |
| `overenie.chyba_odkaz` | chyba | Odkaz je neplatný alebo už vypršal. |  |
| `email.overenie_emailu.predmet` | email_predmet | Overte svoj e-mail |  |
| `email.registracia.telo` | email_telo | Dobrý deň, ⏎  ⏎ vaša registrácia bola prijatá. Svoj e-mail overíte na tomto odkaze (platí 24 hodín): ⏎ {odkaz} ⏎  ⏎ Ak ste sa neregistrovali, tento e-mail ignorujte. | odkaz |
| `email.novy_odkaz.telo` | email_telo | Dobrý deň, ⏎  ⏎ nový odkaz na overenie e-mailu (platí 24 hodín): ⏎ {odkaz} ⏎  ⏎ Ak ste o odkaz nežiadali, e-mail ignorujte. | odkaz |
| `email.reset_hesla.predmet` | email_predmet | Obnovenie hesla |  |
| `email.reset_hesla.telo` | email_telo | Dobrý deň, ⏎  ⏎ heslo obnovíte na tomto odkaze (platí 30 minút, použiť ho možno raz): ⏎ {odkaz} ⏎  ⏎ Ak ste o obnovenie nežiadali, e-mail ignorujte, vaše heslo sa nezmenilo. | odkaz |
| `jadro.akcia.osobitne` | text | Osobitné |  |
| `jadro.akcia.pridat` | text | Pridať |  |
| `jadro.akcia.upravit` | text | Upraviť |  |
| `jadro.akcia.vidi` | text | Vidí |  |
| `jadro.akcia.zmazat` | text | Zmazať |  |
| `jadro.menu.roly` | text | Roly |  |
| `jadro.tlacidlo.ulozit` | text | Uložiť |  |
| `jadro.tlacidlo.zrusit` | text | Zrušiť |  |
| `matica.2fa_napoveda` | bublina | Zmena práv roly vyžaduje čerstvý kód z overovacej aplikácie. Kód platí len raz. |  |
| `matica.nadpis` | text | Práva roly {rola} | rola |
| `matica.stlpec_modul` | text | Modul |  |
| `matica.vyzaduje_2fa` | text | Vyžaduje overovací kód |  |
| `matica.zamknute_admin` | text | Rola Administrátor má vždy všetky práva a nedá sa meniť. |  |
| `matica.zamknute_ikona` | text | Zamknuté |  |
| `role.aktivovat` | text | Aktivovať |  |
| `role.chyba_2fa_potrebne` | chyba | Na túto zmenu potrebujete zapnuté dvojfaktorové overenie. |  |
| `role.chyba_chranena` | chyba | Túto rolu nemožno zmeniť, deaktivovať ani zmazať. |  |
| `role.chyba_existuje` | chyba | Rola s týmto kódom už existuje. |  |
| `role.chyba_konflikt` | chyba | Rolu medzitým zmenil niekto iný. Načítajte stránku znova a zopakujte zmenu. |  |
| `role.chyba_neexistuje` | chyba | Rola neexistuje. |  |
| `role.chyba_neplatne` | chyba | Zadané údaje nie sú platné. Skontrolujte kód, názov a popis. |  |
| `role.chyba_pouzita` | chyba | Rola je priradená používateľom, preto ju nemožno zmazať. Môžete ju deaktivovať. |  |
| `role.chyba_seba_zamknutie` | chyba | Túto zmenu nemožno uložiť, prišli by ste o právo spravovať roly. |  |
| `role.deaktivovat` | text | Deaktivovať |  |
| `role.formular_nova` | text | Nová rola |  |
| `role.formular_uprava` | text | Úprava roly |  |
| `role.kod` | text | Kód roly |  |
| `role.kod_napoveda` | bublina | Malé písmená bez diakritiky, číslice a podčiarkovník, 3 až 40 znakov, začína písmenom. Kód sa po uložení už nemení. |  |
| `role.nazov` | text | Názov |  |
| `role.popis` | text | Popis |  |
| `role.popis_tabulky` | text | Zoznam rolí |  |
| `role.potvrdenie_zmazania` | text | Naozaj zmazať rolu {rola}? Zmazanie sa nedá vrátiť. | rola |
| `role.prava_odkaz` | text | Práva roly |  |
| `role.pridana` | hlaska | Rola bola pridaná. |  |
| `role.pridat` | text | Pridať rolu |  |
| `role.stlpec_pocet_pouzivatelov` | text | Počet používateľov |  |
| `role.stlpec_pocet_prav` | text | Počet práv |  |
| `role.stlpec_systemova` | text | Systémová |  |
| `role.ulozene` | hlaska | Zmeny boli uložené. |  |
| `role.ziadne` | text | Žiadne roly. |  |
| `role.zmazana` | hlaska | Rola bola zmazaná. |  |
| `detail.chyba_posledny_spravca` | chyba | Nemožno odobrať rolu poslednému správcovi. |  |
| `detail.chyba_pouzivatel` | chyba | Používateľ neexistuje. |  |
| `detail.chyba_priradenie` | chyba | Používateľ túto rolu nemá alebo už má vybranú novú rolu. |  |
| `detail.chyba_rola_neaktivna` | chyba | Vybraná rola je neaktívna. |  |
| `detail.chyba_vlastna` | chyba | Vlastnú rolu si zmeniť nemôžete. |  |
| `detail.oznamenie_odoslane` | hlaska | Rola bola zmenená a oznámenie bolo odoslané. |  |
| `detail.oznamenie_zlyhalo` | chyba | Rola bola zmenená, ale oznámenie sa nepodarilo odoslať. |  |
| `detail.oznamit_ano` | text | Áno, poslať e-mail |  |
| `detail.oznamit_nie` | text | Nie, neposielať |  |
| `detail.oznamit_otazka` | text | Poslať používateľovi oznámenie o zmene e-mailom? |  |
| `detail.rola_zmenena` | hlaska | Rola bola zmenená. |  |
| `detail.roly_nadpis` | text | Roly používateľa |  |
| `detail.vymenit` | text | Zmeniť rolu |  |
| `email.zmena_roly.predmet` | email_predmet | Zmena vašej roly |  |
| `email.zmena_roly.telo` | email_telo | Dobrý deň {meno},

vaša rola sa zmenila. Nová rola: {rola}.

Vaše platné oprávnenia:
{opravnenia}

Ak so zmenou nesúhlasíte, obráťte sa na správcu. | meno,rola,opravnenia |
| `detail.opravnenia_nadpis` | text | Platné oprávnenia |  |
| `detail.rola_povodna` | text | Vymeniť rolu |  |
| `detail.ziadne_opravnenia` | text | Žiadne oprávnenia. |  |
| `email.pozvanka.predmet` | email_predmet | Pozvánka na web Hráme stolové hry |  |
| `email.pozvanka.telo` | email_telo | Dobrý deň,

pozývame vás na web Hráme stolové hry. Zaregistrujete sa na tomto odkaze (počet dní platnosti: {dni}, použiť ho možno raz):
{odkaz}

Ak pozvánku nečakáte, tento e-mail ignorujte. | odkaz,dni |
| `jadro.menu.pozvanky` | text | Pozvánky |  |
| `overenie.hotovo` | text | E-mail je overený. Môžete sa prihlásiť. |  |
| `overenie.nadpis` | text | Overenie e-mailu |  |
| `overenie.novy_odkaz` | text | Poslať nový odkaz |  |
| `overenie.novy_odkaz_hotovo` | text | Ak adresa čaká na overenie, poslali sme na ňu nový odkaz. |  |
| `overenie.tlacidlo` | text | Overiť e-mail |  |
| `pozvanky.chyba_email` | chyba | E-mailová adresa nie je platná. |  |
| `pozvanky.chyba_limit` | chyba | Dosiahli ste denný limit pozvánok. Skúste to neskôr. |  |
| `pozvanky.chyba_neaktivna` | chyba | Túto pozvánku už nie je možné zrušiť. |  |
| `pozvanky.chyba_nemozna` | chyba | Na túto adresu sa pozvánka nedá poslať. |  |
| `pozvanky.nova_nadpis` | text | Nová pozvánka |  |
| `pozvanky.odoslana` | text | Pozvánka bola odoslaná. |  |
| `pozvanky.odoslat` | text | Odoslať pozvánku |  |
| `pozvanky.pole_meno` | text | Meno pozvaného (nepovinné) |  |
| `pozvanky.stav_odoslana` | text | Čaká na prijatie |  |
| `pozvanky.stav_prijata` | text | Prijatá |  |
| `pozvanky.stav_vyprsana` | text | Vypršala |  |
| `pozvanky.stav_zrusena` | text | Zrušená |  |
| `pozvanky.stlpec_platne` | text | Platná do |  |
| `pozvanky.stlpec_pozval` | text | Kto pozval |  |
| `pozvanky.ziadne` | text | Žiadne pozvánky. |  |
| `pozvanky.zrusena` | text | Pozvánka bola zrušená. |  |
| `pozvanky.zrusit` | text | Zrušiť pozvánku |  |
| `registracia.hotovo` | text | Registrácia bola prijatá. Na váš e-mail sme poslali odkaz na jeho overenie. |  |
| `registracia.nadpis` | text | Registrácia |  |
| `registracia.pole_heslo_znova` | text | Heslo ešte raz |  |
| `registracia.pole_meno` | text | Prihlasovacie meno |  |
| `registracia.tlacidlo` | text | Zaregistrovať sa |  |
| `heslo.chyba_uniknute` | chyba | Toto heslo sa nachádza v databáze uniknutých hesiel. Zvoľte iné. |  |
| `heslo.napoveda` | text | Môžete použiť medzery aj diakritiku. Veľké písmená, číslice ani znaky nie sú povinné, dôležitá je dĺžka. |  |
| `heslo.napoveda_vygenerovane` | text | Heslo si hneď uložte do správcu hesiel. Neskôr sa už nedá zobraziť. |  |
| `heslo.vygenerovat` | text | Vygenerovať náhodné heslo |  |
| `heslo.zobrazit` | text | Zobraziť heslo |  |
| `registracia.chce_2fa` | text | Chcem zapnúť dvojfaktorové overenie (odporúčame) |  |
| `registracia.napoveda_2fa` | text | Po prihlásení vás prevedieme nastavením. Budete potrebovať overovaciu aplikáciu v telefóne. |  |
| `pozvanky.chyba_email_existuje` | chyba | Používateľ s týmto e-mailom už existuje. |  |
| `registracia.chyba_email_existuje` | chyba | Účet s vaším e-mailom už existuje. Prihláste sa. |  |
| `registracia.chyba_meno_obsadene` | chyba | Toto prihlasovacie meno je už obsadené. Zvoľte iné. |  |
| `email.heslo_zmenene.predmet` | email_predmet | Vaše heslo bolo zmenené |  |
| `email.heslo_zmenene.telo` | email_telo | Dobrý deň,

heslo k vášmu účtu bolo práve zmenené.

Ak ste to neboli vy, hneď si heslo obnovte cez Zabudnuté heslo na prihlasovacej stránke a dajte vedieť správcovi. |  |
| `heslo.nove_nastavit` | text | Nastaviť nové heslo |  |
| `heslo.obnova_hotova` | text | Heslo je zmenené. Prihláste sa novým heslom. |  |
| `heslo.pole_sucasne` | text | Súčasné heslo |  |
| `heslo.zabudnute` | text | Zabudnuté heslo |  |
| `heslo.zabudnute_hotovo` | text | Ak účet s touto adresou existuje, poslali sme naň odkaz na obnovu hesla. |  |
| `heslo.zabudnute_poslat` | text | Poslať odkaz na obnovu hesla |  |
| `heslo.zmena_hotova` | text | Heslo je zmenené. Na ostatných zariadeniach sa treba prihlásiť znova. |  |
| `heslo.zmenit` | text | Zmeniť heslo |  |
| `detail.rola_caka` | hlaska | Nová rola začne platiť, keď si používateľ zapne dvojfaktorové overenie. Dovtedy mu ostáva pôvodná. |  |
| `detail.rola_obmedzena` | text | Čaká na zapnutie dvojfaktorového overenia |  |
| `email.dvojfaktor_vypnuty.predmet` | email_predmet | Dvojfaktorové overenie bolo vypnuté |  |
| `email.dvojfaktor_vypnuty.telo` | email_telo | Dobrý deň,

na vašom účte bolo práve vypnuté dvojfaktorové overenie.

Ak ste to neboli vy, hneď si zmeňte heslo, overenie znova zapnite a dajte vedieť správcovi. |  |
| `email.zmena_emailu_oznam.predmet` | email_predmet | Žiadosť o zmenu e-mailu |  |
| `email.zmena_emailu_oznam.telo` | email_telo | Dobrý deň,
| `email.adresa_obsadena.predmet` | email_predmet | Niekto zadal vašu e-mailovú adresu |  |
| `email.adresa_obsadena.telo` | email_telo | Upozornenie majiteľovi adresy, ktorú si niekto iný skúsil pridať |  |

k vášmu účtu bola zadaná žiadosť o zmenu e-mailu. Zmena platí až po potvrdení novej adresy.

Ak ste to neboli vy, hneď si zmeňte heslo a dajte vedieť správcovi. |  |
| `email.zmena_emailu.telo` | email_telo | Dobrý deň,

novú adresu k svojmu účtu potvrdíte na tomto odkaze (platí 24 hodín):
{odkaz}

Ak ste o zmenu nežiadali, tento e-mail ignorujte. | odkaz |
| `nastavenie_2fa.chyba_povinne` | chyba | Pre vašu rolu je dvojfaktorové overenie povinné, preto sa nedá vypnúť. |  |
| `nastavenie_2fa.neskor` | text | Teraz nie |  |
| `nastavenie_2fa.povinne_spravca` | text | Správca musí mať zapnuté dvojfaktorové overenie. Pokračovať môžete až po jeho zapnutí. |  |
| `nastavenie_2fa.vypnut` | text | Vypnúť dvojfaktorové overenie |  |
| `nastavenie_2fa.vypnut_upozornenie` | text | Účet bude chránený len heslom. Záložné kódy a zapamätané zariadenia sa zrušia. |  |
| `nastavenie_2fa.vypnute` | hlaska | Dvojfaktorové overenie je vypnuté. |  |
| `profil.chyba_meno` | chyba | Zobrazené meno môže mať najviac 80 znakov. |  |
| `profil.email_hotovo` | hlaska | Poslali sme e-mail na zadanú adresu. Dovtedy platí pôvodný e-mail. |  |
| `profil.email_novy` | text | Nový e-mail |  |
| `profil.email_zmenit` | text | Zmeniť e-mail |  |
| `profil.meno_napoveda` | text | Zobrazené meno uvidia ostatní. Prihlasovacie meno môže zmeniť len správca. |  |
| `profil.nadpis` | text | Môj profil |  |
| `profil.rola_obmedzena` | text | Oprávnenia roly {rola} začnú platiť, keď si zapnete dvojfaktorové overenie. | rola |
| `role.overenie` | text | Druhé overenie |  |
| `role.overenie_aplikacia` | text | Kód z overovacej aplikácie |  |
| `role.overenie_ziadne` | text | Nevyžaduje sa |  |
| `nastavenie_2fa.app_google` | text | Google Authenticator (vydavateľ Google LLC) |  |
| `nastavenie_2fa.app_microsoft` | text | Microsoft Authenticator (vydavateľ Microsoft Corporation) |  |
| `nastavenie_2fa.instalacia` | text | Ak aplikáciu ešte nemáte, stačí jedna z týchto dvoch, obe sú zadarmo. Na telefóne otvorte odkaz pre svoj systém alebo ju vyhľadajte v obchode podľa názvu, skontrolujte vydavateľa, nainštalujte ju a otvorte. |  |
| `nastavenie_2fa.krok_aplikacia` | text | Pripravte si aplikáciu v telefóne |  |
| `nastavenie_2fa.krok_overenie` | text | Overte, že kód funguje |  |
| `nastavenie_2fa.krok_ucet` | text | Pridajte účet do aplikácie |  |
| `nastavenie_2fa.obchod_android` | text | Stiahnuť pre Android (Google Play) |  |
| `nastavenie_2fa.obchod_iphone` | text | Stiahnuť pre iPhone (App Store) |  |
| `nastavenie_2fa.url_google_android` | text | https://play.google.com/store/apps/details?id=com.google.android.apps.authenticator2 |  |
| `nastavenie_2fa.url_google_iphone` | text | https://apps.apple.com/app/google-authenticator/id388497605 |  |
| `nastavenie_2fa.url_microsoft_android` | text | https://play.google.com/store/apps/details?id=com.azure.authenticator |  |
| `nastavenie_2fa.url_microsoft_iphone` | text | https://apps.apple.com/app/microsoft-authenticator/id983156458 |  |
| `sprievodca.dalej` | text | Ďalej |  |
| `sprievodca.krok` | text | Krok {krok} z {spolu} | krok,spolu |
| `sprievodca.spat` | text | Späť |  |
| `zalozne_kody.krok` | text | Odložte si záložné kódy |  |
| `zalozne_kody.potvrdenie` | text | Záložné kódy mám bezpečne uložené |  |
| `nastavenie_2fa.qr` | text | V aplikácii zvoľte pridanie účtu, potom naskenovanie QR kódu, a namierte fotoaparát na tento obrázok. |  |
| `nastavenie_2fa.qr_popis` | text | QR kód na pridanie účtu do overovacej aplikácie |  |
| `nastavenie_2fa.qr_rucne` | text | Ak sa QR kód nedá naskenovať, pridajte účet ručne: |  |
| `role.stlpec_aktivna` | text | Aktívna |  |
| `jadro.menu.moduly` | text | Správa modulov |  |
| `moduly.hlavny` | text | Hlavný modul |  |
| `moduly.hlavny_popis` | text | Používatelia, roly, prihlásenie, texty a nastavenia webu. Ostatné moduly na ňom stoja, preto sa nedá vypnúť. |  |
| `nastavenia.2fa_napoveda` | bublina | Zmena nastavenia vyžaduje čerstvý kód z overovacej aplikácie. Kód platí len raz. |  |
| `nastavenia.chyba_konflikt` | chyba | Nastavenie medzitým zmenil niekto iný. Skontrolujte hodnotu a zopakujte zmenu. |  |
| `nastavenia.chyba_neexistuje` | chyba | Toto nastavenie neexistuje. |  |
| `nastavenia.chyba_neplatne` | chyba | Zadajte celé číslo v povolenom rozsahu. |  |
| `nastavenia.nova_hodnota` | text | Nová hodnota |  |
| `nastavenia.popis_tabulky` | text | Nastavenia modulu |  |
| `nastavenia.rozsah` | text | Povolený rozsah je {min} až {max}, predvolená hodnota {predvolena}. | min,max,predvolena |
| `nastavenia.stlpec_hodnota` | text | Hodnota |  |
| `nastavenia.stlpec_nazov` | text | Nastavenie |  |
| `jednotka.dni.jedna` | text | deň |  |
| `jednotka.dni.malo` | text | dni |  |
| `jednotka.dni.vela` | text | dní |  |
| `jednotka.hodiny.jedna` | text | hodina |  |
| `jednotka.hodiny.malo` | text | hodiny |  |
| `jednotka.hodiny.vela` | text | hodín |  |
| `jednotka.minuty.jedna` | text | minúta |  |
| `jednotka.minuty.malo` | text | minúty |  |
| `jednotka.minuty.vela` | text | minút |  |
| `jednotka.pokusy.jedna` | text | pokus |  |
| `jednotka.pokusy.malo` | text | pokusy |  |
| `jednotka.pokusy.vela` | text | pokusov |  |
| `jednotka.znaky.jedna` | text | znak |  |
| `jednotka.znaky.malo` | text | znaky |  |
| `jednotka.znaky.vela` | text | znakov |  |
| `jadro.menu.sprava` | text | Správa |  |
| `jadro.menu.vzhlad` | text | Vzhľad |  |
| `vzhlad.chyba_neplatna` | chyba | Vyberte farbu z ponuky. |  |
| `vzhlad.chyba_svetla` | chyba | Farba je príliš svetlá, biely text na tlačidlách by sa nedal čítať. Vyberte tmavšiu. |  |
| `vzhlad.pole_farba` | text | Farba zvýraznenia |  |
| `vzhlad.popis` | text | Farba tlačidiel, odkazov a zvýraznení na celom webe. |  |
| `vzhlad.povodna` | text | Vrátiť pôvodnú farbu |  |
| `vzhlad.animacie.vypnute` | text | Vypnuté |  |
| `vzhlad.animacie.zapnute` | text | Zapnuté |  |
| `vzhlad.bezna` | text | Bežná |  |
| `vzhlad.chyba_logo` | chyba | Logo sa nepodarilo prijať. Použite obrázok PNG do 200 kB a 512 × 512 bodov. |  |
| `vzhlad.chyba_nazov` | chyba | Názov musí mať 2 až 60 znakov a nesmie obsahovať zložené ani špicaté zátvorky. |  |
| `vzhlad.chyba_pozadie` | chyba | Pozadie je príliš tmavé, text by sa nedal čítať. Vyberte svetlejšie. |  |
| `vzhlad.farba.cervena` | text | Červená |  |
| `vzhlad.farba.fialova` | text | Fialová |  |
| `vzhlad.farba.hneda` | text | Hnedá |  |
| `vzhlad.farba.indigova` | text | Indigová |  |
| `vzhlad.farba.modra` | text | Modrá |  |
| `vzhlad.farba.tyrkysova` | text | Tyrkysová |  |
| `vzhlad.farba.vinova` | text | Vínová |  |
| `vzhlad.farba.zelena` | text | Zelená |  |
| `vzhlad.hustota.kompaktna` | text | Kompaktná |  |
| `vzhlad.hustota.vzdusna` | text | Vzdušná |  |
| `vzhlad.logo_odstranit` | text | Odstrániť logo |  |
| `vzhlad.logo_ziadne` | text | Bez loga |  |
| `vzhlad.osobny_popis` | text | Platí len pre váš účet, na počítači aj na telefóne. |  |
| `vzhlad.pismo.patkove` | text | Pätkové |  |
| `vzhlad.pismo.siroke` | text | Široké |  |
| `vzhlad.pismo.system` | text | Systémové |  |
| `vzhlad.podla_webu` | text | Podľa webu |  |
| `vzhlad.pole_animacie` | text | Animácie |  |
| `vzhlad.pole_odkazy` | text | Externé odkazy otvárať |  |
| `vzhlad.odkazy.nova` | text | V novej karte |  |
| `vzhlad.odkazy.tato` | text | V tejto karte |  |
| `vzhlad.pole_hustota` | text | Hustota |  |
| `vzhlad.pole_logo` | text | Logo (PNG, najviac 200 kB a 512 × 512 bodov) |  |
| `vzhlad.pole_nazov` | text | Názov webu |  |
| `vzhlad.pole_pismo` | text | Typ písma |  |
| `vzhlad.pole_povolene` | text | Farby, z ktorých si môžu vyberať používatelia |  |
| `vzhlad.pole_pozadie` | text | Pozadie stránky (svetlý režim) |  |
| `vzhlad.pole_rezim` | text | Režim |  |
| `vzhlad.pole_velkost` | text | Veľkosť písma |  |
| `vzhlad.pole_zaoblenie` | text | Zaoblenie rohov |  |
| `vzhlad.rezim.svetly` | text | Svetlý |  |
| `vzhlad.rezim.system` | text | Podľa zariadenia |  |
| `vzhlad.rezim.tmavy` | text | Tmavý |  |
| `vzhlad.velkost.mala` | text | Menšia |  |
| `vzhlad.velkost.velka` | text | Väčšia |  |
| `vzhlad.zaoblenie.male` | text | Malé |  |
| `vzhlad.zaoblenie.stredne` | text | Stredné |  |
| `vzhlad.zaoblenie.velke` | text | Veľké |  |
| `vzhlad.zaoblenie.ziadne` | text | Žiadne |  |
| `detail.chyba_email_limit` | chyba | Pre tento účet bolo za poslednú hodinu priveľa žiadostí. Skúste to neskôr. |  |
| `detail.chyba_email_obsadeny` | chyba | Túto adresu už používa iný účet. |  |
| `detail.email_hotovo` | hlaska | Na novú adresu sme poslali odkaz na potvrdenie. |  |
| `detail.email_popis` | text | Nová adresa začne platiť, až keď ju používateľ potvrdí z odkazu. Vopred si overte, že o zmenu žiada naozaj on. |  |
| `email.zalozny_email_oznam.predmet` | email_predmet | Zmena záložného e-mailu |  |
| `email.zalozny_email_oznam.telo` | email_telo | Dobrý deň,

k vášmu účtu sa nastavuje alebo mení záložný e-mail.

Ak ste to neboli vy, hneď si zmeňte heslo a dajte vedieť správcovi. |  |
| `email.zalozny_email.telo` | email_telo | Dobrý deň,

túto adresu si niekto zadal ako záložnú. Potvrdíte ju na tomto odkaze (platí 24 hodín):
{odkaz}

Ak ste to neboli vy, tento e-mail ignorujte. | odkaz |
| `email.zmena_emailu_spravca_oznam.telo` | email_telo | Dobrý deň,

správca zadal k vášmu účtu novú e-mailovú adresu. Zmena platí až po jej potvrdení.

Ak ste o to nežiadali, hneď sa obráťte na správcu. |  |
| `email.zmena_emailu_spravca.telo` | email_telo | Dobrý deň,

správca zadal túto adresu k vášmu účtu. Potvrdíte ju na tomto odkaze (platí 24 hodín):
{odkaz}

Ak o účte neviete, tento e-mail ignorujte. | odkaz |
| `profil.chyba_zalozny_rovnaky` | chyba | Záložná adresa musí byť iná ako hlavná. |  |
| `profil.zalozny_hotovo` | hlaska | Poslali sme e-mail na zadanú adresu. |  |
| `profil.caka_overenie` | text | Na adresu {adresa} sme poslali e-mail. Čaká na potvrdenie. | adresa |
| `profil.zalozny_nadpis` | text | Záložný e-mail |  |
| `profil.zalozny_odstraneny` | hlaska | Záložný e-mail je odstránený. |  |
| `profil.zalozny_odstranit` | text | Odstrániť záložný e-mail |  |
| `profil.zalozny_pole` | text | Nová záložná adresa |  |
| `profil.zalozny_popis` | text | Ak hlavná adresa prestane fungovať, odkaz na obnovenie hesla si môžete dať poslať na záložnú. |  |
| `profil.zalozny_poslat` | text | Poslať overovací odkaz |  |
| `heslo.pole_nove` | text | Nové heslo |  |
| `heslo.pravidlo_dlzka` | text | Aspoň {min} znakov | min |
| `heslo.pravidlo_meno` | text | Iné ako prihlasovacie meno a e-mail |  |
| `heslo.pravidlo_opakovanie` | text | Nie je to stále ten istý znak |  |
| `heslo.pravidlo_zhoda` | text | Obe heslá sa zhodujú |  |
| `heslo.pravidla_odporucane` | text | Odporúčané, uloženie neblokujú |  |
| `heslo.pravidla_povinne` | text | Povinné |  |
| `heslo.pravidlo_cislica` | text | Číslica (0–9) |  |
| `heslo.pravidlo_male` | text | Malé písmeno (a–z) |  |
| `heslo.pravidlo_uniknute` | text | Nie je bežné ani uniknuté (overí sa pri uložení) |  |
| `heslo.pravidlo_velke` | text | Veľké písmeno (A–Z) |  |
| `heslo.pravidlo_znak` | text | Špeciálny znak (! ? # …) |  |
| `jadro.pripravujeme` | text | Pripravujeme |  |
| `profil.prava_komponent` | text | Komponent: {komponent} | komponent |
| `profil.prava_popis` | text | Zobrazujú sa len komponenty, v ktorých máte právo. Pri značke Pripravujeme obrazovka pribudne neskôr. |  |
| `profil.prava_rola` | text | Rola: {rola} | rola |
| `profil.prava_suhrn` | text | Počet oprávnení: {pocet}, počet komponentov: {komponenty}. | pocet,komponenty |
| `heslo.skryt` | text | Skryť heslo |  |
| `jadro.napoveda` | text | Nápoveda |  |
| `profil.prava_povolene` | text | Povolené |  |
| `heslo.bublina_generovat` | bublina | Vyplní obe polia a heslo zobrazí. |  |
| `heslo.bublina_skryt` | bublina | Heslo sa zakryje bodkami. |  |
| `heslo.bublina_zobrazit` | bublina | Ukáže, čo ste napísali. |  |
| `jadro.bublina.menu` | bublina | Profil, vzhľad a odhlásenie. |  |
| `jadro.bublina.napoveda` | bublina | Kliknutím zobrazíte vysvetlenie. |  |
| `jadro.bublina.ulozit` | bublina | Uloží zmenu. |  |
| `jadro.bublina.zrusit` | bublina | Vráti pôvodnú hodnotu, nič sa neuloží (aj klávesa Esc). |  |
| `profil.bublina_povolene` | bublina | Toto oprávnenie máte. |  |
| `jadro.menu.texty` | text | Texty a bubliny |  |
| `sprava_textov.chyba_konflikt` | text | Text medzitým zmenil niekto iný. Skontrolujte aktuálnu hodnotu a uložte znova. |  |
| `sprava_textov.chyba_neplatne` | text | Text sa nepodarilo uložiť: je prázdny, pridlhý, obsahuje nepovolené znaky alebo v ňom chýba premenná. |  |
| `sprava_textov.dalsia` | text | Ďalšia strana |  |
| `sprava_textov.emaily` | text | E-maily |  |
| `sprava_textov.hladat` | text | Hľadať v textoch… |  |
| `sprava_textov.komponenty` | text | Komponenty |  |
| `sprava_textov.len_zmenene` | text | Len zmenené |  |
| `sprava_textov.nechat_symboly` | text | Premenné v zátvorkách {zatvorky} nemeňte. | zatvorky |
| `sprava_textov.nic` | text | Nič sa nenašlo. |  |
| `sprava_textov.obnovit` | text | Vrátiť pôvodný text |  |
| `sprava_textov.povodny` | text | Pôvodný text: {text} | text |
| `sprava_textov.prava` | text | Máte právo: {prava} | prava |
| `sprava_textov.pravo_email` | text | upraviť e-maily (2FA) |  |
| `sprava_textov.pravo_upravit` | text | upraviť |  |
| `sprava_textov.pravo_vidi` | text | zobraziť |  |
| `sprava_textov.predosla` | text | Predošlá strana |  |
| `sprava_textov.tlacidlo_hladat` | text | Hľadať |  |
| `sprava_textov.typ_bublina` | text | Bublina |  |
| `sprava_textov.typ_chyba` | text | Chyba |  |
| `sprava_textov.typ_email` | text | E-mail |  |
| `sprava_textov.typ_hlaska` | text | Hláška |  |
| `sprava_textov.typ_text` | text | Stránka |  |
| `sprava_textov.typ_vsetky` | text | Všetky typy |  |
| `sprava_textov.vsetko` | text | Všetko |  |
| `sprava_textov.zamok` | text | Pred uložením sa vyžaduje kód 2FA |  |
| `sprava_textov.znakov` | text | Najviac {pocet} znakov | pocet |
| `profil.menu_udaje` | text | Osobné údaje |  |
| `profil.menu_zabezpecenie` | text | Heslo a overenie |  |
| `simulacia.bublina_simulovat` | bublina | Uvidíte web ako táto rola. |  |
| `simulacia.bublina_ukoncit` | bublina | Vrátite sa k svojim plným právam. |  |
| `simulacia.simulovat` | text | Simulovať rolu |  |
| `simulacia.stitok` | text | Simulácia: {rola} | rola |
| `simulacia.ukoncena` | hlaska | Simulácia je ukončená. |  |
| `simulacia.ukoncit` | text | Ukončiť simuláciu |  |
| `simulacia.zapnuta` | hlaska | Simulácia je zapnutá. Ukončíte ju kliknutím na štítok v hornej lište. |  |
| `profil.menu_vzhlad` | text | Môj vzhľad |  |
| `email.pozvanka.uvod` | email_telo | Dobrý deň,

pozývame vás na web Hráme stolové hry. |  |
| `pozvanky.chyba_text` | chyba | Text pozvánky je pridlhý alebo obsahuje nepovolené znaky. |  |
| `pozvanky.pole_text` | text | Text pozvánky |  |
| `pozvanky.text_popis` | text | Upravený text sa pošle len v tejto pozvánke a nikde sa neuloží. Odkaz na registráciu sa pridá za neho. |  |
| `role.bublina_prava` | bublina | Zoznam toho, čo táto rola smie robiť. |  |
| `role.stitok_aplikacia` | text | Aplikácia |  |
| `role.stitok_neaktivna` | text | Neaktívna |  |
| `role.stlpec_opravnenia` | text | Oprávnenia |  |
| `role.stlpec_pouz` | text | Použ. |  |
| `sprava_textov.modul` | text | Modul: {nazov} | nazov |
| `strankovanie.chyba_rozsah` | chyba | Zadajte počet od 1 do 200. |  |
| `strankovanie.na_stranu` | text | Na stranu |  |
| `strankovanie.nadpis` | text | Záznamov na stranu |  |
| `strankovanie.napoveda` | text | Zapamätá sa pre vás pri všetkých zoznamoch. |  |
| `strankovanie.pouzit` | text | Použiť |  |
| `strankovanie.vlastny` | text | Vlastný počet (1 – 200) |  |
| `strankovanie.zobrazene` | text | Zobrazené {od}–{do} z {spolu} | od,do,spolu |
| `pozvanky.chyba_odkaz` | chyba | Do textu pozvánky nemožno vložiť odkaz, webovú ani e-mailovú adresu. Za bodkou vo vete nechajte medzeru. |  |
| `dvojfaktor.strata` | text | Stratili ste telefón? Zadajte jeden zo záložných kódov. Potom si v profile zvoľte Zmeniť telefón. |  |
| `profil.telefon_nadpis` | text | Telefón s overovacou aplikáciou |  |
| `profil.telefon_popis` | text | Potvrďte heslom a kódom. Ak telefón nemáte, zadajte záložný kód. Potom naskenujete nový QR kód a dostanete nové záložné kódy. |  |
| `profil.telefon_zmenit` | tlacidlo | Zmeniť telefón |  |
| `detail.dvojfaktor_zrusit` | tlacidlo | Zrušiť dvojfaktorové overenie |  |
| `detail.dvojfaktor_popis` | text | Použite len pri strate telefónu aj záložných kódov. Vopred si overte, že o to žiada naozaj on. |  |
| `detail.dvojfaktor_zruseny` | text | Dvojfaktorové overenie používateľa je zrušené. |  |
| `email.dvojfaktor_zruseny.predmet` | email_predmet | Správca zrušil vaše dvojfaktorové overenie |  |
| `email.dvojfaktor_zruseny.telo` | email_telo | Dobrý deň,\n\nsprávca zrušil dvojfaktorové overenie vášho účtu. Po prihlásení si ho zapnite znova.\n\nAk ste o to nežiadali, hneď si zmeňte heslo a dajte vedieť správcovi. |  |
| `email.dvojfaktor_zmeneny.predmet` | email_predmet | Dvojfaktorové overenie je na novom telefóne |  |
| `email.dvojfaktor_zmeneny.telo` | email_telo | Dobrý deň,\n\ndvojfaktorové overenie vášho účtu bolo prenesené na nový telefón. Starý telefón a staré záložné kódy už neplatia.\n\nAk ste to neboli vy, hneď dajte vedieť správcovi. |  |
| `matica.zapnute` | text | zapnuté {pocet} z {spolu} | pocet,spolu |
| `matica.rozbalit` | tlacidlo | Rozbaliť všetko |  |
| `matica.zbalit` | tlacidlo | Zbaliť všetko |  |
| `heslo.rada_iny_ucet` | text | Nepoužívajte heslo, ktoré už máte v inom účte. |  |

## Modul Stolové hry (SQL 061–063)

| Kľúč | Typ | Text |
|---|---|---|
| `stolove_hry.aj_podriadene` | text | zmazať aj položky pod ním |
| `stolove_hry.bez_obrazka` | text | bez obrázka |
| `stolove_hry.chcem` | text | Chcem |
| `stolove_hry.chyba_konflikt` | chyba | Hru medzitým zmenil niekto iný. Obnovte stránku a zmenu zopakujte. |
| `stolove_hry.chyba_nazov` | chyba | Hra s týmto názvom už existuje. |
| `stolove_hry.chyba_neexistuje` | chyba | Takáto hra neexistuje alebo ju nemôžete vidieť. |
| `stolove_hry.chyba_neplatne` | chyba | Niektorá hodnota nie je správna. Skontrolujte čísla, rozsahy od – do a adresy. |
| `stolove_hry.chyba_vela` | chyba | Dosiahli ste najvyšší počet riadkov. |
| `stolove_hry.ciarkou` | text | Viac mien oddeľte čiarkou. |
| `stolove_hry.czsk.neoverene` | text | neoverené |
| `stolove_hry.czsk.nevydane` | text | nevydané |
| `stolove_hry.czsk.vydane` | text | vydané |
| `stolove_hry.do_navrhu` | text | Vrátiť na dopracovanie |
| `stolove_hry.dole` | text | Posunúť dole |
| `stolove_hry.druh.nadpis` | text | nadpis |
| `stolove_hry.druh.polozka` | text | položka |
| `stolove_hry.email.vratena.predmet` | email_predmet | Vaša hra bola vrátená na dopracovanie |
| `stolove_hry.email.vratena.telo` | email_telo | Dobrý deň, {meno},  hra {hra} bola vrátená na dopracovanie.  Poznámka: {poznamka} |
| `stolove_hry.email.zverejnena.predmet` | email_predmet | Vaša hra je zverejnená |
| `stolove_hry.email.zverejnena.telo` | email_telo | Dobrý deň, {meno},  vaša hra {hra} bola schválená a je zverejnená. |
| `stolove_hry.hlavny_obrazok` | text | hlavný obrázok |
| `stolove_hry.hore` | text | Posunúť hore |
| `stolove_hry.hraci` | text | hráči |
| `stolove_hry.len_pre_mna` | text | Zverejniť len pre mňa |
| `stolove_hry.mam` | text | Mám |
| `stolove_hry.menu` | text | Hry |
| `stolove_hry.min` | text | min. |
| `stolove_hry.nahlad` | text | Takto sa to zapíše: |
| `stolove_hry.nahlad_stranky` | text | Náhľad stránky |
| `stolove_hry.najprv_ulozit` | text | Po uložení základných údajov pridáte obsah balenia, obrázky, odkazy a sekcie. |
| `stolove_hry.neulozene_auto` | text | Zatiaľ neuložené. |
| `stolove_hry.neuvedene` | text | neuvedené |
| `stolove_hry.nova_sekcia` | text | Nová sekcia: |
| `stolove_hry.obsah` | text | Obsah balenia |
| `stolove_hry.odoslat` | text | Odoslať na schválenie |
| `stolove_hry.parametre` | text | Parametre |
| `stolove_hry.patri_k` | text | Patrí k hre |
| `stolove_hry.pc` | text | Počítač |
| `stolove_hry.pole.adresa` | text | Adresa (https://… alebo /…) |
| `stolove_hry.pole.autori` | text | Autor |
| `stolove_hry.pole.czsk_stav` | text | České alebo slovenské vydanie |
| `stolove_hry.pole.druh` | text | Druh riadku |
| `stolove_hry.pole.druhy` | text | Druh hry |
| `stolove_hry.pole.hraci` | text | Počet hráčov |
| `stolove_hry.pole.hraci_do` | text | Hráči do |
| `stolove_hry.pole.hraci_od` | text | Hráči od |
| `stolove_hry.pole.jazyk` | text | Jazyk |
| `stolove_hry.pole.minuty` | text | Dĺžka hry |
| `stolove_hry.pole.minuty_do` | text | Minúty do |
| `stolove_hry.pole.minuty_od` | text | Minúty od |
| `stolove_hry.pole.nadpis` | text | Nadpis sekcie |
| `stolove_hry.pole.nahoda` | text | Náhoda |
| `stolove_hry.pole.nazov` | text | Názov hry |
| `stolove_hry.pole.nazov_rozsirenia` | text | Presný názov rozšírenia |
| `stolove_hry.pole.pocet` | text | Počet |
| `stolove_hry.pole.popis` | text | Popis hry |
| `stolove_hry.pole.rok_czsk` | text | Rok vydania (CZ/SK) |
| `stolove_hry.pole.rok_originalu` | text | Rok vydania (originál) |
| `stolove_hry.pole.rok_originalu_do` | text | Rok originálu do |
| `stolove_hry.pole.stlpce` | text | Počet stĺpcov |
| `stolove_hry.pole.text` | text | Text |
| `stolove_hry.pole.typ` | text | Typ |
| `stolove_hry.pole.uvod` | text | Úvodný text |
| `stolove_hry.pole.vek` | text | Odporúčaný vek |
| `stolove_hry.pole.vydavatelia` | text | Výrobca |
| `stolove_hry.poslana` | hlaska | Hra je poslaná na schválenie. |
| `stolove_hry.poznamka` | text | Poznámka pre autora |
| `stolove_hry.pridat` | text | Pridať hru |
| `stolove_hry.pridat_pod` | text | Pridať položku pod tento riadok: |
| `stolove_hry.pridat_polozku` | text | Pridať položku do sekcie |
| `stolove_hry.priloha.obrazok` | text | Obrázok |
| `stolove_hry.priloha.odkaz` | text | Odkazy |
| `stolove_hry.priloha.pocitacova` | text | Počítačová verzia |
| `stolove_hry.priloha.subor` | text | Na stiahnutie |
| `stolove_hry.priloha.video` | text | Videá |
| `stolove_hry.prilohy` | text | Obrázky a odkazy |
| `stolove_hry.prilohy_popis` | text | Obrázok sa zobrazí priamo na stránke len s adresou na tomto webe (začína znakom /). Iné adresy sa ukážu ako odkaz. |
| `stolove_hry.rozsirenia` | text | Rozšírenia |
| `stolove_hry.schvalit` | text | Schváliť |
| `stolove_hry.sekcie` | text | Sekcie |
| `stolove_hry.sekcie_popis` | text | Napríklad príprava hry, priebeh a koniec hry. |
| `stolove_hry.spat_koncept` | text | Vrátiť medzi rozpracované |
| `stolove_hry.stav.koncept` | text | rozpracovaná |
| `stolove_hry.stav.koncepty` | text | Moje rozpracované |
| `stolove_hry.stav.len_pre_mna` | text | len pre mňa |
| `stolove_hry.stav.navrh` | text | čaká na schválenie |
| `stolove_hry.stav.navrhy` | text | Na schválenie |
| `stolove_hry.stlpce_2` | text | dva stĺpce |
| `stolove_hry.stlpec_1` | text | jeden stĺpec |
| `stolove_hry.telefon` | text | Telefón |
| `stolove_hry.typ.doplnok` | text | Doplnok |
| `stolove_hry.typ.rozsirenie` | text | Rozšírenie |
| `stolove_hry.typ.samostatne` | text | Samostatné rozšírenie |
| `stolove_hry.typ.zakladna` | text | Základná hra |
| `stolove_hry.ulozene_auto` | text | Uložené automaticky o |
| `stolove_hry.upravit_riadky` | text | Rozdeliť a ukázať náhľad |
| `stolove_hry.viac_nez` | text | viac než (+) |
| `stolove_hry.vlozit` | text | Vložiť do hry |
| `stolove_hry.vlozit_popis` | text | Vložte skopírovaný text. Jeden riadok je jedna položka, číslo na začiatku je počet, dve medzery na začiatku zaradia riadok pod predošlý, dvojbodka na konci je nadpis a + znamená viac než. Nič sa neuloží, kým nestlačíte Vložiť do hry. |
| `stolove_hry.vlozit_zoznam` | text | Vložiť zoznam |
| `stolove_hry.vratena` | hlaska | Vaša hra {hra} bola vrátená na dopracovanie. |
| `stolove_hry.vratit` | text | Vrátiť autorovi |
| `stolove_hry.vsetky` | text | Všetky |
| `stolove_hry.zakladne` | text | Základné údaje |
| `stolove_hry.ziadne` | text | Zatiaľ tu nie je žiadna hra. |
| `stolove_hry.zmazana` | text | Hra je zmazaná. |
| `stolove_hry.zmazat` | text | Zmazať hru |
| `stolove_hry.zmazat_popis` | text | Hra sa zmaže natrvalo aj s obsahom balenia, sekciami a odkazmi. Potvrďte kódom z aplikácie. |
| `stolove_hry.zobrazit_stranku` | text | Stránka hry |
| `stolove_hry.zverejnena` | hlaska | Vaša hra {hra} je zverejnená. |
| `jadro.spat.krok_bublina` | text | Vrátite sa o jeden krok sprievodcu. |
| `jadro.spat.moduly` | text | Späť na správu modulov |
| `jadro.spat.moduly_bublina` | text | Vrátite sa na správu modulov. |
| `jadro.spat.pouzivatelia` | text | Späť na zoznam používateľov |
| `jadro.spat.pouzivatelia_bublina` | text | Vrátite sa na zoznam používateľov. |
| `jadro.spat.prihlasenie` | text | Späť na prihlásenie |
| `jadro.spat.prihlasenie_bublina` | text | Vrátite sa na prihlasovaciu stránku. |
| `jadro.spat.profil` | text | Späť na môj profil |
| `jadro.spat.profil_bublina` | text | Vrátite sa na stránku svojho profilu. |
| `jadro.spat.roly` | text | Späť na zoznam rolí |
| `jadro.spat.roly_bublina` | text | Vrátite sa na zoznam rolí. |
| `stolove_hry.pole.skupina` | text | Vlastný nadpis skupiny |
| `stolove_hry.skupina_popis` | text | Odkazy, videá a súbory s rovnakým nadpisom sa na stránke zobrazia spolu, napríklad Počítačové verzie. Bez nadpisu sa zaradia podľa druhu. |
| `stolove_hry.spat.hra` | text | Späť na stránku hry |
| `stolove_hry.spat.hra_bublina` | text | Vrátite sa na stránku tejto hry, ako ju vidia hráči. |
| `stolove_hry.spat.zoznam` | text | Späť na zoznam hier |
| `stolove_hry.spat.zoznam_bublina` | text | Vrátite sa na zoznam hier. |
| `stolove_hry.chyba_je_rozsirenie` | chyba | Hra je priradená k základnej hre. Ak má byť základná, najprv väzbu zmažte. |
| `stolove_hry.chyba_ma_rozsirenia` | chyba | Hra má priradené rozšírenia, preto musí ostať základnou hrou. |
| `stolove_hry.chyba_vazba` | chyba | Rozšírenie sa dá priradiť len k základnej hre a vyberá sa z už zapísaných hier. |
| `stolove_hry.chyba_vazba_uz` | chyba | Táto väzba už existuje. |
| `stolove_hry.chyba_zaklad` | chyba | Rozšírenie musí mať základnú hru. Pri zverejnení pre všetkých musí byť zverejnená aj základná hra. |
| `stolove_hry.komponent_popis` | text | Pri písaní názvu sa ponúknu už zapísané komponenty. Môžete vybrať existujúci alebo napísať nový. |
| `stolove_hry.otvorit_existujucu` | text | Otvoriť existujúcu hru |
| `stolove_hry.pole.zakladna` | text | Patrí k základnej hre |
| `stolove_hry.vyber_zakladnu` | text | nevybrané |
| `stolove_hry.zaklad_v_udajoch` | text | Základnú hru vyberiete hore v Základných údajoch. |
| `stolove_hry.zakladna_popis` | text | Rozšírenie sa dá odoslať alebo zverejniť len so základnou hrou. Vyberá sa z už zapísaných hier. |
| `stolove_hry.ponuka.existujuci` | text | vybrať existujúci komponent |
| `stolove_hry.ponuka.ostatne` | text | Ostatné komponenty |
| `stolove_hry.ponuka.tato` | text | Z tejto hry a jej rozšírení |
| `stolove_hry.zaznam.nadpis` | text | Kto a kedy |
| `stolove_hry.zaznam.schvalil` | text | Schválil |
| `stolove_hry.zaznam.upravil` | text | Naposledy upravil |
| `stolove_hry.zaznam.vytvoril` | text | Vytvoril |
| `stolove_hry.vlastnici` | text | Vlastník |
| `stolove_hry.vlastnici_hladat` | text | Hľadať meno |
| `stolove_hry.vlastnici_nikto` | text | Žiadne meno nevyhovuje |
| `stolove_hry.vlastnici_vsetci` | text | Len hry, ktoré majú všetci vybraní |
| `stolove_hry.len_moje` | text | Len moje hry |
| `stolove_hry.vybrat_zo_zapisanych` | text | vybrať zo zapísaných |
| `stolove_hry.pole.subor` | text | Nahrať súbor |
| `stolove_hry.subor_popis` | text | Obrázky a PDF najviac {velkost}. Súbor alebo adresa, stačí jedno. |
| `stolove_hry.chyba_subor` | text | Súbor sa nepodarilo uložiť. Povolené sú obrázky a PDF najviac {velkost}. |
| `stolove_hry.hladat_hru` | text | Hľadať hru alebo rozšírenie |
| `stolove_hry.filtre` | text | Filter |
| `stolove_hry.zrusit_filter` | text | Zrušiť filter |
| `stolove_hry.dalsie_typy` | text | Ďalšie typy ({pocet}) |
| `stolove_hry.polozky` | text | Čo zobraziť |
| `stolove_hry.polozky_zakladne` | text | Základné hry |
| `stolove_hry.polozky_vsetko` | text | Hry aj rozšírenia |
| `stolove_hry.dlzka_do` | text | najviac {minuty} min. |
| `stolove_hry.dlzka_nad` | text | viac ako {minuty} min. |
| `stolove_hry.k_hre` | text | k hre {hra} |
| `stolove_hry.najdene_rozsirenie` | text | rozšírenie: {nazvy} |
| `stolove_hry.najdene_pocet` | text | Počet: {pocet} |
| `stolove_hry.chyba_rozsah` | text | Hodnota „do“ musí byť rovnaká alebo väčšia ako „od“. |
| `stolove_hry.filter_hraci` | text | Hráčov od |
| `stolove_hry.hraci_jeden` | text | {pocet} hráč |
| `stolove_hry.hraci_male` | text | {pocet} hráči |
| `stolove_hry.hraci_vela` | text | {pocet} hráčov |
| `stolove_hry.s_rozsirenim` | text | s rozšírením: {nazvy} |
| `stolove_hry.filter_vek` | text | Vek |
| `stolove_hry.filter_vek_rokov` | text | {vek} rokov |
| `stolove_hry.vratit_zmeny` | text | Vrátiť zmeny |
| `stolove_hry.vratit_potvrdenie` | text | Vrátiť formulár do stavu, v akom bol po otvorení stránky? |
| `stolove_hry.filter_hraci_max` | text | Hráčov do |
| `stolove_hry.bez_obmedzenia` | text | bez obmedzenia |
| `stolove_hry.nastavenia` | text | Nastavenia hier |
| `stolove_hry.nastavenia_popis` | text | Ponuky hodnôt, z ktorých sa vyberá vo filtri a v editore hier. |
| `stolove_hry.viac_ako` | text | viac ako {pocet} |
| `stolove_hry.rozsah.filter_hraci_max` | text | Filter: najvyšší počet hráčov v ponuke |
| `stolove_hry.rozsah.filter_minuty` | text | Filter: dĺžky hry v minútach |
| `stolove_hry.rozsah.filter_vek` | text | Filter: vek najmladšieho hráča |
| `stolove_hry.rozsah.editor_hraci` | text | Editor: počty hráčov |
| `stolove_hry.rozsah.editor_minuty` | text | Editor: dĺžky v minútach |
| `stolove_hry.rozsah.editor_vek` | text | Editor: vek hráča od |
| `stolove_hry.rozsah.rok_od` | text | Editor: najstarší rok vydania |
| `stolove_hry.rozsah_chyba` | text | Zadajte čísla od {min} do {max}, viac čísel oddeľte čiarkou. |
| `stolove_hry.rozsah_povodne` | text | Pôvodná hodnota: {hodnota} |
| `stolove_hry.spat_na_zaklad` | text | Späť na hru {hra} |
| `stolove_hry.rozsirenie_hry` | text | Rozšírenie hry {hra} |
| `prihlasenie.zostat` | text | Zostať prihlásený |
| `prihlasenie.inde_nadpis` | text | Ste prihlásený aj inde |
| `prihlasenie.inde_ponechat` | text | Ponechať |
| `prihlasenie.inde_odhlasit` | text | Odhlásiť ostatné |
| `prihlasenie.zariadenia` | text | Prihlásené zariadenia |
| `prihlasenie.toto` | text | toto zariadenie |
| `prihlasenie.casy` | text | prihlásenie {od}, naposledy {naposledy} |
| `prihlasenie.trvale_stitok` | text | ostáva prihlásené |
| `prihlasenie.nezname` | text | Neznáme zariadenie |
| `prihlasenie.odhlasene` | text | Ostatné zariadenia sú odhlásené. |
| `stolove_hry.pocty` | text | Hry: {hry}, rozšírenia: {rozsirenia} |
| `stolove_hry.obrazok_vedla` | text | Obrázok vedľa textu |
| `stolove_hry.pouzite` | text | Použité: |
| `stolove_hry.zobrazit_hry` | text | Zobraziť hry |
| `stolove_hry.hladane` | text | Hľadané |
| `jadro.tlacidlo.otvorit` | text | Otvoriť |
| `stolove_hry.karta.rok` | text | rok |
| `stolove_hry.velkost_nahladov` | text | Veľkosť náhľadov |
| `stolove_hry.stlpce_jeden` | text | 1 stĺpec |
| `stolove_hry.stlpce_dva` | text | 2 stĺpce |
| `stolove_hry.rozsah.nahlady_velkost` | text | Predvolená veľkosť obrázkov na PC (1 malé, 2 stredné, 3 veľké) |
| `stolove_hry.rozsah.nahlady_stlpce` | text | Predvolený počet stĺpcov na telefóne (1 alebo 2) |
| `stolove_hry.zoradit` | text | Zoradiť |
| `stolove_hry.zorad.rok` | text | Rok vydania |
| `stolove_hry.zorad.vydavatel` | text | Vydavateľ |
| `stolove_hry.zorad.pridane` | text | Naposledy pridané |
| `stolove_hry.zorad.smer` | text | Opačné poradie |
| `stolove_hry.karta.rozsirenia` | text | na webe |
| `stolove_hry.karta.moje` | text | moje |
| `stolove_hry.karta.rozsirenia_na_webe` | text | Rozšírenia zapísané na webe |
| `stolove_hry.karta.rozsirenia_moje` | text | Rozšírenia v mojej zbierke |
