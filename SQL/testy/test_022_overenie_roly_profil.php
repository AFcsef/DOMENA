<?php
// Test SQL 022: overenie podla roly, cakajuca rola, vypnutie 2FA, profil. Vsetko v transakcii, na konci ROLLBACK.
$e = [];
foreach (file('D:/.env/.env', FILE_IGNORE_NEW_LINES | FILE_SKIP_EMPTY_LINES) as $r) {
    if ($r[0] === '#' || !str_contains($r, '=')) continue;
    [$k, $v] = explode('=', $r, 2); $e[trim($k)] = trim($v, " \"'");
}
$p = new PDO("mysql:host={$e['DB_HOST']};port=" . ($e['DB_PORT'] ?? 3306) . ";dbname={$e['DB_NAME']};charset=utf8mb4", $e['DB_USER'], $e['DB_PASSWORD'], [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION]);
$ok = 0; $zle = 0;
function t(string $n, bool $v): void { global $ok, $zle; if ($v) { $ok++; } else { $zle++; echo "CHYBA: $n\n"; } }
function ch(string $sql): string { global $p; try { $s = $p->query($sql); if ($s) { $s->closeCursor(); } return ''; } catch (PDOException $x) { return $x->errorInfo[2] ?? $x->getMessage(); } }
function z(string $sql) { global $p; $s = $p->query($sql); $r = $s->fetchColumn(); $s->closeCursor(); return $r; }
function rows(string $sql): array { global $p; $s = $p->query($sql); $r = $s->fetchAll(PDO::FETCH_ASSOC); $s->closeCursor(); return $r; }
$hash = '$argon2id$v=19$m=19456,t=2,p=1$' . str_repeat('A', 60);
$krok = intdiv(time(), 30);
function K(int ...$ids): int { global $p, $krok; $p->exec('UPDATE pouzivatelia SET dvojfaktor_posledny_krok = NULL WHERE id IN (' . implode(',', $ids) . ')'); return $krok; }
function role(int $u): string { return (string)z("SELECT GROUP_CONCAT(CONCAT(r.kod, IF(ur.id_role_nahradza IS NULL,'','*')) ORDER BY r.kod) FROM pouzivatelia_role ur JOIN role r ON r.id=ur.id_role WHERE ur.id_pouzivatelia=$u"); }
function pravo(int $u, string $k): int { return (int)z("SELECT fn_ma_pravo($u,'$k')"); }
function kod(int $u, int $i): string { return hash('sha256', "k$u-$i"); }
function zapni(int $u): string { $kody = json_encode(array_map(fn($i) => kod($u, $i), range(0, 9))); return ch("CALL sp_dvojfaktor_zapni($u,'" . str_repeat('A', 60) . "'," . K($u) . ",'$kody')"); }
$stav = fn() => implode(',', [z('SELECT COUNT(*) FROM role'), z('SELECT COUNT(*) FROM pouzivatelia_role'), z('SELECT COUNT(*) FROM pouzivatelia'), z('SELECT COUNT(*) FROM pouzivatelia_prava'), z('SELECT COUNT(*) FROM audit_zmien')]);
$pred = $stav();
$p->beginTransaction();
try {
    $id = [];
    foreach (['sp', 'u', 'v', 'a'] as $m) { $p->exec("INSERT INTO pouzivatelia (prihlasovacie_meno,email,email_overeny_o,heslo_hash) VALUES ('t22_$m','t22_$m@test.invalid',NOW(),'$hash')"); $id[$m] = (int)$p->lastInsertId(); }
    ['sp' => $sp, 'u' => $u, 'v' => $v, 'a' => $a] = $id;
    $p->exec("UPDATE pouzivatelia SET dvojfaktor_zapnuty=1 WHERE id=$sp");
    $p->exec("INSERT INTO pouzivatelia_prava (id_pouzivatelia,id_prava,povolene) SELECT $sp,id,1 FROM prava WHERE kod IN ('pouzivatelia.spravovat','pouzivatelia.zobrazit')");
    $p->exec("INSERT INTO role (kod,nazov) VALUES ('t22_nizka','Nizka'),('t22_vysoka','Vysoka'),('t22_ina','Ina')");
    foreach (['nizka', 'vysoka', 'ina'] as $m) { $R[$m] = (int)z("SELECT id FROM role WHERE kod='t22_$m'"); }
    $R['admin'] = (int)z("SELECT id FROM role WHERE kod='admin'");
    $p->exec("INSERT INTO role_prava (id_role,id_prava) SELECT {$R['nizka']},id FROM prava WHERE kod='texty.vidi'");
    $p->exec("INSERT INTO role_prava (id_role,id_prava) SELECT {$R['vysoka']},id FROM prava WHERE kod='texty.upravit'");
    $p->exec("INSERT INTO pouzivatelia_role (id_pouzivatelia,id_role) VALUES ($u,{$R['nizka']}),($v,{$R['vysoka']}),($a,{$R['admin']}),($sp,{$R['admin']})");
    $vym = fn(int $kto, int $z, int $na): string => ch("CALL sp_pouzivatelia_role_vymen($sp,$kto,$z,$na," . K($sp) . ')');
    $over = fn(int $r, string $o): string => ch("CALL sp_role_overenie_nastav($sp,$r,'$o',(SELECT verzia FROM role WHERE id=$r)," . K($sp) . ')');

    t('nastav: admin rola chranena', $over($R['admin'], 'aplikacia') === 'ROLA_CHRANENA');
    t('nastav: CHECK nepusti admin na ziadne', ch("UPDATE role SET overenie='ziadne' WHERE kod='admin'") !== '');
    t('nastav: email zatial odmietnuty', $over($R['vysoka'], 'email') === 'NEPLATNA_HODNOTA');
    t('nastav: bez kodu odmietnute', ch("CALL sp_role_overenie_nastav($sp,{$R['vysoka']},'aplikacia',1,NULL)") === 'OVERENIE_2FA');
    t('nastav: bez prava odmietnute', ch("CALL sp_role_overenie_nastav($u,{$R['vysoka']},'aplikacia',1,$krok)") === 'PRISTUP_ZAMIETNUTY');
    t('pred nastavenim ma drzitel pravo', pravo($v, 'texty.upravit') === 1);
    t('nastav: aplikacia prejde', $over($R['vysoka'], 'aplikacia') === '' && z("SELECT overenie FROM role WHERE id={$R['vysoka']}") === 'aplikacia');
    t('existujuci drzitel bez 2FA prava roly nema', pravo($v, 'texty.upravit') === 0);
    t('admin bez 2FA nema prava, s 2FA ma', pravo($a, 'pouzivatelia.zobrazit') === 0 && zapni($a) === '' && pravo($a, 'pouzivatelia.zobrazit') === 1);
    t('admin vypnutie 2FA = DVOJFAKTOR_POVINNY', ch("CALL sp_dvojfaktor_vypni($a," . K($a) . ",NULL)") === 'DVOJFAKTOR_POVINNY');

    t('zvysenie bez 2FA: povodna ostava, nova caka', $vym($u, $R['nizka'], $R['vysoka']) === '' && role($u) === 't22_nizka,t22_vysoka*');
    t('caka: povodne pravo plati, nove nie', pravo($u, 'texty.vidi') === 1 && pravo($u, 'texty.upravit') === 0);
    $rz = array_column(rows("CALL sp_pouzivatelia_role_zoznam($u,$u)"), 'obmedzena', 'kod');
    t('zoznam roli hlasi obmedzenu', (int)$rz['t22_vysoka'] === 1 && (int)$rz['t22_nizka'] === 0);
    $pr = rows("CALL sp_pouzivatelia_vyber_podla_id($u,$u)")[0];
    t('profil: vyzadovane aplikacia, nie admin', $pr['vyzadovane_overenie'] === 'aplikacia' && (int)$pr['je_admin'] === 0);
    t('rovnaka cakajuca znova = UZ_PRIRADENA', $vym($u, $R['nizka'], $R['vysoka']) === 'UZ_PRIRADENA');
    t('zrusenie cakajucej zmeny', $vym($u, $R['vysoka'], $R['nizka']) === '' && role($u) === 't22_nizka');
    $vym($u, $R['nizka'], $R['vysoka']);
    t('cakajuca vymenena za beznu rolu', $vym($u, $R['vysoka'], $R['ina']) === '' && role($u) === 't22_ina');
    $vym($u, $R['ina'], $R['nizka']); $vym($u, $R['nizka'], $R['vysoka']);
    t('zapnutie 2FA dokonci vymenu', zapni($u) === '' && role($u) === 't22_vysoka' && pravo($u, 'texty.upravit') === 1 && pravo($u, 'texty.vidi') === 0);
    t('dokoncenie je v audite', (int)z("SELECT COUNT(*) FROM audit_zmien WHERE akcia='pouzivatelia.role_dokonci' AND id_objektu=$u") === 1);
    t('kym rola vyzaduje, 2FA sa neda vypnut', ch("CALL sp_dvojfaktor_vypni($u," . K($u) . ",NULL)") === 'DVOJFAKTOR_POVINNY');
    t('znizenie: 2FA ostava zapnute', $vym($u, $R['vysoka'], $R['nizka']) === '' && role($u) === 't22_nizka' && (int)z("SELECT dvojfaktor_zapnuty FROM pouzivatelia WHERE id=$u") === 1);
    t('zvysenie s 2FA plati hned', $vym($u, $R['nizka'], $R['vysoka']) === '' && role($u) === 't22_vysoka'); $vym($u, $R['vysoka'], $R['nizka']);
    t('vypni: ziaden alebo oba kody odmietnute', ch("CALL sp_dvojfaktor_vypni($u,NULL,NULL)") === 'NEPLATNA_HODNOTA' && ch("CALL sp_dvojfaktor_vypni($u,$krok,'" . kod($u, 1) . "')") === 'NEPLATNA_HODNOTA');
    t('vypni: zly zalozny kod', ch("CALL sp_dvojfaktor_vypni($u,NULL,'" . hash('sha256', 'zle') . "')") === 'OVERENIE_2FA');
    t('vypni: stary krok', ch("CALL sp_dvojfaktor_vypni($u," . (K($u) - 5) . ',NULL)') === 'OVERENIE_2FA');
    t('vypni: zaloznym kodom prejde a vsetko zmaze', ch("CALL sp_dvojfaktor_vypni($u,NULL,'" . kod($u, 1) . "')") === '' && z("SELECT CONCAT(dvojfaktor_zapnuty, IFNULL(dvojfaktor_tajomstvo,'-')) FROM pouzivatelia WHERE id=$u") === '0-' && (int)z("SELECT COUNT(*) FROM zalozne_kody WHERE id_pouzivatelia=$u") === 0);
    t('vypni: ked uz je vypnute', ch("CALL sp_dvojfaktor_vypni($u,$krok,NULL)") === 'PRISTUP_ZAMIETNUTY');
    t('znova zapnut a vypnut krokom', zapni($u) === '' && ch("CALL sp_dvojfaktor_vypni($u," . K($u) . ',NULL)') === '');
    $vym($u, $R['nizka'], $R['vysoka']);
    t('uvolnenie roly dokonci cakajuce vymeny', role($u) === 't22_nizka,t22_vysoka*' && $over($R['vysoka'], 'ziadne') === '' && role($u) === 't22_vysoka' && pravo($u, 'texty.upravit') === 1);

    // posledny spravca: cakajuci spravca sa nerata
    t('povysenie na spravcu bez 2FA caka', $vym($u, $R['vysoka'], $R['admin']) === '' && role($u) === 'admin*,t22_vysoka');
    $p->exec("UPDATE pouzivatelia_role ur JOIN role r ON r.id=ur.id_role SET ur.platne_do=NOW() - INTERVAL 1 DAY WHERE r.kod='admin' AND ur.id_pouzivatelia NOT IN ($a,$u)");
    t('bez dalsieho platneho spravcu admin rolu neodoberie nikto iny', $vym($a, $R['admin'], $R['nizka']) === 'PRISTUP_ZAMIETNUTY');
    zapni($u);
    t('po zapnuti 2FA je z cakajuceho spravca', ch("CALL sp_pouzivatelia_role_vymen($u,$a,{$R['admin']},{$R['nizka']}," . K($u) . ')') === '');

    // profil a e-mail
    t('profil: meno sa orezava a ulozi', ch("CALL sp_profil_zmen($v,'  Janka Ž.  ')") === '' && z("SELECT zobrazene_meno FROM pouzivatelia WHERE id=$v") === 'Janka Ž.');
    t('profil: 81 znakov a riadkovy zlom odmietnute', ch("CALL sp_profil_zmen($v,'" . str_repeat('a', 81) . "')") === 'NEPLATNA_HODNOTA' && ch("CALL sp_profil_zmen($v,'a\\nb')") === 'NEPLATNA_HODNOTA');
    t('profil: prazdne = NULL', ch("CALL sp_profil_zmen($v,'')") === '' && z("SELECT zobrazene_meno FROM pouzivatelia WHERE id=$v") === null);
    $h = fn(string $x) => hash('sha256', $x);
    t('e-mail: s 2FA bez kodu odmietnuty', ch("CALL sp_pouzivatelia_email_zmen_ziadost($u,'t22_n@test.invalid','" . $h('e1') . "',NULL,@o)") === 'OVERENIE_2FA');
    t('e-mail: s 2FA a kodom prejde', ch("CALL sp_pouzivatelia_email_zmen_ziadost($u,'t22_n@test.invalid','" . $h('e2') . "'," . K($u) . ',@o)') === '' && (int)z('SELECT @o') === 1);
    ch("CALL sp_overovacie_tokeny_poziadaj('t22_u@test.invalid','reset_hesla','" . $h('r1') . "',@r)");
    t('e-mail: potvrdenie zmeni adresu a zrusi stary odkaz na heslo', ch("CALL sp_overovacie_tokeny_over('" . $h('e2') . "',@x,@y)") === '' && z("SELECT email FROM pouzivatelia WHERE id=$u") === 't22_n@test.invalid' && ch("CALL sp_pouzivatelia_heslo_reset('" . $h('r1') . "','$hash')") === 'TOKEN_NEPLATNY');
} catch (Throwable $x) {
    $zle++; echo 'VYNIMKA: ' . $x->getMessage() . ' r. ' . $x->getLine() . "\n";
}
$p->rollBack();
t('po ROLLBACK je stav DB rovnaky', $pred === $stav());
echo "Vysledok: $ok OK, $zle chyb\n";
exit($zle > 0 ? 1 : 0);