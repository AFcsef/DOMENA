<?php
// Test SQL 011 (overovacie tokeny, TOTP krok, heslo, relacia). Všetko v transakcii, na konci ROLLBACK.
$e = [];
foreach (file('D:/.env/.env', FILE_IGNORE_NEW_LINES | FILE_SKIP_EMPTY_LINES) as $r) {
    if ($r[0] === '#' || !str_contains($r, '=')) continue;
    [$k, $v] = explode('=', $r, 2); $e[trim($k)] = trim($v, " \"'");
}
$p = new PDO("mysql:host={$e['DB_HOST']};port=" . ($e['DB_PORT'] ?? 3306) . ";dbname={$e['DB_NAME']};charset=utf8mb4", $e['DB_USER'], $e['DB_PASSWORD'], [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION]);
$ok = 0; $zle = 0;
function t(string $n, bool $v): void { global $ok, $zle; if ($v) { $ok++; } else { $zle++; echo "CHYBA: $n\n"; } }
function chyba(PDO $p, string $sql, array $a = []): string { try { $s = $p->prepare($sql); $s->execute($a); $s->closeCursor(); return ''; } catch (PDOException $x) { return $x->errorInfo[2] ?? $x->getMessage(); } }
function h(string $s): string { return hash('sha256', $s); }
function zisti(PDO $p, string $sql, array $a = []) { $s = $p->prepare($sql); $s->execute($a); $r = $s->fetchColumn(); $s->closeCursor(); return $r; }
$hash = '$argon2id$v=19$m=19456,t=2,p=1$' . str_repeat('A', 60);
$hash2 = '$argon2id$v=19$m=19456,t=2,p=1$' . str_repeat('B', 60);

