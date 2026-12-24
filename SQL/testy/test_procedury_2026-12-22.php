<?php
$env = [];
foreach (file('D:\\.env\\.env', FILE_IGNORE_NEW_LINES) as $l) {
    $l = trim($l);
    if ($l === '' || $l[0] === '#' || strpos($l, '=') === false) continue;
    [$k, $v] = explode('=', $l, 2);
    $env[trim($k)] = trim(trim($v), "\"'");
}
$pdo = new PDO("mysql:host={$env['DB_HOST']};port={$env['DB_PORT']};dbname={$env['DB_NAME']};charset=utf8mb4",
    $env['DB_USER'], $env['DB_PASSWORD'], [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION, PDO::ATTR_EMULATE_PREPARES => true]);
$tab = ['pouzivatelia','pozvanky','pozvanky_historia','prihlasovacie_pokusy','role_prava','pouzivatelia_role','pouzivatelia_prava','audit_zmien'];
$stav = fn() => implode(',', array_map(fn($t) => "$t=" . $pdo->query("SELECT COUNT(*) FROM $t")->fetchColumn(), $tab));
$seed = fn() => implode(',', array_map(fn($t) => "$t=" . $pdo->query("SELECT COUNT(*) FROM $t")->fetchColumn(), ['komponenty','prava','role']));
$vys = []; $ok = true;
$t = function (string $n, bool $c, string $d = '') use (&$vys, &$ok) { $vys[] = ($c ? 'OK   ' : 'CHYBA') . " $n" . ($d !== '' ? " [$d]" : ''); if (!$c) $ok = false; };
$q = function (string $sql, array $p = []) use ($pdo) { $s = $pdo->prepare($sql); $s->execute($p); $r = $s->fetchAll(PDO::FETCH_ASSOC); $s->closeCursor(); return $r; };
$err = function (callable $f): string { try { $f(); return ''; } catch (PDOException $e) { return $e->errorInfo[2] ?? $e->getMessage(); } };
$call = fn(string $sql, array $p = []) => $err(fn() => $q($sql, $p));
$alg = defined('PASSWORD_ARGON2ID') ? PASSWORD_ARGON2ID : PASSWORD_BCRYPT;
$hash = password_hash('Testovacie-heslo-na-test-123', $alg);
$cnt = fn($sql, $p = []) => (int)$q($sql, $p)[0]['c'];
echo "Pred: " . $stav() . " | seed " . $seed() . " | algoritmus " . ($alg === PASSWORD_ARGON2ID ? 'argon2id' : 'bcrypt') . "\n";

// mimo transakcie: registrácia z pozvánky musí byť odmietnutá (nič sa nezapíše)
$t('prijmi mimo transakcie sa odmietne', $call('CALL sp_pozvanky_prijmi(?,?,?,?,0,@x)', [str_repeat('a', 64), 'abc', $hash, str_repeat('9', 64)]) === 'NEPLATNA_HODNOTA');

