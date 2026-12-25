<?php
// Modul Stolove hry: prava a procedury. Bezi v transakcii s ROLLBACK.
require __DIR__ . '/spolocne.php';

$pocetHier = (int)z('SELECT COUNT(*) FROM stolove_hry');
$p->beginTransaction();
function uzivatel(string $meno, string $rola, int $dvafa = 0): int {
    global $p, $hash;
    $p->exec("INSERT INTO pouzivatelia (prihlasovacie_meno, email, email_overeny_o, heslo_hash, dvojfaktor_zapnuty) VALUES ('$meno', '$meno@test.invalid', NOW(), '$hash', $dvafa)");
    $id = (int)$p->lastInsertId();
    $p->exec("INSERT INTO pouzivatelia_role (id_pouzivatelia, id_role) SELECT $id, id FROM role WHERE kod = '$rola'");
    return $id;
}
function uloz(int $kto, ?int $hra, array $data, int $verzia = 0): string {
    global $p;
    return ch('CALL sp_stolove_hry_uloz(' . $kto . ',' . ($hra ?? 'NULL') . ',' . $p->quote(json_encode($data, JSON_UNESCAPED_UNICODE)) . ",$verzia,@id)");
}
$a = uzivatel('t_sh_admin', 'admin', 1);
$b = uzivatel('t_sh_bezny', 'pouzivatel');
$n = uzivatel('t_sh_navrh', 'pouzivatel');
$p->exec("INSERT INTO pouzivatelia_prava (id_pouzivatelia, id_prava, povolene) SELECT $n, id, 1 FROM prava WHERE kod = 'stolove_hry.navrhnut'");

t('modul premenovany, prava maju predponu', (int)z("SELECT COUNT(*) FROM prava p JOIN komponenty k ON k.id = p.id_komponenty WHERE k.kod = 'stolove_hry' AND p.kod LIKE 'stolove\\_hry.%'") === 7);
t('admin ma vsetky prava modulu', pravo($a, 'stolove_hry.zmazat') + pravo($a, 'stolove_hry.upravit') + pravo($a, 'stolove_hry.schvalit') === 3);
t('bezny len zobrazit', pravo($b, 'stolove_hry.zobrazit') === 1 && pravo($b, 'stolove_hry.upravit') + pravo($b, 'stolove_hry.navrhnut') === 0);
t('25 druhov', (int)z('SELECT COUNT(*) FROM stolove_hry_druhy') === 25);

t('bezny neprida hru', uloz($b, null, ['nazov' => 'T Duna']) === 'PRISTUP_ZAMIETNUTY');
t('admin prida hru', uloz($a, null, ['nazov' => 'T Duna', 'typ' => 1, 'rok_originalu' => 2019, 'czsk_stav' => 'vydane', 'rok_czsk' => 2020, 'hraci_od' => 1, 'hraci_do' => 4, 'minuty_od' => 60, 'minuty_do' => 120, 'vek_od' => 14, 'nahoda' => 2, 'popis' => 'Popis', 'druhy' => [1, 18], 'autori' => ['T Autor A', 'T Autor B'], 'vydavatelia' => ['T Vydavatel']]) === '');
$h = (int)z('SELECT @id');
t('druhy, autori, vydavatel ulozeni', (int)z("SELECT (SELECT COUNT(*) FROM stolove_hry_hry_druhy WHERE id_stolove_hry=$h)*100+(SELECT COUNT(*) FROM stolove_hry_hry_autori WHERE id_stolove_hry=$h)*10+(SELECT COUNT(*) FROM stolove_hry_hry_vydavatelia WHERE id_stolove_hry=$h)") === 221);
t('rovnaky nazov odmietnuty', uloz($a, null, ['nazov' => 'T Duna']) === 'NAZOV_OBSADENY');
t('zly rozsah hracov', uloz($a, null, ['nazov' => 'T Zla', 'hraci_od' => 5, 'hraci_do' => 2]) === 'CHYBA_ROZSAH');
t('neplatny druh', uloz($a, null, ['nazov' => 'T Zla2', 'druhy' => [9999]]) === 'NEPLATNA_HODNOTA');
t('neplatne cislo', uloz($a, null, ['nazov' => 'T Zla3', 'rok_originalu' => 'abc']) === 'NEPLATNA_HODNOTA');
t('stara verzia', uloz($a, $h, ['nazov' => 'T Duna'], 99) === 'KONFLIKT_ZMENY');

