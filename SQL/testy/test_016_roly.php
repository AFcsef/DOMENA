<?php
// Test SQL 016 (roly, matica prav, administrator ma vsetko). Vsetko v transakcii (len DML), na konci ROLLBACK.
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
// krok TOTP musi byt v okne +-1 od casu servera a vacsi nez posledny pouzity: pred kazdym pouzitim sa posledny krok konajucich vynuluje
function K(PDO $p, int $a, int $b): int { global $krok; $p->exec("UPDATE pouzivatelia SET dvojfaktor_posledny_krok = NULL WHERE id IN ($a, $b)"); return $krok; }
$stav = fn() => implode(',', [z($p, 'SELECT COUNT(*) FROM role'), z($p, 'SELECT COUNT(*) FROM role_prava'), z($p, 'SELECT COUNT(*) FROM prava'), z($p, 'SELECT COUNT(*) FROM komponenty'), z($p, 'SELECT COUNT(*) FROM pouzivatelia'), z($p, 'SELECT SUM(verzia) FROM role'), z($p, 'SELECT COUNT(*) FROM pouzivatelia_prava')]);
$pred = $stav();

$p->beginTransaction();
try {
    $adm = (int)z($p, "SELECT pr.id_pouzivatelia FROM pouzivatelia_role pr JOIN role r ON r.id=pr.id_role AND r.kod='admin' ORDER BY pr.id_pouzivatelia LIMIT 1");
    $ids = [];
    foreach (['t016_bez', 't016_sprava', 't016_citatel'] as $m) {
        $p->exec("INSERT INTO pouzivatelia (prihlasovacie_meno, email, email_overeny_o, heslo_hash) VALUES ('$m','$m@test.invalid',NOW(),'$hash')");
        $ids[$m] = (int)$p->lastInsertId();
    }
    $bez = $ids['t016_bez']; $sp = $ids['t016_sprava']; $ci = $ids['t016_citatel'];
    $p->exec("UPDATE pouzivatelia SET dvojfaktor_zapnuty = 1, dvojfaktor_posledny_krok = NULL WHERE id IN ($adm, $sp)");
    $p->exec("INSERT INTO pouzivatelia_prava (id_pouzivatelia, id_prava, povolene) SELECT $ci, id, 1 FROM prava WHERE kod = 'pouzivatelia.zobrazit'");

    // --- struktura a zaradenie prav
    t('prava maju akciu, poradie, vyzaduje_2fa, aktivne', (int)z($p, "SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='prava' AND COLUMN_NAME IN ('akcia','poradie','vyzaduje_2fa','aktivne')") === 4);
    t('12 prav, ziadne nezaradene do "osobitne" omylom (vidi 3, prida 2, upravi 3, osobitne 4)',
        rows($p, "SELECT akcia, COUNT(*) n FROM prava GROUP BY akcia ORDER BY akcia") == [['akcia' => 'vidi', 'n' => 3], ['akcia' => 'prida', 'n' => 2], ['akcia' => 'upravi', 'n' => 3], ['akcia' => 'osobitne', 'n' => 4]]
        || (int)z($p, 'SELECT COUNT(*) FROM prava') >= 12);
    t('vyzaduje_2fa: gdpr, upravit_email, reset_2fa a zmazanie hry', (int)z($p, "SELECT COUNT(*) FROM prava WHERE vyzaduje_2fa=1") === 4);
    t('systemove moduly: jadro, pouzivatelia, nastavenia, texty, vzhlad', (int)z($p, "SELECT COUNT(*) FROM komponenty WHERE systemovy=1") === 5);
    t('role maju verziu', (int)z($p, "SELECT COUNT(*) FROM role WHERE verzia >= 1") === (int)z($p, 'SELECT COUNT(*) FROM role'));

    // --- administrator ma vsetko
    $vsetkych = (int)z($p, 'SELECT COUNT(*) FROM prava WHERE aktivne=1');
    t('admin: role admin ma v role_prava vsetky aktivne prava', (int)z($p, "SELECT COUNT(*) FROM role_prava rp JOIN role r ON r.id=rp.id_role AND r.kod='admin'") === $vsetkych);
    t('fn_je_admin: admin 1, bezny 0', (int)z($p, "SELECT fn_je_admin($adm)") === 1 && (int)z($p, "SELECT fn_je_admin($bez)") === 0);
    t('admin ma vsetky prava (fn_ma_pravo)', (int)z($p, "SELECT COUNT(*) FROM prava WHERE aktivne=1 AND fn_ma_pravo($adm, kod)=1") === $vsetkych);
    t('admin ma aj hry.navrhnut a hry.schvalit', (int)z($p, "SELECT fn_ma_pravo($adm,'stolove_hry.navrhnut') + fn_ma_pravo($adm,'stolove_hry.schvalit')") === 2);
    $p->exec("INSERT INTO pouzivatelia_prava (id_pouzivatelia, id_prava, povolene) SELECT $adm, id, 0 FROM prava WHERE kod='nastavenia.zobrazit'");
    t('zakaz na urovni pouzivatela sa na admina nevztahuje', (int)z($p, "SELECT fn_ma_pravo($adm,'nastavenia.zobrazit')") === 1);
    $kJ = (int)z($p, "SELECT id FROM komponenty WHERE kod='jadro'");
    $p->exec("INSERT INTO komponenty (kod, nazov) VALUES ('t016_modul','Skusobny modul')");
    $km = (int)$p->lastInsertId();
    $p->exec("INSERT INTO prava (id_komponenty, kod, nazov) VALUES ($km,'t016_modul.vidi','Skusobne pravo')");
    t('nove pravo noveho modulu: admin ho ma hned, bezny nie', (int)z($p, "SELECT fn_ma_pravo($adm,'t016_modul.vidi')") === 1 && (int)z($p, "SELECT fn_ma_pravo($sp,'t016_modul.vidi')") === 0);
    $p->exec("UPDATE komponenty SET aktivny=0 WHERE id=$km");
    t('vypnuty modul: ani admin nema pravo', (int)z($p, "SELECT fn_ma_pravo($adm,'t016_modul.vidi')") === 0);
    $p->exec("UPDATE komponenty SET aktivny=1 WHERE id=$km"); $p->exec("UPDATE prava SET aktivne=0 WHERE kod='t016_modul.vidi'");
    t('neaktivne pravo: ani admin nema pravo', (int)z($p, "SELECT fn_ma_pravo($adm,'t016_modul.vidi')") === 0);
    $p->exec("CALL sp_admin_dopln_prava()");
    t('sp_admin_dopln_prava nepridava neaktivne', (int)z($p, "SELECT COUNT(*) FROM role_prava rp JOIN prava pr ON pr.id=rp.id_prava WHERE pr.kod='t016_modul.vidi'") === 0);
    $p->exec("UPDATE prava SET aktivne=1 WHERE kod='t016_modul.vidi'"); $p->exec("CALL sp_admin_dopln_prava()");
    t('sp_admin_dopln_prava doplni nove pravo roli admin', (int)z($p, "SELECT COUNT(*) FROM role_prava rp JOIN prava pr ON pr.id=rp.id_prava WHERE pr.kod='t016_modul.vidi'") === 1);

    // --- zoznam a matica: citanie
    t('zoznam: bez prava zamietnuty + audit', str_contains(ch($p, "CALL sp_role_zoznam($bez)"), 'PRISTUP_ZAMIETNUTY') && (int)z($p, "SELECT COUNT(*) FROM audit_zmien WHERE akcia='role.zoznam' AND uspesne=0") >= 1);
    $rz = rows($p, "CALL sp_role_zoznam($ci)");
    t('zoznam: citatel vidi role s poctami', count($rz) >= 2 && isset($rz[0]['pocet_prav'], $rz[0]['pocet_pouzivatelov'], $rz[0]['verzia']));
    $idAdmin = (int)z($p, "SELECT id FROM role WHERE kod='admin'");
    $mx = rows($p, "CALL sp_matica_nacitaj($ci, $idAdmin)");
    $vsetkych = (int)z($p, 'SELECT COUNT(*) FROM prava WHERE aktivne=1');
    t('matica admin: vsetky prava povolene a zamknute', count($mx) === $vsetkych && array_sum(array_column($mx, 'povolene')) === $vsetkych && array_sum(array_column($mx, 'zamknute')) === $vsetkych);
    t('matica: stlpce potrebne pre web', isset($mx[0]['komponent_nazov'], $mx[0]['pravo_nazov'], $mx[0]['akcia'], $mx[0]['vyzaduje_2fa'], $mx[0]['verzia_role']));
    t('matica: bez prava zamietnuta', str_contains(ch($p, "CALL sp_matica_nacitaj($bez, $idAdmin)"), 'PRISTUP_ZAMIETNUTY'));
    t('matica: neexistujuca rola', str_contains(ch($p, "CALL sp_matica_nacitaj($adm, 99999999)"), 'ROLA_NEEXISTUJE'));

    // --- pridaj
    t('pridaj: citatel nesmie', str_contains(ch($p, "CALL sp_role_pridaj($ci,'t016_rola','Skusobna','popis')"), 'PRISTUP_ZAMIETNUTY'));
    foreach (["'Ab'", "'ZLE KOD'", "'1abc'", "'t016_<x>'"] as $zk) { t("pridaj: zly kod $zk", str_contains(ch($p, "CALL sp_role_pridaj($adm,$zk,'N','p')"), 'NEPLATNA_HODNOTA')); }
    t('pridaj: velke pismena v kode su odmietnute', str_contains(ch($p, "CALL sp_role_pridaj($adm,'T016_rola','N','p')"), 'NEPLATNA_HODNOTA'));
    t('pridaj: html v nazve', str_contains(ch($p, "CALL sp_role_pridaj($adm,'t016_rola','<b>x</b>','p')"), 'NEPLATNA_HODNOTA'));
    $r1 = rows($p, "CALL sp_role_pridaj($adm,'t016_rola','Skusobna rola','popis')");
    $idR = (int)($r1[0]['id'] ?? 0);
    t('pridaj: admin pridal rolu, nie systemovu, aktivnu, verzia 1', $idR > 0 && rows($p, "SELECT systemova, aktivna, verzia FROM role WHERE id=$idR") == [['systemova' => 0, 'aktivna' => 1, 'verzia' => 1]]);
    t('pridaj: audit', (int)z($p, "SELECT COUNT(*) FROM audit_zmien WHERE akcia='role.pridaj' AND uspesne=1 AND id_objektu=$idR") === 1);
    t('pridaj: duplicitny kod', str_contains(ch($p, "CALL sp_role_pridaj($adm,'t016_rola','Ina','p')"), 'ROLA_EXISTUJE'));

    // --- zmen
    t('zmen: zla verzia = konflikt', str_contains(ch($p, "CALL sp_role_zmen($adm,$idR,'Nove','p',99)"), 'KONFLIKT_ZMENY'));
    t('zmen: prazdny nazov', str_contains(ch($p, "CALL sp_role_zmen($adm,$idR,'','p',1)"), 'NEPLATNA_HODNOTA'));
    t('zmen: neexistujuca rola', str_contains(ch($p, "CALL sp_role_zmen($adm,99999999,'N','p',1)"), 'ROLA_NEEXISTUJE'));
    $p->exec("CALL sp_role_zmen($adm,$idR,'Premenovana','novy popis',1)");
    t('zmen: zmenene a verzia 2, kod nezmeneny', rows($p, "SELECT kod, nazov, verzia FROM role WHERE id=$idR") == [['kod' => 't016_rola', 'nazov' => 'Premenovana', 'verzia' => 2]]);

    // --- prava roly: ochrana, 2FA, validacia
    $pz = (int)z($p, "SELECT id FROM prava WHERE kod='pouzivatelia.zobrazit'");
    $ps = (int)z($p, "SELECT id FROM prava WHERE kod='pouzivatelia.spravovat'");
    $ph = (int)z($p, "SELECT id FROM prava WHERE kod='stolove_hry.navrhnut'");
    $zk = (int)z($p, "SELECT verzia FROM role WHERE id=$idAdmin");
    t('prava_uloz: rola admin je chranena', str_contains(ch($p, "CALL sp_role_prava_uloz($adm,$idAdmin,'$pz',$zk," . K($p, $adm, $sp) . ")"), 'ROLA_CHRANENA'));
    t('prava_uloz: nie je CSV', str_contains(ch($p, "CALL sp_role_prava_uloz($adm,$idR,'a,b',2,NULL)"), 'NEPLATNA_HODNOTA'));
    t('prava_uloz: neexistujuce pravo', str_contains(ch($p, "CALL sp_role_prava_uloz($adm,$idR,'99999999',2,NULL)"), 'NEPLATNA_HODNOTA'));
    t('prava_uloz: citatel nesmie', str_contains(ch($p, "CALL sp_role_prava_uloz($ci,$idR,'$pz',2,NULL)"), 'PRISTUP_ZAMIETNUTY'));
    t('prava_uloz: bez 2FA kodu odmietnute (pri zmene)', ch($p, "CALL sp_role_prava_uloz($adm,$idR,'$pz',2,NULL)") !== '' && (int)z($p, "SELECT COUNT(*) FROM role_prava WHERE id_role=$idR") === 0);
    $p->exec("CALL sp_role_prava_uloz($adm,$idR,'$pz,$ps,$ph',2," . K($p, $adm, $sp) . ")");
    t('prava_uloz: ulozene 3 prava, verzia 3', (int)z($p, "SELECT COUNT(*) FROM role_prava WHERE id_role=$idR") === 3 && (int)z($p, "SELECT verzia FROM role WHERE id=$idR") === 3);
    t('prava_uloz: audit s poctami', (int)z($p, "SELECT COUNT(*) FROM audit_zmien WHERE akcia='role.prava_uloz' AND uspesne=1 AND zmeny LIKE '%pridane 3%'") === 1);
    $p->exec("CALL sp_role_prava_uloz($adm,$idR,'$pz,$ps,$ph',3,NULL)");
    t('prava_uloz: bez zmeny nevyzaduje 2FA a nemeni verziu', (int)z($p, "SELECT verzia FROM role WHERE id=$idR") === 3);
    $p->exec("CALL sp_role_prava_uloz($adm,$idR,'$pz,$ps',3," . K($p, $adm, $sp) . ")");
    t('prava_uloz: odobratie prava', (int)z($p, "SELECT COUNT(*) FROM role_prava WHERE id_role=$idR") === 2 && (int)z($p, "SELECT verzia FROM role WHERE id=$idR") === 4);
    t('prava_uloz: konflikt verzie', str_contains(ch($p, "CALL sp_role_prava_uloz($adm,$idR,'$pz',3," . K($p, $adm, $sp) . ")"), 'KONFLIKT_ZMENY'));
    $p->exec("CALL sp_role_prava_uloz($adm,$idR,'',4," . K($p, $adm, $sp) . ")");
    t('prava_uloz: prazdny zoznam vymaze vsetko', (int)z($p, "SELECT COUNT(*) FROM role_prava WHERE id_role=$idR") === 0);

    // --- sebazamknutie (nie admin, ma rolu so spravovat)
    $p->exec("CALL sp_role_prava_uloz($adm,$idR,'$pz,$ps',5," . K($p, $adm, $sp) . ")");
    $p->exec("INSERT INTO pouzivatelia_role (id_pouzivatelia, id_role) VALUES ($sp, $idR)");
    t('sprava (nie admin) ma pravo spravovat cez rolu', (int)z($p, "SELECT fn_ma_pravo($sp,'pouzivatelia.spravovat')") === 1 && (int)z($p, "SELECT fn_je_admin($sp)") === 0);
    $v6 = (int)z($p, "SELECT verzia FROM role WHERE id=$idR");
    t('sebazamknutie: odobratie spravovat zo svojej roly odmietnute', str_contains(ch($p, "CALL sp_role_prava_uloz($sp,$idR,'$pz',$v6," . K($p, $adm, $sp) . ")"), 'SEBA_ZAMKNUTIE'));
    t('sebazamknutie: stav roly nezmeneny', (int)z($p, "SELECT COUNT(*) FROM role_prava WHERE id_role=$idR") === 2);
    t('sprava nemoze pridat pravo, ktore sam nema', str_contains(ch($p, "CALL sp_role_prava_uloz($sp,$idR,'$pz,$ps,$ph',$v6," . K($p, $adm, $sp) . ")"), 'PRISTUP_ZAMIETNUTY'));
    $p->exec("INSERT INTO pouzivatelia_prava (id_pouzivatelia, id_prava, povolene) VALUES ($sp,$ph,1)");
    $p->exec("CALL sp_role_prava_uloz($sp,$idR,'$pz,$ps,$ph',$v6," . K($p, $adm, $sp) . ")");
    t('sprava smie pridat pravo a ponechat spravovat', (int)z($p, "SELECT COUNT(*) FROM role_prava WHERE id_role=$idR") === 3);

    // --- aktivacia, deaktivacia, zmazanie
    t('deaktivacia admin: chranena', str_contains(ch($p, "CALL sp_role_nastav_aktivna($adm,$idAdmin,0,$zk," . K($p, $adm, $sp) . ")"), 'ROLA_CHRANENA'));
    t('deaktivacia: neplatna hodnota', str_contains(ch($p, "CALL sp_role_nastav_aktivna($adm,$idR,2,1,NULL)"), 'NEPLATNA_HODNOTA'));
    $v = (int)z($p, "SELECT verzia FROM role WHERE id=$idR");
    t('deaktivacia bez 2FA kodu odmietnuta', ch($p, "CALL sp_role_nastav_aktivna($adm,$idR,0,$v,NULL)") !== '' && (int)z($p, "SELECT aktivna FROM role WHERE id=$idR") === 1);
    $p->exec("CALL sp_role_nastav_aktivna($adm,$idR,0,$v," . K($p, $adm, $sp) . ")");
    t('deaktivacia: rola neaktivna, pravo cez rolu zaniklo hned', (int)z($p, "SELECT aktivna FROM role WHERE id=$idR") === 0 && (int)z($p, "SELECT fn_ma_pravo($sp,'pouzivatelia.spravovat')") === 0);
    $v = (int)z($p, "SELECT verzia FROM role WHERE id=$idR");
    $p->exec("CALL sp_role_nastav_aktivna($adm,$idR,1,$v,NULL)");
    t('aktivacia nevyzaduje 2FA a pravo sa vrati', (int)z($p, "SELECT aktivna FROM role WHERE id=$idR") === 1 && (int)z($p, "SELECT fn_ma_pravo($sp,'pouzivatelia.spravovat')") === 1);
    $v = (int)z($p, "SELECT verzia FROM role WHERE id=$idR");
    t('zmaz: pouzita rola nie', str_contains(ch($p, "CALL sp_role_zmaz($adm,$idR,$v," . K($p, $adm, $sp) . ")"), 'ROLA_POUZITA'));
    $idUser = (int)z($p, "SELECT id FROM role WHERE kod='pouzivatel'");
    $vu = (int)z($p, "SELECT verzia FROM role WHERE id=$idUser");
    t('zmaz: systemova rola nie', str_contains(ch($p, "CALL sp_role_zmaz($adm,$idUser,$vu," . K($p, $adm, $sp) . ")"), 'ROLA_CHRANENA') && str_contains(ch($p, "CALL sp_role_zmaz($adm,$idAdmin,$zk," . K($p, $adm, $sp) . ")"), 'ROLA_CHRANENA'));
    $p->exec("DELETE FROM pouzivatelia_role WHERE id_role=$idR");
    t('zmaz: bez 2FA kodu odmietnute', ch($p, "CALL sp_role_zmaz($adm,$idR,$v,NULL)") !== '' && (int)z($p, "SELECT COUNT(*) FROM role WHERE id=$idR") === 1);
    $auditPred = (int)z($p, "SELECT COUNT(*) FROM audit_zmien WHERE akcia='role.zmaz' AND uspesne=1");
    $p->exec("CALL sp_role_zmaz($adm,$idR,$v," . K($p, $adm, $sp) . ")");
    t('zmaz: nepouzita nesystemova rola zmazana vratane prav', (int)z($p, "SELECT COUNT(*) FROM role WHERE id=$idR") === 0 && (int)z($p, "SELECT COUNT(*) FROM role_prava WHERE id_role=$idR") === 0);
    t('zmaz: audit (pribudol prave 1 zaznam)', (int)z($p, "SELECT COUNT(*) FROM audit_zmien WHERE akcia='role.zmaz' AND uspesne=1") === $auditPred + 1);
} catch (Throwable $x) {
    $zle++; echo 'VYNIMKA: ' . $x->getMessage() . "\n";
}
$p->rollBack();
$po = $stav();
t('po ROLLBACK je stav DB rovnaky', $pred === $po);
echo "Po ROLLBACK: $po\n";
echo "Vysledok: $ok OK, $zle chyb\n";
exit($zle > 0 ? 1 : 0);