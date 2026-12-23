<?php
// Test SQL 014 (texty). Vsetko v transakcii (len DML, ziadne DDL), na konci ROLLBACK.
$e = [];
foreach (file('D:/.env/.env', FILE_IGNORE_NEW_LINES | FILE_SKIP_EMPTY_LINES) as $r) {
    if ($r[0] === '#' || !str_contains($r, '=')) continue;
    [$k, $v] = explode('=', $r, 2); $e[trim($k)] = trim($v, " \"'");
}
$p = new PDO("mysql:host={$e['DB_HOST']};port=" . ($e['DB_PORT'] ?? 3306) . ";dbname={$e['DB_NAME']};charset=utf8mb4", $e['DB_USER'], $e['DB_PASSWORD'], [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION]);
$ok = 0; $zle = 0;
function t(string $n, bool $v): void { global $ok, $zle; if ($v) { $ok++; } else { $zle++; echo "CHYBA: $n\n"; } }
function ch(PDO $p, string $sql): string { try { $s = $p->query($sql); if ($s) { $s->closeCursor(); } return ''; } catch (PDOException $x) { return $x->errorInfo[2] ?? $x->getMessage(); } }
function z(PDO $p, string $sql) { $s = $p->query($sql); $r = $s->fetchColumn(); $s->closeCursor(); return $r; }
function rows(PDO $p, string $sql): array { $s = $p->query($sql); $r = $s->fetchAll(PDO::FETCH_ASSOC); $s->closeCursor(); return $r; }
$hash = '$argon2id$v=19$m=19456,t=2,p=1$' . str_repeat('A', 60);
$krok = intdiv(time(), 30);
$stav = fn() => implode(',', [z($p, 'SELECT COUNT(*) FROM texty'), z($p, 'SELECT COUNT(*) FROM pouzivatelia'), z($p, 'SELECT COUNT(*) FROM audit_zmien'), z($p, 'SELECT COUNT(*) FROM komponenty'), z($p, 'SELECT COUNT(*) FROM prava'), z($p, 'SELECT COUNT(*) FROM pouzivatelia_prava')]);
$pred = $stav();