t('nova hra je koncept', (int)z("SELECT stav FROM stolove_hry WHERE id=$h") === 0);
t('navrh bezny nevidi', ch("CALL sp_stolove_hry_nacitaj($b,$h)") === 'HRA_NEEXISTUJE');
t('navrhovatel prida navrh', uloz($n, null, ['nazov' => 'T Navrh']) === '');
$h2 = (int)z('SELECT @id');
t('navrhovatel upravi svoj navrh', uloz($n, $h2, ['nazov' => 'T Navrh 2'], 1) === '');
t('navrhovatel neupravi cudziu', uloz($n, $h, ['nazov' => 'T X'], 1) === 'PRISTUP_ZAMIETNUTY');
t('cudzi koncept na schvalenie nie', ch("CALL sp_stolove_hry_stav($b,$h2,1,NULL)") === 'PRISTUP_ZAMIETNUTY');
t('autor odosle koncept', ch("CALL sp_stolove_hry_stav($n,$h2,1,NULL)") === '');
t('navrhovatel neschvali', ch("CALL sp_stolove_hry_stav($n,$h2,2,NULL)") === 'PRISTUP_ZAMIETNUTY');
t('admin schvali', ch("CALL sp_stolove_hry_stav($a,$h,2,NULL)") === '' && ch("CALL sp_stolove_hry_stav($a,$h2,2,NULL)") === '');
t('schvalenu uz autor neupravi', uloz($n, $h2, ['nazov' => 'T Navrh 3'], 4) === 'PRISTUP_ZAMIETNUTY');
t('bezny schvalenu vidi', ch("CALL sp_stolove_hry_nacitaj($b,$h)") === '');
t('autor ma oznamenie o zverejneni', count(rows("CALL sp_stolove_hry_oznamenia($n)")) === 1 && ch("CALL sp_stolove_hry_precitane($n,$h2)") === '' && count(rows("CALL sp_stolove_hry_oznamenia($n)")) === 0);
t('vratenie s poznamkou', ch("CALL sp_stolove_hry_stav($a,$h2,0,'doplnit')") === '' && z("SELECT CONCAT(stav,oznamenie,schvalenie_poznamka) FROM stolove_hry WHERE id=$h2") === '02doplnit');
t('cudzi koncept nevidi ani spravca', ch("CALL sp_stolove_hry_nacitaj($a,$h2)") === 'HRA_NEEXISTUJE');
t('len pre mna: autor zverejni', ch("CALL sp_stolove_hry_stav($n,$h2,3,NULL)") === '' && ch("CALL sp_stolove_hry_nacitaj($n,$h2)") === '' && uloz($n, $h2, ['nazov' => 'T Navrh 2'], (int)z("SELECT verzia FROM stolove_hry WHERE id=$h2")) === '');
t('len pre mna: nik iny nevidi', ch("CALL sp_stolove_hry_nacitaj($a,$h2)") === 'HRA_NEEXISTUJE' && ch("CALL sp_stolove_hry_nacitaj($b,$h2)") === 'HRA_NEEXISTUJE' && count(rows("CALL sp_stolove_hry_zoznam($a,'T Navrh',NULL,NULL,'',1,20,NULL,0,NULL,NULL,NULL,3,0,NULL,0,NULL,0)")) === 0);
t('len pre mna: odoslanie a schvalenie', ch("CALL sp_stolove_hry_stav($n,$h2,1,NULL)") === '' && ch("CALL sp_stolove_hry_stav($a,$h2,2,NULL)") === '');
t('zverejnenu autor nestiahne', ch("CALL sp_stolove_hry_stav($n,$h2,3,NULL)") === 'PRISTUP_ZAMIETNUTY');
t('zapamata kto a kedy schvalil', (int)z("SELECT id_pouzivatelia_schvalil FROM stolove_hry WHERE id=$h") === $a && z("SELECT schvalene FROM stolove_hry WHERE id=$h") !== null);
t('meno schvalovatela vidi len opravneny', rows("CALL sp_stolove_hry_nacitaj($a,$h)")[0]['schvalil'] === 't_sh_admin' && rows("CALL sp_stolove_hry_nacitaj($b,$h)")[0]['schvalil'] === null);
t('mam/chcem', ch("CALL sp_stolove_hry_mam_chcem($b,$h,1,0)") === '' && ch("CALL sp_stolove_hry_mam_chcem($b,$h,0,1)") === ''
    && z("SELECT CONCAT(mam,chcem) FROM stolove_hry_pouzivatelia WHERE id_stolove_hry=$h AND id_pouzivatelia=$b") === '01');