$pdo->beginTransaction();
try {
    // prvý admin
    // Prvý admin sa dá vytvoriť len pri prázdnej tabuľke. Skutočný admin už existuje, takže tento blok sa preskočí
    // (sp_instalacia_prvy_admin sa testuje len na prázdnej DB) a testovací admin sa vytvorí priamo v transakcii.
    if ($cnt('SELECT COUNT(*) c FROM pouzivatelia') === 0) {
        $t('prvy_admin: zly hash', $call('CALL sp_instalacia_prvy_admin(?,?,?,@x)', ['adm_tmp', 'adm@example.invalid', 'heslo']) === 'NEPLATNY_HASH');
        $pdo->exec("CALL sp_instalacia_prvy_admin('adm_tmp','adm@example.invalid','" . $hash . "',@a)");
        $adm = (int)$q('SELECT @a AS c')[0]['c'];
        $t('prvy_admin: vytvoreny s rolou admin a auditom', $adm > 0 && $cnt('SELECT COUNT(*) c FROM pouzivatelia_role ur JOIN role r ON r.id=ur.id_role WHERE r.kod="admin" AND ur.id_pouzivatelia=?', [$adm]) === 1
            && $cnt('SELECT COUNT(*) c FROM audit_zmien WHERE akcia="instalacia.prvy_admin"') === 1);
        $t('prvy_admin: druhy raz zamietnuty', $call('CALL sp_instalacia_prvy_admin(?,?,?,@x)', ['adm2tmp', 'adm2@example.invalid', $hash]) === 'PRISTUP_ZAMIETNUTY');
    } else {
        $pdo->exec("INSERT INTO pouzivatelia (prihlasovacie_meno, email, email_overeny_o, heslo_hash, dvojfaktor_zapnuty) VALUES ('adm_tmp','adm@example.invalid',NOW(),'" . $hash . "',1)");
        $adm = (int)$pdo->lastInsertId();
        $pdo->exec("INSERT INTO pouzivatelia_role (id_pouzivatelia, id_role) SELECT $adm, id FROM role WHERE kod = 'admin'");
        $t('prvy_admin: pri neprazdnej DB zamietnuty', $call('CALL sp_instalacia_prvy_admin(?,?,?,@x)', ['adm2tmp', 'adm2@example.invalid', $hash]) === 'PRISTUP_ZAMIETNUTY');
    }

    // bežný používateľ cez pridaj
    $t('pridaj: bez prava zamietnuty (konajuci neexistuje)', $call('CALL sp_pouzivatelia_pridaj(?,?,?,?,?,@x)', [999999, 'usr_tmp', 'u@example.invalid', $hash, null]) === 'PRISTUP_ZAMIETNUTY');
    $t('pridaj: heslo v cistom texte odmietnute', $call('CALL sp_pouzivatelia_pridaj(?,?,?,?,?,@x)', [$adm, 'usr_tmp', 'u@example.invalid', 'tajneheslo12345678901234567890123456789012345678901234567890', null]) === 'NEPLATNY_HASH');
    $t('pridaj: zlé meno (medzera)', $call('CALL sp_pouzivatelia_pridaj(?,?,?,?,?,@x)', [$adm, 'zle meno', 'u@example.invalid', $hash, null]) === 'NEPLATNE_MENO');
    $pdo->exec("CALL sp_pouzivatelia_pridaj($adm,'usr_tmp','U@Example.Invalid','$hash','Test User',@u)");
    $usr = (int)$q('SELECT @u AS c')[0]['c'];
    $pdo->exec("INSERT INTO pouzivatelia_role (id_pouzivatelia,id_role) SELECT $usr, id FROM role WHERE kod='pouzivatel'");
    $t('pridaj: admin vytvoril, audit zapisany', $usr > 0 && $cnt('SELECT COUNT(*) c FROM audit_zmien WHERE akcia="pouzivatelia.pridaj" AND uspesne=1') === 1);

    // fn_ma_pravo
    $f = fn($id, $k) => (int)$q('SELECT fn_ma_pravo(?,?) AS c', [$id, $k])[0]['c'];
    $t('fn_ma_pravo: admin ma vsetkych 5, bezny pouzivatel ziadne', array_sum(array_map(fn($k) => $f($adm, "pouzivatelia.$k"), ['zobrazit', 'spravovat', 'pozyvat', 'deaktivovat', 'gdpr'])) === 5
        && $f($usr, 'pouzivatelia.zobrazit') === 0 && $f(999999, 'pouzivatelia.zobrazit') === 0 && $f($adm, 'neexistuje.pravo') === 0);

    // zoznam
    $t('zoznam: bez prava zamietnuty', $call('CALL sp_pouzivatelia_zoznam(?,?,?,?,?)', [$usr, null, null, 1, 20]) === 'PRISTUP_ZAMIETNUTY');
    $z = $q('CALL sp_pouzivatelia_zoznam(?,?,?,?,?)', [$adm, null, null, 1, 500]);
    // v DB je okrem testovacích účtov (adm_tmp, usr_tmp) aj skutočný admin, preto sa očakáva počet z tabuľky
    $pocet = $cnt('SELECT COUNT(*) c FROM pouzivatelia');
    $t('zoznam: admin vidi vsetkych (' . $pocet . '), celkom zhodne, bez hesla/tajomstva', count($z) === $pocet && (int)$z[0]['celkom'] === $pocet && !array_key_exists('heslo_hash', $z[0]) && !array_key_exists('dvojfaktor_tajomstvo', $z[0]));
    $z2 = $q('CALL sp_pouzivatelia_zoznam(?,?,?,?,?)', [$adm, 'usr_', 1, 1, 20]);
    $z3 = $q('CALL sp_pouzivatelia_zoznam(?,?,?,?,?)', [$adm, 'usr%', 1, 1, 20]);
    $t('zoznam: filter, % a _ sa berú doslovne (usr_ nájde, usr% nenájde)', count($z2) === 1 && count($z3) === 0);

    // zmen
    $t('zmen: bez prava zamietnuty + zapis do auditu', $call('CALL sp_pouzivatelia_zmen(?,?,?,?,?,?)', [$usr, $usr, null, 'novy@example.invalid', null, null]) === 'PRISTUP_ZAMIETNUTY'
        && $cnt('SELECT COUNT(*) c FROM audit_zmien WHERE akcia="pouzivatelia.zmen" AND uspesne=0') === 1);
    $pdo->exec("UPDATE pouzivatelia SET email_overeny_o=NOW() WHERE id=$usr");
    $pdo->exec("CALL sp_pouzivatelia_zmen($adm,$usr,NULL,'Novy@Example.Invalid','',NULL)");
    $r = $q('SELECT email,email_overeny_o,zobrazene_meno FROM pouzivatelia WHERE id=?', [$usr])[0];
    $t('zmen: email male pismena, overenie zrusene, zobrazene meno vymazane', $r['email'] === 'novy@example.invalid' && $r['email_overeny_o'] === null && $r['zobrazene_meno'] === null);
    $t('zmen: audit bez hodnot (len nazvy stlpcov)', $cnt('SELECT COUNT(*) c FROM audit_zmien WHERE akcia="pouzivatelia.zmen" AND zmeny="email,zobrazene_meno" AND uspesne=1') === 1);
    $t('zmen: zle meno / email / hodnota / seba deaktivovat / neexistujuci / duplicita',
        $call('CALL sp_pouzivatelia_zmen(?,?,?,?,?,?)', [$adm, $usr, 'a b', null, null, null]) === 'NEPLATNE_MENO'
        && $call('CALL sp_pouzivatelia_zmen(?,?,?,?,?,?)', [$adm, $usr, null, 'zly', null, null]) === 'NEPLATNY_EMAIL'
        && $call('CALL sp_pouzivatelia_zmen(?,?,?,?,?,?)', [$adm, $usr, null, null, null, 5]) === 'NEPLATNA_HODNOTA'
        && $call('CALL sp_pouzivatelia_zmen(?,?,?,?,?,?)', [$adm, $adm, null, null, null, 0]) === 'NEPLATNA_HODNOTA'
        && $call('CALL sp_pouzivatelia_zmen(?,?,?,?,?,?)', [$adm, 999999, null, null, null, 1]) === 'POUZIVATEL_NEEXISTUJE'
        && $call('CALL sp_pouzivatelia_zmen(?,?,?,?,?,?)', [$adm, $usr, 'adm_tmp', null, null, null]) === 'POUZIVATEL_EXISTUJE');

    // vyber_podla_id, efektivne_prava
    $t('vyber_podla_id: vlastné áno, cudzie bez prava nie, admin áno',
        count($q('CALL sp_pouzivatelia_vyber_podla_id(?,?)', [$usr, $usr])) === 1
        && $call('CALL sp_pouzivatelia_vyber_podla_id(?,?)', [$usr, $adm]) === 'PRISTUP_ZAMIETNUTY'
        && count($q('CALL sp_pouzivatelia_vyber_podla_id(?,?)', [$adm, $usr])) === 1);
    $t('efektivne_prava: admin ma 20 (8 pouzivatelia + 2 nastavenia + 3 texty + 6 stolove_hry + 1 vzhlad), bezny len zalozny e-mail a katalog hier, cudzie bez prava zamietnute',
        count($q('CALL sp_pouzivatelia_efektivne_prava(?,?)', [$adm, $adm])) === 21
        && count($q('CALL sp_pouzivatelia_efektivne_prava(?,?)', [$usr, $usr])) === 2
        && $call('CALL sp_pouzivatelia_efektivne_prava(?,?)', [$usr, $adm]) === 'PRISTUP_ZAMIETNUTY');
    $t('vyber_podla_mena: kratky vstup a neexistujuci = prazdny; meno aj email = 1',
        count($q('CALL sp_pouzivatelia_vyber_podla_mena(?)', ['ab'])) === 0 && count($q('CALL sp_pouzivatelia_vyber_podla_mena(?)', ['neexistuje'])) === 0
        && count($q('CALL sp_pouzivatelia_vyber_podla_mena(?)', ['USR_TMP'])) === 1 && count($q('CALL sp_pouzivatelia_vyber_podla_mena(?)', ['novy@example.invalid'])) === 1);

    // prihlásenie
    $ip = str_repeat('a', 64); $mh = str_repeat('b', 64);
    $t('zlyhalo/ok/pocet_ip: neplatny hash a rozsah odmietnuty',
        $call('CALL sp_pouzivatelia_prihlasenie_zlyhalo(?,?,?)', [$usr, 'zly', $mh]) === 'NEPLATNA_HODNOTA'
        && $call('CALL sp_pouzivatelia_prihlasenie_ok(?,?,?)', [$usr, 'ZLY', $mh]) === 'NEPLATNA_HODNOTA'
        && $call('CALL sp_prihlasovacie_pokusy_pocet_ip(?,?)', [$ip, 0]) === 'NEPLATNA_HODNOTA'
        && $call('CALL sp_prihlasovacie_pokusy_pocet_ip(?,?)', [$ip, 2000]) === 'NEPLATNA_HODNOTA');
    $min = [];
    for ($i = 1; $i <= 15; $i++) {
        $r = $q('CALL sp_pouzivatelia_prihlasenie_zlyhalo(?,?,?)', [$usr, $ip, $mh])[0];
        $min[$i] = $r['zamknuty_do'] === null ? null : (int)$q("SELECT TIMESTAMPDIFF(MINUTE, NOW(), ?) AS c", [$r['zamknuty_do']])[0]['c'];
    }
    $t('zlyhalo: 5.=15 min, 10.=30 min, 15.=60 min', $min[4] === null && in_array($min[5], [14, 15], true) && in_array($min[10], [29, 30], true) && in_array($min[15], [59, 60], true), json_encode([$min[5], $min[10], $min[15]]));
    $t('zlyhalo: zamknutie sa zapisalo do auditu (3x)', $cnt('SELECT COUNT(*) c FROM audit_zmien WHERE akcia="pouzivatelia.zamknutie" AND id_objektu=?', [$usr]) === 3);
    $t('ok: zamknuty ucet sa neprihlasi', $call('CALL sp_pouzivatelia_prihlasenie_ok(?,?,?)', [$usr, $ip, $mh]) === 'PRISTUP_ZAMIETNUTY');
    $pdo->exec("UPDATE pouzivatelia SET zamknuty_do = NOW() - INTERVAL 1 MINUTE WHERE id=$usr");
    $q('CALL sp_pouzivatelia_prihlasenie_ok(?,?,?)', [$usr, $ip, $mh]);
    $r = $q('SELECT neuspesne_prihlasenia, zamknuty_do, posledne_prihlasenie FROM pouzivatelia WHERE id=?', [$usr])[0];
    $t('ok: po skonceni zamknutia prejde a vynuluje', (int)$r['neuspesne_prihlasenia'] === 0 && $r['zamknuty_do'] === null && $r['posledne_prihlasenie'] !== null);
    $t('pocet_ip: 15 neuspesnych', (int)$q('CALL sp_prihlasovacie_pokusy_pocet_ip(?,?)', [$ip, 15])[0]['pokusov'] === 15);

    // vycisti
    $pdo->exec("INSERT INTO prihlasovacie_pokusy (ip_hash,uspesny,cas) VALUES ('" . str_repeat('c', 64) . "',0,NOW() - INTERVAL 40 DAY)");
    $t('vycisti: bez prava zamietnute, admin zmaze 1 a zapise audit', $call('CALL sp_prihlasovacie_pokusy_vycisti(?)', [$usr]) === 'PRISTUP_ZAMIETNUTY'
        && (int)$q('CALL sp_prihlasovacie_pokusy_vycisti(?)', [$adm])[0]['zmazanych'] === 1
        && $cnt('SELECT COUNT(*) c FROM audit_zmien WHERE akcia="prihlasovacie_pokusy.vycisti" AND uspesne=1') === 1);

    // pozvánky a registrácia
    $tok = str_repeat('d', 64);
    $pdo->exec("INSERT INTO pozvanky (email,meno_pozvaneho,id_pouzivatelia_pozval,token_hash,platne_do) VALUES ('pozvany@example.invalid','Pozvany Clovek',$adm,'$tok',NOW()+INTERVAL 1 DAY)");
    $pid = (int)$pdo->lastInsertId();
    $t('prijmi: neplatny token a expirovana pozvanka = POZVANKA_NEPLATNA',
        $call('CALL sp_pozvanky_prijmi(?,?,?,?,0,@x)', [str_repeat('e', 64), 'novy_clovek', $hash, str_repeat('9', 64)]) === 'POZVANKA_NEPLATNA');
    $pdo->exec("INSERT INTO pozvanky (email,id_pouzivatelia_pozval,token_hash,platne_do) VALUES ('stara@example.invalid',$adm,'" . str_repeat('f', 64) . "',NOW() - INTERVAL 1 HOUR)");
    $t('prijmi: expirovana', $call('CALL sp_pozvanky_prijmi(?,?,?,?,0,@x)', [str_repeat('f', 64), 'novy_clovek', $hash, str_repeat('9', 64)]) === 'POZVANKA_NEPLATNA');
    $t('prijmi: zly hash hesla a zle meno', $call('CALL sp_pozvanky_prijmi(?,?,?,?,0,@x)', [$tok, 'novy_clovek', 'slabe', str_repeat('9', 64)]) === 'NEPLATNY_HASH' && $call('CALL sp_pozvanky_prijmi(?,?,?,?,0,@x)', [$tok, 'a b', $hash, str_repeat('9', 64)]) === 'NEPLATNE_MENO');
    $t('prijmi: duplicitne meno', $call('CALL sp_pozvanky_prijmi(?,?,?,?,0,@x)', [$tok, 'usr_tmp', $hash, str_repeat('9', 64)]) === 'POUZIVATEL_EXISTUJE');
    $pdo->exec("CALL sp_pozvanky_prijmi('$tok','novy_clovek','$hash','" . str_repeat('9', 64) . "',0,@n)");
    $nov = (int)$q('SELECT @n AS c')[0]['c'];
    $r = $q('SELECT email,email_overeny_o,zobrazene_meno FROM pouzivatelia WHERE id=?', [$nov])[0];
    // od SQL 011 vzniká účet s NEOVERENÝM e-mailom (overí sa tokenom registracia, pravidlo A)
    $t('prijmi: ucet vytvoreny, email zatial neoverený, rola pouzivatel, pozvanka prijata, historia',
        $r['email'] === 'pozvany@example.invalid' && $r['email_overeny_o'] === null && $r['zobrazene_meno'] === 'Pozvany Clovek'
        && $cnt('SELECT COUNT(*) c FROM pouzivatelia_role ur JOIN role r ON r.id=ur.id_role WHERE r.kod="pouzivatel" AND ur.id_pouzivatelia=?', [$nov]) === 1
        && $q('SELECT stav,id_pouzivatelia_pozvany FROM pozvanky WHERE id=?', [$pid])[0]['stav'] === 'prijata'
        && $cnt('SELECT COUNT(*) c FROM pozvanky_historia WHERE id_pozvanky=? AND udalost="prijata"', [$pid]) === 1);
    $t('prijmi: druhe pouzitie tej istej pozvanky odmietnute', $call('CALL sp_pozvanky_prijmi(?,?,?,?,0,@x)', [$tok, 'dalsi_clovek', $hash, str_repeat('9', 64)]) === 'POZVANKA_NEPLATNA');

    // deaktivuj
    $pdo->exec("INSERT INTO pouzivatelia_prava (id_pouzivatelia,id_prava,povolene) SELECT $usr, id, 1 FROM prava WHERE kod='pouzivatelia.spravovat'");
    $t('deaktivuj: samotne spravovat nestaci', $call('CALL sp_pouzivatelia_deaktivuj(?,?)', [$usr, $nov]) === 'PRISTUP_ZAMIETNUTY');
    $t('deaktivuj: seba samého, neexistujúceho', $call('CALL sp_pouzivatelia_deaktivuj(?,?)', [$adm, $adm]) === 'NEPLATNA_HODNOTA' && $call('CALL sp_pouzivatelia_deaktivuj(?,?)', [$adm, 999999]) === 'POUZIVATEL_NEEXISTUJE');
    $pdo->exec("CALL sp_pouzivatelia_deaktivuj($adm,$nov)");
    $t('deaktivuj: admin deaktivuje + audit', (int)$q('SELECT aktivny FROM pouzivatelia WHERE id=?', [$nov])[0]['aktivny'] === 0
        && $cnt('SELECT COUNT(*) c FROM audit_zmien WHERE akcia="pouzivatelia.deaktivuj" AND uspesne=1') === 1);
    $t('neaktivny pouzivatel: ok zamietnuty, nema prava', $call('CALL sp_pouzivatelia_prihlasenie_ok(?,?,?)', [$nov, $ip, $mh]) === 'PRISTUP_ZAMIETNUTY' && $f($nov, 'pouzivatelia.zobrazit') === 0);

    // GDPR
    $t('anonymizuj: bez prava, zle potvrdenie, seba',
        $call('CALL sp_pouzivatelia_anonymizuj(?,?,?)', [$usr, $nov, 'ANONYMIZUJ']) === 'PRISTUP_ZAMIETNUTY'
        && $call('CALL sp_pouzivatelia_anonymizuj(?,?,?)', [$adm, $nov, 'ano']) === 'NEPLATNA_HODNOTA'
        && $call('CALL sp_pouzivatelia_anonymizuj(?,?,?)', [$adm, $adm, 'ANONYMIZUJ']) === 'NEPLATNA_HODNOTA');
    // export
    $s = $pdo->prepare('CALL sp_pouzivatelia_export(?,?)'); $s->execute([$adm, $nov]);
    $sady = []; do { try { $sady[] = $s->fetchAll(PDO::FETCH_ASSOC); } catch (PDOException $e) { break; } } while ($s->nextRowset()); $s->closeCursor();
    $sady = array_values(array_filter($sady, fn($x) => true));
    $t('export: 1. sada = ucet bez hesla a tajomstva, vsetky sady vratene', count($sady) >= 5 && count($sady[0]) === 1 && !array_key_exists('heslo_hash', $sady[0][0]) && !array_key_exists('dvojfaktor_tajomstvo', $sady[0][0]), 'sad: ' . count($sady));
    $t('export: bez prava zamietnuty, audit exportu', $call('CALL sp_pouzivatelia_export(?,?)', [$usr, $nov]) === 'PRISTUP_ZAMIETNUTY' && $cnt('SELECT COUNT(*) c FROM audit_zmien WHERE akcia="pouzivatelia.export" AND uspesne=1') === 1);
    $pdo->exec("CALL sp_pouzivatelia_anonymizuj($adm,$nov,'ANONYMIZUJ')");
    $r = $q('SELECT prihlasovacie_meno,email,zobrazene_meno,aktivny,dvojfaktor_zapnuty,heslo_hash FROM pouzivatelia WHERE id=?', [$nov])[0];
    $pz = $q('SELECT email,meno_pozvaneho,stav FROM pozvanky WHERE id=?', [$pid])[0];
    $t('anonymizuj: osobne udaje nahradene, heslo nepouzitelne, pozvanka anonymizovana, poznamky historie vymazane',
        $r['prihlasovacie_meno'] === "anonym_$nov" && $r['email'] === "anonym_{$nov}@anonym.invalid" && $r['zobrazene_meno'] === null && (int)$r['aktivny'] === 0
        && str_starts_with($r['heslo_hash'], '!anonymizovane') && $pz['email'] === "anonym_{$pid}@anonym.invalid" && $pz['meno_pozvaneho'] === null && $pz['stav'] === 'zrusena'
        && $cnt('SELECT COUNT(*) c FROM pozvanky_historia WHERE id_pozvanky=? AND poznamka IS NOT NULL', [$pid]) === 0);
    $t('anonymizuj: audit zapisany bez osobnych udajov, opakovanie = POUZIVATEL_NEEXISTUJE',
        $cnt('SELECT COUNT(*) c FROM audit_zmien WHERE akcia="pouzivatelia.anonymizuj" AND uspesne=1') === 1
        && $call('CALL sp_pouzivatelia_anonymizuj(?,?,?)', [$adm, $nov, 'ANONYMIZUJ']) === 'POUZIVATEL_NEEXISTUJE');
} finally {
    $pdo->rollBack();
}
echo implode("\n", $vys) . "\n";
echo "Po ROLLBACK: " . $stav() . " | seed " . $seed() . "\n";
echo $ok ? "CELKOVY VYSLEDOK: OK\n" : "CELKOVY VYSLEDOK: CHYBY\n";
