<?php
// Test SQL 012a + 012 (nastavenia, 2FA zapnutie, zalozne kody, dovercive zariadenia). Vsetko v transakcii, na konci ROLLBACK.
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
function h(string $s): string { return hash('sha256', $s); }
$hash = '$argon2id$v=19$m=19456,t=2,p=1$' . str_repeat('A', 60);
$krok = intdiv(time(), 30);

$p->beginTransaction();
try {
    $adm = (int)z($p, "SELECT pr.id_pouzivatelia FROM pouzivatelia_role pr JOIN role r ON r.id=pr.id_role AND r.kod='admin' ORDER BY pr.id_pouzivatelia LIMIT 1");
    t('existuje admin', $adm > 0);
    $p->exec("UPDATE pouzivatelia SET dvojfaktor_zapnuty = 1, dvojfaktor_posledny_krok = NULL WHERE id = $adm"); // po 022 ma admin prava len s 2FA
    $p->exec("INSERT INTO pouzivatelia (prihlasovacie_meno, email, email_overeny_o, heslo_hash) VALUES ('t012_c','t012_c@test.invalid',NOW(),'$hash')");
    $c = (int)$p->lastInsertId();
    $p->exec("INSERT INTO pouzivatelia (prihlasovacie_meno, email, heslo_hash) VALUES ('t012_b','t012_b@test.invalid','$hash')");
    $b = (int)$p->lastInsertId();

    // --- nastavenia
    t('14 pociatocnych nastaveni', (int)z($p, 'SELECT COUNT(*) FROM nastavenia') === 14);
    t('fn_nastavenie heslo_min_dlzka = 15', (int)z($p, "SELECT fn_nastavenie('heslo_min_dlzka')") === 15);
    t('fn_nastavenie neznama', str_contains(ch($p, "SELECT fn_nastavenie('neexistuje')"), 'NASTAVENIE_NEEXISTUJE'));
    t('rola admin ma pravo nastavenia.spravovat', (int)z($p, "SELECT fn_ma_pravo($adm,'nastavenia.spravovat')") === 1);
    t('zoznam ako admin', ch($p, "CALL sp_nastavenia_zoznam($adm)") === '');
    t('zoznam ako bezny pouzivatel zamietnuty', str_contains(ch($p, "CALL sp_nastavenia_zoznam($c)"), 'PRISTUP_ZAMIETNUTY'));
    t('zmena ako bezny pouzivatel zamietnuta', str_contains(ch($p, "CALL sp_nastavenia_zmen($c,'heslo_min_dlzka',20,1,$krok)"), 'PRISTUP_ZAMIETNUTY'));
    t('mimo rozsahu (heslo 8)', str_contains(ch($p, "CALL sp_nastavenia_zmen($adm,'heslo_min_dlzka',8,1,$krok)"), 'NEPLATNA_HODNOTA'));
    t('neznamy kod', str_contains(ch($p, "CALL sp_nastavenia_zmen($adm,'neexistuje',5,1,$krok)"), 'NASTAVENIE_NEEXISTUJE'));
    t('zla verzia = KONFLIKT_ZMENY', str_contains(ch($p, "CALL sp_nastavenia_zmen($adm,'heslo_min_dlzka',20,99,$krok)"), 'KONFLIKT_ZMENY'));
    $p->exec("UPDATE pouzivatelia SET dvojfaktor_zapnuty = 0 WHERE id = $adm");
    t('admin bez 2FA nema prava (022)', str_contains(ch($p, "CALL sp_nastavenia_zmen($adm,'heslo_min_dlzka',20,1,$krok)"), 'PRISTUP_ZAMIETNUTY'));
    $p->exec("UPDATE pouzivatelia SET dvojfaktor_zapnuty = 1, dvojfaktor_posledny_krok = NULL WHERE id = $adm");
    t('bez kodu = OVERENIE_2FA', str_contains(ch($p, "CALL sp_nastavenia_zmen($adm,'heslo_min_dlzka',20,1,NULL)"), 'OVERENIE_2FA'));
    t('starý krok = OVERENIE_2FA', str_contains(ch($p, "CALL sp_nastavenia_zmen($adm,'heslo_min_dlzka',20,1," . ($krok - 5) . ")"), 'OVERENIE_2FA'));
    t('zmena s cerstvym krokom', ch($p, "CALL sp_nastavenia_zmen($adm,'heslo_min_dlzka',20,1,$krok)") === '');
    t('hodnota 20, verzia 2', (int)z($p, "SELECT fn_nastavenie('heslo_min_dlzka')") === 20 && (int)z($p, "SELECT verzia FROM nastavenia WHERE kod='heslo_min_dlzka'") === 2);
    t('audit zmeny nastavenia', (int)z($p, "SELECT COUNT(*) FROM audit_zmien WHERE akcia='nastavenia.zmen' AND uspesne=1 AND zmeny='heslo_min_dlzka: 15 -> 20'") === 1);
    t('krok sa ulozil (opakovanie kodu)', (int)z($p, "SELECT dvojfaktor_posledny_krok FROM pouzivatelia WHERE id=$adm") === $krok);
    t('rovnaky krok znova = OVERENIE_2FA', str_contains(ch($p, "CALL sp_nastavenia_zmen($adm,'heslo_min_dlzka',25,2,$krok)"), 'OVERENIE_2FA'));
    t('rovnaka hodnota = bez zmeny (verzia 2)', ch($p, "CALL sp_nastavenia_zmen($adm,'heslo_min_dlzka',20,2,$krok)") === '' && (int)z($p, "SELECT verzia FROM nastavenia WHERE kod='heslo_min_dlzka'") === 2);

    // --- zapnutie 2FA
    $kody = []; for ($i = 0; $i < 10; $i++) $kody[] = h("kod$i");
    $json = $p->quote(json_encode($kody));
    $taj = $p->quote(str_repeat('A', 60));
    t('zapni: neoverený e-mail zamietnuty', str_contains(ch($p, "CALL sp_dvojfaktor_zapni($b,$taj,$krok,$json)"), 'PRISTUP_ZAMIETNUTY'));
    t('zapni: zly JSON', str_contains(ch($p, "CALL sp_dvojfaktor_zapni($c,$taj,$krok," . $p->quote('[1,2]') . ")"), 'NEPLATNA_HODNOTA'));
    t('zapni: zly tvar hashu', str_contains(ch($p, "CALL sp_dvojfaktor_zapni($c,$taj,$krok," . $p->quote(json_encode(array_fill(0, 10, 'x'))) . ")"), 'NEPLATNA_HODNOTA'));
    t('zapni: stary krok', str_contains(ch($p, "CALL sp_dvojfaktor_zapni($c,$taj," . ($krok - 5) . ",$json)"), 'OVERENIE_2FA'));
    t('zapni: uspech', ch($p, "CALL sp_dvojfaktor_zapni($c,$taj,$krok,$json)") === '');
    t('zapni: 2FA zapnute a tajomstvo ulozene', (int)z($p, "SELECT dvojfaktor_zapnuty FROM pouzivatelia WHERE id=$c") === 1 && z($p, "SELECT dvojfaktor_tajomstvo FROM pouzivatelia WHERE id=$c") !== null);
    t('zapni: 10 zaloznych kodov', (int)z($p, "SELECT COUNT(*) FROM zalozne_kody WHERE id_pouzivatelia=$c") === 10);
    t('zapni druhy raz', str_contains(ch($p, "CALL sp_dvojfaktor_zapni($c,$taj,$krok,$json)"), 'DVOJFAKTOR_UZ_ZAPNUTY'));
    t('pocet zaloznych = 10', (int)z($p, "CALL sp_dvojfaktor_zalozne_kody_pocet($c)") === 10);

    // --- zalozny kod
    $p->exec("CALL sp_dvojfaktor_zalozny_kod_pouzi($c,'" . h('kod3') . "',@ok)");
    t('zalozny kod platny raz', (int)z($p, 'SELECT @ok') === 1);
    $p->exec("CALL sp_dvojfaktor_zalozny_kod_pouzi($c,'" . h('kod3') . "',@ok)");
    t('zalozny kod druhy raz neplati', (int)z($p, 'SELECT @ok') === 0);
    $p->exec("CALL sp_dvojfaktor_zalozny_kod_pouzi($c,'" . h('neznamy') . "',@ok)");
    t('neznamy zalozny kod', (int)z($p, 'SELECT @ok') === 0);
    $p->exec("CALL sp_dvojfaktor_zalozny_kod_pouzi($b,'" . h('kod3') . "',@ok)");
    t('cudzi zalozny kod', (int)z($p, 'SELECT @ok') === 0);
    t('zostava 9', (int)z($p, "CALL sp_dvojfaktor_zalozne_kody_pocet($c)") === 9);

    // --- dovercive zariadenia
    t('pridaj: bez 2FA zamietnute', str_contains(ch($p, "CALL sp_dovercive_zariadenie_pridaj($b,'" . h('z0') . "','x')"), 'PRISTUP_ZAMIETNUTY'));
    t('pridaj: zly hash', str_contains(ch($p, "CALL sp_dovercive_zariadenie_pridaj($c,'zly','x')"), 'NEPLATNA_HODNOTA'));
    t('pridaj: bezny pouzivatel', ch($p, "CALL sp_dovercive_zariadenie_pridaj($c,'" . h('z1') . "','Test PC')") === '');
    $dni = (int)z($p, "SELECT DATEDIFF(platne_do, NOW()) FROM dovercive_zariadenia WHERE id_pouzivatelia=$c");
    t("bezny pouzivatel 29-30 dni (je $dni)", $dni >= 29 && $dni <= 30);
    t('pridaj: admin', ch($p, "CALL sp_dovercive_zariadenie_pridaj($adm,'" . h('za') . "','Admin PC')") === '');
    $dnia = (int)z($p, "SELECT DATEDIFF(platne_do, NOW()) FROM dovercive_zariadenia WHERE id_pouzivatelia=$adm ORDER BY id DESC LIMIT 1");
    t("admin 6-7 dni (je $dnia)", $dnia >= 6 && $dnia <= 7);
    $p->exec("CALL sp_dovercive_zariadenie_over($c,'" . h('z1') . "',@ok)");
    t('over platne', (int)z($p, 'SELECT @ok') === 1);
    $p->exec("CALL sp_dovercive_zariadenie_over($c,'" . h('nie') . "',@ok)");
    t('over zly token', (int)z($p, 'SELECT @ok') === 0);
    $p->exec("CALL sp_dovercive_zariadenie_over($adm,'" . h('z1') . "',@ok)");
    t('over cudzi token', (int)z($p, 'SELECT @ok') === 0);
    $p->exec("UPDATE pouzivatelia SET heslo_zmenene_o = NOW() + INTERVAL 5 SECOND WHERE id=$c");
    $p->exec("CALL sp_dovercive_zariadenie_over($c,'" . h('z1') . "',@ok)");
    t('po zmene hesla neplati', (int)z($p, 'SELECT @ok') === 0);
    $p->exec("UPDATE pouzivatelia SET heslo_zmenene_o = NULL WHERE id=$c");
    $p->exec("CALL sp_dovercive_zariadenie_over($c,'" . h('z1') . "',@ok)");
    t('opat platne po vrateni', (int)z($p, 'SELECT @ok') === 1);
    $p->exec("UPDATE pouzivatelia SET aktivny = 0 WHERE id=$c");
    $p->exec("CALL sp_dovercive_zariadenie_over($c,'" . h('z1') . "',@ok)");
    t('neaktivny ucet neplati', (int)z($p, 'SELECT @ok') === 0);
    $p->exec("UPDATE pouzivatelia SET aktivny = 1 WHERE id=$c");
    $p->exec("UPDATE dovercive_zariadenia SET platne_do = NOW() - INTERVAL 1 SECOND WHERE id_pouzivatelia=$c");
    $p->exec("CALL sp_dovercive_zariadenie_over($c,'" . h('z1') . "',@ok)");
    t('expirovane neplati', (int)z($p, 'SELECT @ok') === 0);
    // limit zariadeni z nastaveni
    $p->exec("UPDATE nastavenia SET hodnota = 2 WHERE kod='dovercive_max_zariadeni'");
    foreach (['l1','l2','l3'] as $x) { $p->exec("CALL sp_dovercive_zariadenie_pridaj($c,'" . h($x) . "','x')"); }
    t('limit 2 zariadenia z nastaveni', (int)z($p, "SELECT COUNT(*) FROM dovercive_zariadenia WHERE id_pouzivatelia=$c AND zrusene_o IS NULL AND platne_do > NOW()") === 2);
    $p->exec("CALL sp_dovercive_zariadenia_zrus($c)");
    $p->exec("CALL sp_dovercive_zariadenie_over($c,'" . h('l3') . "',@ok)");
    t('po zruseni neplati', (int)z($p, 'SELECT @ok') === 0);
    t('audit pridaj/zrus', (int)z($p, "SELECT COUNT(*) FROM audit_zmien WHERE akcia IN ('dvojfaktor.zapamataj_zariadenie','dvojfaktor.zrus_zariadenia') AND id_pouzivatelia_konajuci=$c") >= 4);
    $p->exec("CALL sp_dvojfaktor_zapni($c,$taj,$krok,$json)") ;
} catch (Throwable $x) {
    if (!str_contains($x->getMessage(), 'DVOJFAKTOR_UZ_ZAPNUTY')) { $zle++; echo "VYNIMKA: " . $x->getMessage() . "\n"; }
}
$p->rollBack();
t('po ROLLBACK 14 nastaveni, bez testovych uctov', (int)z($p, 'SELECT COUNT(*) FROM nastavenia') === 14 && (int)z($p, "SELECT COUNT(*) FROM pouzivatelia WHERE prihlasovacie_meno LIKE 't012_%'") === 0);
t('po ROLLBACK hodnota hesla znova 15', (int)z($p, "SELECT fn_nastavenie('heslo_min_dlzka')") === 15);
echo "Vysledok: $ok OK, $zle chyb\n";
exit($zle === 0 ? 0 : 1);