$p->beginTransaction();
try {
    // príprava (len v tejto transakcii)
    $p->exec("INSERT INTO pouzivatelia (prihlasovacie_meno, email, email_overeny_o, heslo_hash, dvojfaktor_zapnuty, neuspesne_prihlasenia, zamknuty_do) VALUES ('t011_a','t011_a@test.invalid',NOW(),'$hash',1,5,NOW() + INTERVAL 1 HOUR)");
    $a = (int)$p->lastInsertId();
    $p->exec("INSERT INTO pouzivatelia (prihlasovacie_meno, email, heslo_hash) VALUES ('t011_b','t011_b@test.invalid','$hash')");
    $b = (int)$p->lastInsertId();
    $p->exec("INSERT INTO pouzivatelia (prihlasovacie_meno, email, email_overeny_o, heslo_hash) VALUES ('t011_c','t011_c@test.invalid',NOW(),'$hash')");
    $c = (int)$p->lastInsertId();

    // --- sp_pozvanky_prijmi
    $p->exec("INSERT INTO pozvanky (email, meno_pozvaneho, id_pouzivatelia_pozval, token_hash, platne_do) VALUES ('t011_d@test.invalid','D Test',$a,'" . h('poz1') . "',NOW() + INTERVAL 1 DAY)");
    $p->exec("CALL sp_pozvanky_prijmi('" . h('poz1') . "','t011_d','$hash','" . h('reg1') . "',0,@d)");
    $d = (int)$p->query('SELECT @d')->fetchColumn();
    t('prijmi vytvori ucet', $d > 0);
    t('email neoverený po registrácii', zisti($p, 'SELECT email_overeny_o IS NULL FROM pouzivatelia WHERE id=?', [$d]) == 1);
    t('token registracia vznikol (24 h)', zisti($p, "SELECT COUNT(*) FROM overovacie_tokeny WHERE id_pouzivatelia=? AND ucel='registracia' AND pouzity_o IS NULL AND platne_do > NOW() + INTERVAL 23 HOUR", [$d]) == 1);
    t('pozvanka druhy raz zlyha', str_contains(chyba($p, "CALL sp_pozvanky_prijmi('" . h('poz1') . "','t011_e','$hash','" . h('reg2') . "',0,@x)"), 'POZVANKA_NEPLATNA'));
    t('prijmi bez overovacieho hashu zlyha', str_contains(chyba($p, "CALL sp_pozvanky_prijmi('" . h('poz1') . "','t011_e','$hash','zly',0,@x)"), 'POZVANKA_NEPLATNA'));

    // --- sp_overovacie_tokeny_over (registracia)
    $p->exec("CALL sp_overovacie_tokeny_over('" . h('reg1') . "',@u,@i)");
    t('over: ucel registracia', $p->query('SELECT @u')->fetchColumn() === 'registracia' && (int)$p->query('SELECT @i')->fetchColumn() === $d);
    t('over nastavil email_overeny_o', zisti($p, 'SELECT email_overeny_o IS NOT NULL FROM pouzivatelia WHERE id=?', [$d]) == 1);
    t('over druhy raz zlyha', str_contains(chyba($p, "CALL sp_overovacie_tokeny_over('" . h('reg1') . "',@u,@i)"), 'TOKEN_NEPLATNY'));
    $p->exec("INSERT INTO overovacie_tokeny (id_pouzivatelia, ucel, token_hash, platne_do) VALUES ($b,'registracia','" . h('exp') . "',NOW() - INTERVAL 1 MINUTE)");
    t('over expirovany zlyha', str_contains(chyba($p, "CALL sp_overovacie_tokeny_over('" . h('exp') . "',@u,@i)"), 'TOKEN_NEPLATNY'));
    t('over zly format', str_contains(chyba($p, "CALL sp_overovacie_tokeny_over('zly',@u,@i)"), 'NEPLATNA_HODNOTA'));

    // --- sp_overovacie_tokeny_poziadaj
    $p->exec("CALL sp_overovacie_tokeny_poziadaj('nikto@test.invalid','reset_hesla','" . h('p0') . "',@i)");
    t('poziadaj: neznamy email = NULL bez chyby', $p->query('SELECT @i')->fetchColumn() === null);
    $p->exec("CALL sp_overovacie_tokeny_poziadaj('t011_c@test.invalid','registracia','" . h('p1') . "',@i)");
    t('poziadaj: registracia pre overeny = NULL', $p->query('SELECT @i')->fetchColumn() === null);
    $p->exec("CALL sp_overovacie_tokeny_poziadaj('t011_b@test.invalid','reset_hesla','" . h('p2') . "',@i)");
    t('poziadaj: reset pre neoverený = NULL', $p->query('SELECT @i')->fetchColumn() === null);
    $p->exec("CALL sp_overovacie_tokeny_poziadaj('T011_B@test.invalid','registracia','" . h('p3') . "',@i)");
    t('poziadaj: registracia pre neoverený = id (aj velke pismena)', (int)$p->query('SELECT @i')->fetchColumn() === $b);
    $p->exec("CALL sp_overovacie_tokeny_poziadaj('t011_c@test.invalid','reset_hesla','" . h('r1') . "',@i)");
    t('poziadaj: reset pre overený = id', (int)$p->query('SELECT @i')->fetchColumn() === $c);
    $p->exec("CALL sp_overovacie_tokeny_poziadaj('t011_c@test.invalid','reset_hesla','" . h('r2') . "',@i)");
    t('novy token zneplatnil stary', zisti($p, "SELECT platne_do <= NOW() FROM overovacie_tokeny WHERE token_hash=?", [h('r1')]) == 1);
    t('reset platí cca 30 min', zisti($p, "SELECT platne_do <= NOW() + INTERVAL 31 MINUTE AND platne_do > NOW() + INTERVAL 28 MINUTE FROM overovacie_tokeny WHERE token_hash=?", [h('r2')]) == 1);
    $p->exec("CALL sp_overovacie_tokeny_poziadaj('t011_c@test.invalid','reset_hesla','" . h('r3') . "',@i)");
    $p->exec("CALL sp_overovacie_tokeny_poziadaj('t011_c@test.invalid','reset_hesla','" . h('r4') . "',@i)");
    t('limit 3 za hodinu: štvrtý = NULL', $p->query('SELECT @i')->fetchColumn() === null);
    t('limit: štvrtý token nevznikol', zisti($p, "SELECT COUNT(*) FROM overovacie_tokeny WHERE token_hash=?", [h('r4')]) == 0);
    t('poziadaj: zly ucel', str_contains(chyba($p, "CALL sp_overovacie_tokeny_poziadaj('t011_c@test.invalid','zmena_emailu','" . h('p9') . "',@i)"), 'NEPLATNA_HODNOTA'));

    // --- sp_pouzivatelia_heslo_reset (platný token r3 je posledný platný)
    t('reset zlý hash', str_contains(chyba($p, "CALL sp_pouzivatelia_heslo_reset('" . h('r3') . "','zly')"), 'NEPLATNY_HASH'));
    $p->exec("CALL sp_pouzivatelia_heslo_reset('" . h('r3') . "','$hash2')");
    t('reset zmenil heslo a nastavil heslo_zmenene_o', zisti($p, 'SELECT heslo_hash=? AND heslo_zmenene_o IS NOT NULL FROM pouzivatelia WHERE id=?', [$hash2, $c]) == 1);
    t('reset druhy raz zlyha', str_contains(chyba($p, "CALL sp_pouzivatelia_heslo_reset('" . h('r3') . "','$hash')"), 'TOKEN_NEPLATNY'));
    t('reset starym (zneplatnenym) tokenom zlyha', str_contains(chyba($p, "CALL sp_pouzivatelia_heslo_reset('" . h('r2') . "','$hash')"), 'TOKEN_NEPLATNY'));
    $p->exec("INSERT INTO overovacie_tokeny (id_pouzivatelia, ucel, token_hash, platne_do) VALUES ($b,'reset_hesla','" . h('rb') . "',NOW() + INTERVAL 10 MINUTE)");
    t('reset pre neoverený email zlyha', str_contains(chyba($p, "CALL sp_pouzivatelia_heslo_reset('" . h('rb') . "','$hash')"), 'TOKEN_NEPLATNY'));
    t('reset tokenom iného účelu zlyha', str_contains(chyba($p, "CALL sp_pouzivatelia_heslo_reset('" . h('p3') . "','$hash')"), 'TOKEN_NEPLATNY'));
    // reset vynuluje zamknutie (používateľ a mal zamknutie)
    $p->exec("CALL sp_overovacie_tokeny_poziadaj('t011_a@test.invalid','reset_hesla','" . h('ra') . "',@i)");
    $p->exec("CALL sp_pouzivatelia_heslo_reset('" . h('ra') . "','$hash2')");
    t('reset vynuloval zamknutie, 2FA ostalo', zisti($p, 'SELECT neuspesne_prihlasenia=0 AND zamknuty_do IS NULL AND dvojfaktor_zapnuty=1 FROM pouzivatelia WHERE id=?', [$a]) == 1);

    // --- sp_pouzivatelia_heslo_zmen
    $p->exec("CALL sp_pouzivatelia_heslo_zmen($c,'$hash')");
    t('heslo_zmen OK', zisti($p, 'SELECT heslo_hash=? FROM pouzivatelia WHERE id=?', [$hash, $c]) == 1);
    t('heslo_zmen pre neoverený = PRISTUP_ZAMIETNUTY', str_contains(chyba($p, "CALL sp_pouzivatelia_heslo_zmen($b,'$hash2')"), 'PRISTUP_ZAMIETNUTY'));
    t('heslo_zmen zlý hash', str_contains(chyba($p, "CALL sp_pouzivatelia_heslo_zmen($c,'abc')"), 'NEPLATNY_HASH'));
    t('audit heslo_zmen bez hodnoty hesla', zisti($p, "SELECT COUNT(*) FROM audit_zmien WHERE akcia='pouzivatelia.heslo_zmen' AND zmeny='heslo_hash' AND id_pouzivatelia_konajuci=?", [$c]) == 1);

    // --- sp_pouzivatelia_email_zmen_ziadost + over zmena_emailu
    $p->exec("CALL sp_pouzivatelia_email_zmen_ziadost($c,'t011_novy@test.invalid','" . h('z1') . "',NULL,@v)");
    t('zmena emailu: žiadosť vytvorená', (int)$p->query('SELECT @v')->fetchColumn() === 1);
    t('starý e-mail platí do potvrdenia', zisti($p, 'SELECT email FROM pouzivatelia WHERE id=?', [$c]) === 't011_c@test.invalid');
    $p->exec("CALL sp_pouzivatelia_email_zmen_ziadost($c,'t011_a@test.invalid','" . h('z2') . "',NULL,@v)");
    t('zmena na existujúci e-mail: p_vytvorene = 2 (obsadený) bez chyby', (int)$p->query('SELECT @v')->fetchColumn() === 2);
    t('žiadosť neoverený účet = PRISTUP_ZAMIETNUTY', str_contains(chyba($p, "CALL sp_pouzivatelia_email_zmen_ziadost($b,'x011@test.invalid','" . h('z3') . "',NULL,@v)"), 'PRISTUP_ZAMIETNUTY'));
    $p->exec("CALL sp_overovacie_tokeny_over('" . h('z1') . "',@u,@i)");
    t('over zmena_emailu zmenil e-mail', $p->query('SELECT @u')->fetchColumn() === 'zmena_emailu' && zisti($p, 'SELECT email FROM pouzivatelia WHERE id=?', [$c]) === 't011_novy@test.invalid');
    // kolízia: token na e-mail, ktorý medzitým niekto obsadil
    $p->exec("INSERT INTO overovacie_tokeny (id_pouzivatelia, ucel, email, token_hash, platne_do) VALUES ($c,'zmena_emailu','t011_a@test.invalid','" . h('z4') . "',NOW() + INTERVAL 1 HOUR)");
    t('over zmena na obsadený e-mail = POUZIVATEL_EXISTUJE', str_contains(chyba($p, "CALL sp_overovacie_tokeny_over('" . h('z4') . "',@u,@i)"), 'POUZIVATEL_EXISTUJE'));

    // --- sp_pouzivatelia_totp_krok (používateľ a má 2FA zapnuté)
    $kroky = [[100, 1], [100, 0], [99, 0], [101, 1]];
    foreach ($kroky as [$k, $cakane]) {
        $p->exec("CALL sp_pouzivatelia_totp_krok($a,$k,@o)");
        t("totp krok $k -> $cakane", (int)$p->query('SELECT @o')->fetchColumn() === $cakane);
    }
    $p->exec("CALL sp_pouzivatelia_totp_krok($b,500,@o)");
    t('totp krok bez zapnutého 2FA = 0', (int)$p->query('SELECT @o')->fetchColumn() === 0);
    t('totp krok 0 = NEPLATNA_HODNOTA', str_contains(chyba($p, "CALL sp_pouzivatelia_totp_krok($a,0,@o)"), 'NEPLATNA_HODNOTA'));
    t('audit opakovaného TOTP kódu', zisti($p, "SELECT COUNT(*) FROM audit_zmien WHERE akcia='dvojfaktor.opakovany_kod' AND id_objektu=?", [$a]) >= 2);

    // --- sp_pouzivatelia_relacia_platna
    $zac = time() + 1;
    $platna = fn(int $id, int $z) => (int)zisti($p, 'CALL sp_pouzivatelia_relacia_platna(?,?)', [$id, $z]);
    t('relacia: aktívny, bez zmeny hesla = 1', $platna($b, time() - 3600) === 1);
    t('relacia: starsia ako zmena hesla = 0', $platna($c, time() - 3600) === 0);
    t('relacia: novsia ako zmena hesla = 1', $platna($c, $zac) === 1);
    $p->exec("UPDATE pouzivatelia SET aktivny=0 WHERE id=$b");
    t('relacia: deaktivovaný = 0', $platna($b, $zac) === 0);
    t('relacia: neexistujúci = 0', $platna(999999999, $zac) === 0);
} finally {
    $p->rollBack();
}
$zostalo = (int)zisti($p, "SELECT COUNT(*) FROM pouzivatelia WHERE prihlasovacie_meno LIKE 't011\\_%'");
$tok = (int)zisti($p, 'SELECT COUNT(*) FROM overovacie_tokeny');
t('po ROLLBACK nezostali testovacie účty', $zostalo === 0);
t('po ROLLBACK je tabuľka tokenov prázdna', $tok === 0);
echo "OK: $ok, CHYB: $zle\n";