$r = rows("CALL sp_stolove_hry_zoznam($b,'T ',NULL,3,'chcem',1,20,NULL,0,NULL,NULL,NULL,3,0,NULL,0,NULL,0)");
t('zoznam s filtrom', count($r) === 1 && $r[0]['nazov'] === 'T Duna' && (int)$r[0]['celkom'] === 1);

t('komponent', ch("CALL sp_stolove_hry_komponent_uloz($a,$h,NULL,NULL,'nadpis','Modul',NULL,0)") === '');
$k = (int)z("SELECT id FROM stolove_hry_komponenty WHERE id_stolove_hry=$h");
t('komponent bezny nie', ch("CALL sp_stolove_hry_komponent_uloz($b,$h,NULL,NULL,'polozka','x',1,0)") === 'PRISTUP_ZAMIETNUTY');
t('hromadne vlozenie', ch("CALL sp_stolove_hry_komponenty_vloz($a,$h," . $p->quote(json_encode([['nazov' => 'kariet', 'pocet' => 152], ['nazov' => 'zraneni', 'pocet' => 24, 'uroven' => 1], ['nazov' => 'zetonov', 'pocet' => 70, 'viac' => 1]])) . ')') === '');
t('podriadeny ma nadradeneho', (int)z("SELECT COUNT(*) FROM stolove_hry_komponenty c JOIN stolove_hry_komponenty n ON n.id=c.id_stolove_hry_komponenty WHERE c.nazov='zraneni' AND n.nazov='kariet'") === 1);
t('neplatny riadok nevlozi nic', ch("CALL sp_stolove_hry_komponenty_vloz($a,$h,'[{\"nazov\":\"\"}]')") === 'NEPLATNA_HODNOTA');
$z = (int)z("SELECT id FROM stolove_hry_komponenty WHERE nazov='zetonov'");
t('posun hore', ch("CALL sp_stolove_hry_posun($a,$h,'komponenty',$z,-1)") === '' && z("SELECT GROUP_CONCAT(nazov ORDER BY poradie SEPARATOR ',') FROM stolove_hry_komponenty WHERE id_stolove_hry=$h AND id_stolove_hry_komponenty IS NULL") === 'Modul,zetonov,kariet');
$kk = (int)z("SELECT id FROM stolove_hry_komponenty WHERE nazov='kariet'");
t('zmazat nadradeny, deti ostanu', ch("CALL sp_stolove_hry_cast_zmaz($a,$h,'komponenty',$kk,0)") === '' && (int)z("SELECT COUNT(*) FROM stolove_hry_komponenty WHERE nazov='zraneni' AND id_stolove_hry_komponenty IS NULL") === 1);