$p->beginTransaction();
try {
    $adm = (int)z($p, "SELECT pr.id_pouzivatelia FROM pouzivatelia_role pr JOIN role r ON r.id=pr.id_role AND r.kod='admin' ORDER BY pr.id_pouzivatelia LIMIT 1");
    $ids = [];
    foreach (['t014_bez', 't014_text', 't014_mail'] as $m) {
        $p->exec("INSERT INTO pouzivatelia (prihlasovacie_meno, email, email_overeny_o, heslo_hash) VALUES ('$m','$m@test.invalid',NOW(),'$hash')");
        $ids[$m] = (int)$p->lastInsertId();
    }
    $bez = $ids['t014_bez']; $tx = $ids['t014_text']; $ml = $ids['t014_mail'];
    $p->exec("INSERT INTO pouzivatelia_prava (id_pouzivatelia, id_prava, povolene) SELECT $tx, id, 1 FROM prava WHERE kod IN ('texty.vidi','texty.upravit')");
    $p->exec("INSERT INTO pouzivatelia_prava (id_pouzivatelia, id_prava, povolene) SELECT $ml, id, 1 FROM prava WHERE kod IN ('texty.vidi','texty.upravit_email')");
    $p->exec("UPDATE pouzivatelia SET dvojfaktor_zapnuty = 1, dvojfaktor_posledny_krok = NULL WHERE id IN ($adm, $ml)");

    // --- struktura a seed
    t('komponent texty a jadro existuju', (int)z($p, "SELECT COUNT(*) FROM komponenty WHERE kod IN ('texty','jadro')") === 2);
    t('3 prava texty.*', (int)z($p, "SELECT COUNT(*) FROM prava WHERE kod LIKE 'texty.%'") === 3);
    t('admin ma vsetky 3 prava', (int)z($p, "SELECT COUNT(*) FROM prava pr WHERE pr.kod LIKE 'texty.%' AND fn_ma_pravo($adm, pr.kod)=1") === 3);
    t('bezny pouzivatel nema ziadne', (int)z($p, "SELECT COUNT(*) FROM prava pr WHERE pr.kod LIKE 'texty.%' AND fn_ma_pravo($bez, pr.kod)=1") === 0);

    $kJ = (int)z($p, "SELECT id FROM komponenty WHERE kod='jadro'");
    $vloz = function (string $kluc, string $typ, string $text, ?string $par, int $max = 500) use ($p, $kJ): int {
        $pp = $par === null ? 'NULL' : $p->quote($par);
        $p->exec("INSERT INTO texty (id_komponenty, kluc, typ, text, predvoleny_text, parametre, max_dlzka) VALUES ($kJ, " . $p->quote($kluc) . ", '$typ', " . $p->quote($text) . ", " . $p->quote($text) . ", $pp, $max)");
        return (int)$p->lastInsertId();
    };
    $a  = $vloz('t014.stranka.nadpis', 'text', 'Vitajte', null);
    $b  = $vloz('t014.stranka.vitaj', 'hlaska', 'Ahoj {meno}, vasa rola je {rola}.', 'meno,rola');
    $m1 = $vloz('t014.email.predmet', 'email_predmet', 'Zmena roly', null);
    $m2 = $vloz('t014.email.telo', 'email_telo', "Dobry den {meno},\nvasa rola sa zmenila.", 'meno', 2000);
    $bb = $vloz('t014.stranka.heslo.napoveda', 'bublina', 'Aspon 14 znakov.', null, 300);
    $q = fn(string $s) => $p->quote($s);

    // --- CHECK a UNIQUE
    t('CHECK: zly kluc (velke pismena)', ch($p, "INSERT INTO texty (id_komponenty,kluc,typ,text,predvoleny_text) VALUES ($kJ,'ZLY.KLUC','text','a','a')") !== '');
    t('CHECK: text dlhsi ako max_dlzka', ch($p, "INSERT INTO texty (id_komponenty,kluc,typ,text,predvoleny_text,max_dlzka) VALUES ($kJ,'t014.dlhy','text','" . str_repeat('a', 11) . "','a',10)") !== '');
    t('UNIQUE kluc+jazyk', ch($p, "INSERT INTO texty (id_komponenty,kluc,typ,text,predvoleny_text) VALUES ($kJ,'t014.stranka.nadpis','text','b','b')") !== '');

    // --- nacitaj (verejne)
    $n = rows($p, "CALL sp_texty_nacitaj('sk','t014.stranka.')");
    t('nacitaj: 3 texty stranky, zoradene podla kluca', count($n) === 3 && $n[0]['kluc'] === 't014.stranka.heslo.napoveda' && $n[2]['kluc'] === 't014.stranka.vitaj');
    t('nacitaj: vracia len kluc, text, typ', array_keys($n[0]) === ['kluc', 'text', 'typ']);
    t('nacitaj: podciarkovnik v predpone nie je zastupny znak', count(rows($p, "CALL sp_texty_nacitaj('sk','t014_stranka.')")) === 0);
    t('nacitaj: zly jazyk', str_contains(ch($p, "CALL sp_texty_nacitaj('SK','t014.')"), 'NEPLATNA_HODNOTA'));
    t('nacitaj: zla predpona (% a NULL)', str_contains(ch($p, "CALL sp_texty_nacitaj('sk','t014%')"), 'NEPLATNA_HODNOTA') && str_contains(ch($p, "CALL sp_texty_nacitaj('sk',NULL)"), 'NEPLATNA_HODNOTA'));
    $p->exec("UPDATE texty SET aktivny=0 WHERE id=$a");
    t('nacitaj: neaktivny text sa nevracia', count(rows($p, "CALL sp_texty_nacitaj('sk','t014.stranka.nadpis')")) === 0);
    $p->exec("UPDATE texty SET aktivny=1 WHERE id=$a");

    // --- zoznam
    t('zoznam: bez prava zamietnuty + audit', str_contains(ch($p, "CALL sp_texty_zoznam($bez,NULL,NULL,NULL,0,1,100)"), 'PRISTUP_ZAMIETNUTY') && (int)z($p, "SELECT COUNT(*) FROM audit_zmien WHERE akcia='texty.zoznam' AND uspesne=0") >= 1);
    $zz = rows($p, "CALL sp_texty_zoznam($adm,NULL,NULL,'t014.',0,1,100)");
    t('zoznam: admin vidi 5, celkom 5', count($zz) === 5 && (int)$zz[0]['celkom'] === 5 && $zz[0]['komponent'] === 'jadro');
    t('zoznam: filter typ bublina', count(rows($p, "CALL sp_texty_zoznam($tx,NULL,'bublina','t014.',0,1,100)")) === 1);
    t('zoznam: nikto nema zmeneny text', count(rows($p, "CALL sp_texty_zoznam($adm,NULL,NULL,'t014.',1,1,100)")) === 0);
    t('zoznam: neplatny typ', str_contains(ch($p, "CALL sp_texty_zoznam($adm,NULL,'html',NULL,0,1,100)"), 'NEPLATNA_HODNOTA'));

    // --- uloz: prava
    t('uloz: bez prava zamietnuty', str_contains(ch($p, "CALL sp_texty_uloz($bez,$a," . $q('Ahoj') . ",1,NULL)"), 'PRISTUP_ZAMIETNUTY'));
    t('uloz: NULL konajuci zamietnuty', str_contains(ch($p, "CALL sp_texty_uloz(NULL,$a," . $q('Ahoj') . ",1,NULL)"), 'PRISTUP_ZAMIETNUTY'));
    t('uloz: neexistujuci text', str_contains(ch($p, "CALL sp_texty_uloz($tx,999999," . $q('Ahoj') . ",1,NULL)"), 'TEXT_NEEXISTUJE'));
    t('uloz: neexistujuci text bez prava = PRISTUP_ZAMIETNUTY (bez prezradenia)', str_contains(ch($p, "CALL sp_texty_uloz($bez,999999," . $q('Ahoj') . ",1,NULL)"), 'PRISTUP_ZAMIETNUTY'));
    t('uloz: e-mailovy text s pravom len upravit zamietnuty', str_contains(ch($p, "CALL sp_texty_uloz($tx,$m1," . $q('Nova zmena') . ",1,$krok)"), 'PRISTUP_ZAMIETNUTY'));
    t('uloz: bezny text s pravom len upravit_email zamietnuty', str_contains(ch($p, "CALL sp_texty_uloz($ml,$a," . $q('Ahoj') . ",1,NULL)"), 'PRISTUP_ZAMIETNUTY'));
    // --- uloz: validacia
    t('uloz: zla verzia', str_contains(ch($p, "CALL sp_texty_uloz($tx,$a," . $q('Ahoj') . ",9,NULL)"), 'KONFLIKT_ZMENY'));
    foreach ([
        'HTML znacka' => '<b>Ahoj</b>', 'spicata zatvorka' => 'a > b', 'prazdny text' => '', 'medzera na okraji' => ' Ahoj', 'riadiaci znak (tabulator)' => "Ahoj\tsvet",
        'novy riadok v bezne texte' => "Ahoj\nsvet", 'nad limit' => str_repeat('x', 501),
        'nepovoleny symbol' => 'Ahoj {meno}', 'neuzavreta zatvorka' => 'Ahoj {meno', 'zlozena zatvorka' => 'Ahoj }',
    ] as $nazov => $hod) {
        t("uloz: odmietnuty - $nazov", str_contains(ch($p, "CALL sp_texty_uloz($tx,$a," . $q($hod) . ",1,NULL)"), 'NEPLATNA_HODNOTA'));
    }
    t('uloz: NULL hodnota', str_contains(ch($p, "CALL sp_texty_uloz($tx,$a,NULL,1,NULL)"), 'NEPLATNA_HODNOTA'));
    t('uloz: povoleny symbol a pridany do hlasky', ch($p, "CALL sp_texty_uloz($tx,$b," . $q('Dobry den {meno}, rola: {rola}.') . ",1,NULL)") === '');
    t('uloz: nepovoleny symbol v hlaske', str_contains(ch($p, "CALL sp_texty_uloz($tx,$b," . $q('Ahoj {heslo}') . ",2,NULL)"), 'NEPLATNA_HODNOTA'));
    t('uloz: symbol v texte bez parametrov', str_contains(ch($p, "CALL sp_texty_uloz($tx,$a," . $q('Ahoj {meno}') . ",1,NULL)"), 'NEPLATNA_HODNOTA'));

    // --- uloz: uspech, verzia, audit, bez zmeny
    $audPred = (int)z($p, "SELECT COUNT(*) FROM audit_zmien WHERE akcia='texty.uloz' AND uspesne=1");
    t('uloz: uspesna zmena bezneho textu', ch($p, "CALL sp_texty_uloz($tx,$a," . $q('Vitajte na webe') . ",1,NULL)") === '');
    $r = rows($p, "SELECT text, predvoleny_text, verzia, id_pouzivatelia_zmenil FROM texty WHERE id=$a")[0];
    t('uloz: text zmeneny, predvoleny ostal, verzia 2, zmenil tx', $r['text'] === 'Vitajte na webe' && $r['predvoleny_text'] === 'Vitajte' && (int)$r['verzia'] === 2 && (int)$r['id_pouzivatelia_zmenil'] === $tx);
    t('uloz: audit bez obsahu textu', (int)z($p, "SELECT COUNT(*) FROM audit_zmien WHERE akcia='texty.uloz' AND uspesne=1 AND zmeny='t014.stranka.nadpis: verzia 1 -> 2' AND zmeny NOT LIKE '%Vitajte%'") === 1);
    t('uloz: rovnaka hodnota = bez zmeny a bez auditu', ch($p, "CALL sp_texty_uloz($tx,$a," . $q('Vitajte na webe') . ",2,NULL)") === ''
        && (int)z($p, "SELECT verzia FROM texty WHERE id=$a") === 2 && (int)z($p, "SELECT COUNT(*) FROM audit_zmien WHERE akcia='texty.uloz' AND uspesne=1") === $audPred + 1);
    t('uloz: zastarana verzia po zmene', str_contains(ch($p, "CALL sp_texty_uloz($tx,$a," . $q('Ine') . ",1,NULL)"), 'KONFLIKT_ZMENY'));
    t('nacitaj vrati novy text', rows($p, "CALL sp_texty_nacitaj('sk','t014.stranka.nadpis')")[0]['text'] === 'Vitajte na webe');
    t('zoznam: zmeneny text sa objavi vo filtri', count(rows($p, "CALL sp_texty_zoznam($adm,NULL,NULL,'t014.',1,1,100)")) === 2);

    // --- e-mailove texty a 2FA
    t('email: bez 2FA u konajuceho = DVOJFAKTOR_POTREBNY', (function () use ($p, $ml, $m1, $q, $krok) {
        $p->exec("UPDATE pouzivatelia SET dvojfaktor_zapnuty = 0 WHERE id = $ml");
        $r = ch($p, "CALL sp_texty_uloz($ml,$m1," . $q('Nova zmena') . ",1,$krok)");
        $p->exec("UPDATE pouzivatelia SET dvojfaktor_zapnuty = 1 WHERE id = $ml");
        return str_contains($r, 'DVOJFAKTOR_POTREBNY');
    })());
    t('email: bez kodu = OVERENIE_2FA', str_contains(ch($p, "CALL sp_texty_uloz($ml,$m1," . $q('Nova zmena') . ",1,NULL)"), 'OVERENIE_2FA'));
    t('email: stary krok = OVERENIE_2FA', str_contains(ch($p, "CALL sp_texty_uloz($ml,$m1," . $q('Nova zmena') . ",1," . ($krok - 5) . ")"), 'OVERENIE_2FA'));
    t('email: neplatna hodnota sa overi pred spotrebou kodu', str_contains(ch($p, "CALL sp_texty_uloz($ml,$m1," . $q('<b>x</b>') . ",1,$krok)"), 'NEPLATNA_HODNOTA')
        && z($p, "SELECT dvojfaktor_posledny_krok FROM pouzivatelia WHERE id=$ml") === null);
    t('email: zmena predmetu s cerstvym kodom', ch($p, "CALL sp_texty_uloz($ml,$m1," . $q('Zmena vasej roly') . ",1,$krok)") === '');
    t('email: kod sa ulozil (opakovanie nefunguje)', (int)z($p, "SELECT dvojfaktor_posledny_krok FROM pouzivatelia WHERE id=$ml") === $krok
        && str_contains(ch($p, "CALL sp_texty_uloz($ml,$m1," . $q('Dalsia zmena') . ",2,$krok)"), 'OVERENIE_2FA'));
    t('email: telo s novym riadkom a symbolom prejde (admin s 2FA)', ch($p, "CALL sp_texty_uloz($adm,$m2," . $q("Dobry den {meno},\nzmena roly bola vykonana.") . ",1,$krok)") === ''
        && str_contains((string)z($p, "SELECT text FROM texty WHERE id=$m2"), "\n"));

    // --- obnovenie predvoleneho
    t('obnov: bez prava zamietnute', str_contains(ch($p, "CALL sp_texty_obnov_predvoleny($bez,$a,2,NULL)"), 'PRISTUP_ZAMIETNUTY'));
    t('obnov: zla verzia', str_contains(ch($p, "CALL sp_texty_obnov_predvoleny($tx,$a,1,NULL)"), 'KONFLIKT_ZMENY'));
    t('obnov: neexistujuci', str_contains(ch($p, "CALL sp_texty_obnov_predvoleny($tx,999999,1,NULL)"), 'TEXT_NEEXISTUJE'));
    t('obnov: bezny text', ch($p, "CALL sp_texty_obnov_predvoleny($tx,$a,2,NULL)") === '' && z($p, "SELECT text FROM texty WHERE id=$a") === 'Vitajte' && (int)z($p, "SELECT verzia FROM texty WHERE id=$a") === 3);
    t('obnov: uz predvoleny = bez zmeny', ch($p, "CALL sp_texty_obnov_predvoleny($tx,$a,3,NULL)") === '' && (int)z($p, "SELECT verzia FROM texty WHERE id=$a") === 3);
    t('obnov: audit', (int)z($p, "SELECT COUNT(*) FROM audit_zmien WHERE akcia='texty.obnov' AND uspesne=1 AND zmeny='t014.stranka.nadpis: verzia 2 -> 3'") === 1);
    t('obnov: e-mailovy text bez kodu = OVERENIE_2FA', str_contains(ch($p, "CALL sp_texty_obnov_predvoleny($ml,$m1,2,NULL)"), 'OVERENIE_2FA'));
    t('obnov: e-mailovy text s tx (len upravit) zamietnuty', str_contains(ch($p, "CALL sp_texty_obnov_predvoleny($tx,$m1,2,$krok)"), 'PRISTUP_ZAMIETNUTY'));

    // --- fn_texty_symboly_ok priamo
    t('fn symboly: bez symbolov', (int)z($p, "SELECT fn_texty_symboly_ok('Ahoj svet', NULL)") === 1);
    t('fn symboly: jeden povoleny', (int)z($p, "SELECT fn_texty_symboly_ok('Ahoj {meno}', 'meno,rola')") === 1);
    t('fn symboly: opakovany povoleny', (int)z($p, "SELECT fn_texty_symboly_ok('{meno} {meno}', 'meno')") === 1);
    t('fn symboly: cast nazvu nie je povolena (men vs meno)', (int)z($p, "SELECT fn_texty_symboly_ok('{men}', 'meno')") === 0);
    t('fn symboly: velke pismena v symbole', (int)z($p, "SELECT fn_texty_symboly_ok('{Meno}', 'meno')") === 0);
    t('fn symboly: vnorene {{meno}}', (int)z($p, "SELECT fn_texty_symboly_ok('{{meno}}', 'meno')") === 0);
} catch (Throwable $x) {
    echo "VYNIMKA: " . $x->getMessage() . "\n"; $zle++;
}
$p->rollBack();
$po = $stav();
t("po ROLLBACK je stav ako pred ($pred)", $po === $pred);
echo "Po ROLLBACK: $po\n";
echo "Vysledok: $ok OK, $zle chyb\n";
exit($zle > 0 ? 1 : 0);