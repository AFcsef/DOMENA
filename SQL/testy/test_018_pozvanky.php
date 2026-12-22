<?php
// Test SQL 018 (pozvanky). Vsetko v transakcii, na konci ROLLBACK.
$e = [];
foreach (file('D:/.env/.env', FILE_IGNORE_NEW_LINES | FILE_SKIP_EMPTY_LINES) as $r) {
    if ($r[0] === '#' || !str_contains($r, '=')) continue;
    [$k, $v] = explode('=', $r, 2); $e[trim($k)] = trim($v, " \"'");
}
$p = new PDO("mysql:host={$e['DB_HOST']};port=" . ($e['DB_PORT'] ?? 3306) . ";dbname={$e['DB_NAME']};charset=utf8mb4", $e['DB_USER'], $e['DB_PASSWORD'], [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION]);
$ok = 0; $zle = 0;
function t(string $n, bool $v): void { global $ok, $zle; if ($v) { $ok++; } else { $zle++; echo "CHYBA: $n\n"; } }
function ch(string $sql, array $a = []): string { global $p; try { $s = $p->prepare($sql); $s->execute($a); $s->closeCursor(); return ''; } catch (PDOException $x) { return $x->errorInfo[2] ?? $x->getMessage(); } }
function rows(string $sql, array $a = []): array { global $p; $s = $p->prepare($sql); $s->execute($a); $r = $s->fetchAll(PDO::FETCH_ASSOC); $s->closeCursor(); return $r; }
function z(string $sql, array $a = []) { $r = rows($sql, $a); return $r ? reset($r[0]) : null; }
function tok(): string { return bin2hex(random_bytes(32)); }
function vytvor(int $kto, ?string $mail, ?string $meno = null, ?string $h = null): string { return ch('CALL sp_pozvanky_vytvor(?,?,?,?,@id)', [$kto, $mail, $meno, $h ?? tok()]); }
$hash = '$argon2id$v=19$m=19456,t=2,p=1$' . str_repeat('A', 60);
$stav = fn() => implode(',', [z('SELECT COUNT(*) FROM pozvanky'), z('SELECT COUNT(*) FROM pouzivatelia'), z('SELECT COUNT(*) FROM pouzivatelia_prava'), z('SELECT COUNT(*) FROM nastavenia'), z('SELECT COUNT(*) FROM texty')]);
$pred = $stav();
$admin2fa = (int)z("SELECT COALESCE(MIN(u.id),0) FROM pouzivatelia u JOIN pouzivatelia_role ur ON ur.id_pouzivatelia=u.id JOIN role r ON r.id=ur.id_role WHERE r.kod='admin' AND u.dvojfaktor_zapnuty=1");
if ($admin2fa === 0) { echo "PRESKOCENE: mimo transakcie (ziadny spravca s 2FA)\n"; } else t('mimo transakcie sa nova pozvanka odmietne', in_array(vytvor($admin2fa, 't18_x@test.invalid'), ['NEPLATNA_HODNOTA'], true));
$p->beginTransaction();
try {
    $id = [];
    foreach (['a', 'b', 'spravca', 'nic'] as $m) {
        $p->exec("INSERT INTO pouzivatelia (prihlasovacie_meno,email,email_overeny_o,heslo_hash) VALUES ('t18_$m','t18_$m@test.invalid',NOW(),'$hash')"); $id[$m] = (int)$p->lastInsertId();
    }
    $p->exec("INSERT INTO pouzivatelia_prava (id_pouzivatelia,id_prava,povolene) SELECT u.id,p.id,1 FROM prava p JOIN pouzivatelia u ON u.id IN ({$id['a']},{$id['b']},{$id['spravca']}) WHERE p.kod='pouzivatelia.pozyvat' OR (p.kod='pouzivatelia.spravovat' AND u.id={$id['spravca']})");
    [$a, $b, $sp, $nic] = [$id['a'], $id['b'], $id['spravca'], $id['nic']];
    t('bez prava: vytvor, zoznam, zrus zamietnute', vytvor($nic, 't18_1@test.invalid') === 'PRISTUP_ZAMIETNUTY' && ch('CALL sp_pozvanky_zoznam(?,1,20)', [$nic]) === 'PRISTUP_ZAMIETNUTY' && ch('CALL sp_pozvanky_zrus(?,1)', [$nic]) === 'PRISTUP_ZAMIETNUTY');
    t('zamietnutia su v audite (3)', (int)z("SELECT COUNT(*) FROM audit_zmien WHERE id_pouzivatelia_konajuci=? AND uspesne=0 AND objekt='pozvanky'", [$nic]) === 3);
    t('konajuci NULL zamietnuty', ch('CALL sp_pozvanky_zoznam(NULL,1,20)') === 'PRISTUP_ZAMIETNUTY');
    foreach (['zly', 'a@b', "a b@test.invalid", "x@test.invalid\r\nBcc: y@test.invalid", ''] as $m) t('neplatny e-mail: ' . json_encode($m), vytvor($a, $m) === 'NEPLATNY_EMAIL');
    t('e-mail NULL', vytvor($a, null) === 'NEPLATNY_EMAIL');
    t('zly hash a meno s koncom riadku', vytvor($a, 't18_1@test.invalid', null, 'zly') === 'NEPLATNA_HODNOTA' && vytvor($a, 't18_1@test.invalid', "Jan\nX") === 'NEPLATNA_HODNOTA');
    $h1 = tok();
    t('nova pozvanka', vytvor($a, '  T18_Novy@Test.invalid ', ' Ján ', $h1) === '');
    $i1 = (int)z('SELECT @id'); $r = rows('SELECT * FROM pozvanky WHERE id=?', [$i1])[0];
    t('ulozene: e-mail malymi, meno orezane, odoslana', $r['email'] === 't18_novy@test.invalid' && $r['meno_pozvaneho'] === 'Ján' && $r['stav'] === 'odoslana' && (int)$r['id_pouzivatelia_pozval'] === $a);
    t('platnost podla nastavenia (7 dni)', (int)z('SELECT ROUND(TIMESTAMPDIFF(MINUTE,NOW(),platne_do)/1440) FROM pozvanky WHERE id=?', [$i1]) === 7);
    t('audit bez e-mailu', z("SELECT zmeny FROM audit_zmien WHERE akcia='pozvanky.vytvor' AND id_objektu=?", [$i1]) === 'nova pozvanka');
    t('existujuci ucet a cudzia pozvanka: rovnaka chyba', vytvor($a, 't18_b@test.invalid') === 'POZVANKA_NEMOZNA' && vytvor($b, 't18_novy@test.invalid') === 'POZVANKA_NEMOZNA');
    $h2 = tok(); t('vlastna sa nahradi novou', vytvor($a, 't18_novy@test.invalid', null, $h2) === '' && z('SELECT stav FROM pozvanky WHERE id=?', [$i1]) === 'zrusena'); $i2 = (int)z('SELECT @id');
    $zo = rows('CALL sp_pozvanky_zoznam(?,1,20)', [$a]);
    t('zoznam: vlastne 2, najnovsia prva, bez hashu', count($zo) === 2 && (int)$zo[0]['id'] === $i2 && !array_key_exists('token_hash', $zo[0]) && $zo[0]['pozval'] === 't18_a');
    t('zoznam: iny nevidi, spravca vidi', count(rows('CALL sp_pozvanky_zoznam(?,1,20)', [$b])) === 0 && count(rows('CALL sp_pozvanky_zoznam(?,1,20)', [$sp])) >= 2);
    t('zrusit cudziu nejde, vyzera ako neexistujuca', ch('CALL sp_pozvanky_zrus(?,?)', [$b, $i2]) === 'POZVANKA_NEAKTIVNA' && ch('CALL sp_pozvanky_zrus(?,99999999)', [$b]) === 'POZVANKA_NEAKTIVNA' && ch('CALL sp_pozvanky_zrus(?,NULL)', [$b]) === 'POZVANKA_NEAKTIVNA');
    t('stara pozvanka po nahradeni neplati', ch('CALL sp_pozvanky_prijmi(?,?,?,?,0,@n)', [$h1, 't18_prijaty', $hash, tok()]) === 'POZVANKA_NEPLATNA');
    t('nova sa da prijat raz', ch('CALL sp_pozvanky_prijmi(?,?,?,?,0,@n)', [$h2, 't18_prijaty', $hash, tok()]) === '' && ch('CALL sp_pozvanky_prijmi(?,?,?,?,0,@n)', [$h2, 't18_druhy', $hash, tok()]) === 'POZVANKA_NEPLATNA');
    t('prijatu zrusit nejde', ch('CALL sp_pozvanky_zrus(?,?)', [$a, $i2]) === 'POZVANKA_NEAKTIVNA');
    vytvor($a, 't18_zrus@test.invalid'); $i3 = (int)z('SELECT @id');
    t('spravca zrusi cudziu + audit', ch('CALL sp_pozvanky_zrus(?,?)', [$sp, $i3]) === '' && z('SELECT stav FROM pozvanky WHERE id=?', [$i3]) === 'zrusena' && (int)z("SELECT COUNT(*) FROM audit_zmien WHERE akcia='pozvanky.zrus' AND uspesne=1 AND id_objektu=?", [$i3]) === 1);
    vytvor($a, 't18_vypr@test.invalid'); $i4 = (int)z('SELECT @id'); $p->exec("UPDATE pozvanky SET platne_do = NOW() - INTERVAL 1 MINUTE WHERE id=$i4");
    t('vyprsana sa zobrazi ako vyprsana a ina osoba smie pozvat znova', rows('CALL sp_pozvanky_zoznam(?,1,20)', [$a])[0]['stav'] === 'vyprsana' && vytvor($b, 't18_vypr@test.invalid') === '');
    vytvor($b, 't18_cudzia@test.invalid'); t('spravca nahradi cudziu', vytvor($sp, 't18_cudzia@test.invalid') === '');
    $p->exec("UPDATE nastavenia SET hodnota=4 WHERE kod='pozvanky_limit_den'");
    t('denny limit (zratane aj zrusene)', vytvor($a, 't18_limit@test.invalid') === 'LIMIT_POZVANOK');
    t('limit je na osobu', vytvor($b, 't18_limit@test.invalid') === '');
} catch (Throwable $x) { $zle++; echo 'VYNIMKA: ' . $x->getMessage() . "\n"; }
$p->rollBack();
$po = $stav();
t('po ROLLBACK je stav DB rovnaky', $pred === $po);
echo "Po ROLLBACK: $po\nVysledok: $ok OK, $zle chyb\n";
exit($zle > 0 ? 1 : 0);