t('priloha', ch("CALL sp_stolove_hry_priloha_uloz($a,$h,NULL,'obrazok','Krabica','/STOLOVE_HRY/a.jpg','',1,NULL)") === '');
$pr = (int)z('SELECT MAX(id) FROM stolove_hry_prilohy');
t('javascript adresa odmietnuta', ch("CALL sp_stolove_hry_priloha_uloz($a,$h,NULL,'odkaz','x','javascript:alert(1)','',0,NULL)") === 'NEPLATNA_HODNOTA');
t('adresa bez protokolu odmietnuta', ch("CALL sp_stolove_hry_priloha_uloz($a,$h,NULL,'odkaz','x','//zle.example','',0,NULL)") === 'NEPLATNA_HODNOTA');
t('nadpis skupiny odkazov', ch("CALL sp_stolove_hry_priloha_uloz($a,$h,NULL,'pocitacova','Online','https://example.com','',0,'Počítačové verzie')") === '' && z("SELECT skupina FROM stolove_hry_prilohy WHERE nazov='Online'") === 'Počítačové verzie');
t('sekcia a polozka', ch("CALL sp_stolove_hry_sekcia_uloz($a,$h,NULL,'Priprava','uvod',2,1)") === '');
$s = (int)z('SELECT MAX(id) FROM stolove_hry_sekcie');
t('polozka s obrazkom', ch("CALL sp_stolove_hry_polozka_uloz($a,$h,NULL,$s,'Krok','text',$pr)") === '' && ch("CALL sp_stolove_hry_polozka_uloz($a,$h,NULL,$s,'','',NULL)") === 'NEPLATNA_HODNOTA');
t('sekcia cudzej hry nie', ch("CALL sp_stolove_hry_polozka_uloz($a,$h2,NULL,$s,'x','',NULL)") === 'NEPLATNA_HODNOTA');
t('moje koncepty', uloz($n, null, ['nazov' => 'T Koncept']) === '' && count(rows("CALL sp_stolove_hry_zoznam($n,'',NULL,NULL,'koncepty',1,20,NULL,0,NULL,NULL,NULL,3,0,NULL,0,NULL,0)")) === 1 && count(rows("CALL sp_stolove_hry_zoznam($b,'T Koncept',NULL,NULL,'',1,20,NULL,0,NULL,NULL,NULL,3,0,NULL,0,NULL,0)")) === 0);
// chybné volanie sa v aplikácii vracia celé späť (transakcia), tu to robí bod obnovy
function vratene(string $sql): string { global $p; $p->exec('SAVEPOINT v'); $r = ch($sql); if ($r !== '') { $p->exec('ROLLBACK TO SAVEPOINT v'); } return $r; }
t('rozsirenie bez zakladu sa neodosle', uloz($a, null, ['nazov' => 'T Roz', 'typ' => 2]) === '' && vratene("CALL sp_stolove_hry_stav($a," . ($r2 = (int)z('SELECT @id')) . ",1,NULL)") === 'CHYBA_ZAKLAD');
t('zaklad z existujucich', uloz($a, $r2, ['nazov' => 'T Roz', 'typ' => 2, 'zakladna' => $h], 1) === '' && ch("CALL sp_stolove_hry_stav($a,$r2,2,NULL)") === '');
t('zaklad nemoze byt rozsirenie', uloz($a, null, ['nazov' => 'T Roz2', 'typ' => 2, 'zakladna' => $r2]) === 'CHYBA_VAZBA');
t('vazba: uz existuje / neexistujuca / nie zakladna', ch("CALL sp_stolove_hry_vazba_pridaj($a,$h,'T Roz')") === 'VAZBA_UZ_JE' && ch("CALL sp_stolove_hry_vazba_pridaj($a,$h,'nic take')") === 'HRA_NEEXISTUJE' && ch("CALL sp_stolove_hry_vazba_pridaj($a,$r2,'T Duna')") === 'CHYBA_VAZBA');
$v2 = (int)z("SELECT id FROM stolove_hry_vazby WHERE id_stolove_hry_rozsirenie=$r2");
t('posledny zaklad zverejneneho rozsirenia sa nezmaze', vratene("CALL sp_stolove_hry_cast_zmaz($a,$r2,'vazby',$v2,0)") === 'CHYBA_ZAKLAD');
t('hra s rozsirenim ostava zakladna', uloz($a, $h, ['nazov' => 'T Duna', 'typ' => 2], (int)z("SELECT verzia FROM stolove_hry WHERE id=$h")) === 'MA_ROZSIRENIA');
t('duplicita bez ohladu na velkost, diakritiku a medzery', uloz($a, null, ['nazov' => 't  DÚNA']) === 'NAZOV_OBSADENY' && uloz($a, null, ['nazov' => 'TDuna']) === 'NAZOV_OBSADENY');
t('existujucu ukaze len komu patri', count(rows("CALL sp_stolove_hry_podla_nazvu($a,'t duna')")) === 1 && count(rows("CALL sp_stolove_hry_podla_nazvu($a,'T Koncept')")) === 0);
t('ponuka zakladov', count(rows("CALL sp_stolove_hry_nazvy($a,'zaklady')")) >= 1);
ch("CALL sp_stolove_hry_komponent_uloz($a,$r2,NULL,NULL,'polozka','zz z rozsirenia',1,0)");
$po = rows("CALL sp_stolove_hry_komponenty_ponuka($a,$r2)");
t('ponuka komponentov: rodina hry najprv', (int)$po[0]['z_rodiny'] === 1 && in_array('zz z rozsirenia', array_column($po, 'nazov'), true) && in_array('zraneni', array_column($po, 'nazov'), true));
// filter podľa vlastníkov
ch("CALL sp_stolove_hry_mam_chcem($b,$h,1,0)"); ch("CALL sp_stolove_hry_mam_chcem($n,$h,1,0)"); ch("CALL sp_stolove_hry_mam_chcem($n,$h2,1,0)");
$vl = fn(string $ids, int $vsetci): array => array_column(rows("CALL sp_stolove_hry_zoznam($a,'T ',NULL,NULL,'',1,20,'$ids',$vsetci,NULL,NULL,NULL,3,0,NULL,0,NULL,0)"), 'nazov');
t('ponuka vlastnikov: len ti co hru maju', array_column(rows("CALL sp_stolove_hry_vlastnici($a)"), 'meno') === ['t_sh_bezny', 't_sh_navrh']);
t('vlastnik: aspon jeden z vybranych', $vl("[$b,$n]", 0) === ['T Duna', 'T Navrh 2'] && $vl("[$b]", 0) === ['T Duna']);
t('vlastnik: vsetci vybrani', $vl("[$b,$n]", 1) === ['T Duna']);
$moj = fn(string $ids): string => ch("CALL sp_stolove_hry_zoznam($b,'',NULL,NULL,'',1,20,'$ids',0,NULL,NULL,NULL,3,0,NULL,0,NULL,0)");
t('bez prava: svoje hry ano, cudzie nie', $moj("[$b]") === '' && $moj("[$n]") === 'PRISTUP_ZAMIETNUTY' && $moj("[$b,$n]") === 'PRISTUP_ZAMIETNUTY');
t('bez prava: mena vlastnikov nedostane', ch("CALL sp_stolove_hry_vlastnici($b)") === 'PRISTUP_ZAMIETNUTY');
t('vlastnik: nikto taky', $vl("[$a]", 0) === []);
foreach (['komponenty', 'sekcie', 'polozky', 'prilohy', 'vazby', 'druhy'] as $cast) {
    t("casti $cast", ch("CALL sp_stolove_hry_casti($b,$h,'$cast')") === '');
}
t('zmazat bez prava', ch("CALL sp_stolove_hry_zmaz($b,$h,$krok)") === 'PRISTUP_ZAMIETNUTY');
t('zmazat s kodom', ch('CALL sp_stolove_hry_zmaz(' . $a . ',' . $h . ',' . K($a) . ')') === '' && (int)z("SELECT COUNT(*) FROM stolove_hry_komponenty WHERE id_stolove_hry=$h") === 0);
$p->exec("UPDATE komponenty SET aktivny = 0 WHERE kod = 'stolove_hry'");
t('vypnuty modul nic nedovoli', pravo($a, 'stolove_hry.zobrazit') === 0);
$p->rollBack();
t('po ROLLBACK nic neostalo', (int)z('SELECT COUNT(*) FROM stolove_hry') === $pocetHier && (int)z("SELECT COUNT(*) FROM pouzivatelia WHERE prihlasovacie_meno LIKE 't\\_sh\\_%'") === 0);
echo "Vysledok: $ok OK, $zle chyb\n";
