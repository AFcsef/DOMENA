<?php
// Test SQL 020 (kontrola mena a e-mailu). Vsetko v transakcii, na konci ROLLBACK.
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
$p->beginTransaction();
try {
    $id = [];
    foreach (['a', 'v'] as $m) { $p->exec("INSERT INTO pouzivatelia (prihlasovacie_meno,email,email_overeny_o,heslo_hash) VALUES ('t20_$m','t20_$m@test.invalid',NOW(),'$hash')"); $id[$m] = (int)$p->lastInsertId(); }
    $p->exec("INSERT INTO pouzivatelia_prava (id_pouzivatelia,id_prava,povolene) SELECT u.id,p.id,1 FROM prava p JOIN pouzivatelia u ON u.id IN ({$id['a']},{$id['v']}) WHERE p.kod='pouzivatelia.pozyvat' OR (p.kod='pouzivatelia.zobrazit' AND u.id={$id['v']})");
    t('pozvanka na existujuci e-mail: bez prava zobrazit vseobecne', vytvor($id['a'], 'T20_V@test.invalid') === 'POZVANKA_NEMOZNA');
    t('pozvanka na existujuci e-mail: s pravom zobrazit presne', vytvor($id['v'], 'T20_A@test.invalid') === 'EMAIL_EXISTUJE');
    $h = tok(); t('pozvanka na novy e-mail', vytvor($id['a'], 't20_novy@test.invalid', null, $h) === '');
    $over = fn(?string $tk, ?string $meno): array => rows('CALL sp_registracia_over(?,?)', [$tk, $meno])[0];
    $r = $over($h, 't20_volne'); t('volne meno aj e-mail', (int)$r['meno_volne'] === 1 && (int)$r['email_volny'] === 1);
    t('obsadene meno bez ohladu na velkost pismen a medzery', (int)$over($h, ' T20_A ')['meno_volne'] === 0);
    foreach ([tok(), 'zly', null] as $zlyTok) t('neplatna pozvanka nic neprezradi: ' . json_encode($zlyTok !== null ? strlen($zlyTok) : null), ch('CALL sp_registracia_over(?,?)', [$zlyTok, 't20_a']) === 'POZVANKA_NEPLATNA');
    t('zle meno', ch('CALL sp_registracia_over(?,?)', [$h, 'a b']) === 'NEPLATNE_MENO' && ch('CALL sp_registracia_over(?,?)', [$h, null]) === 'NEPLATNE_MENO');
    $p->exec("INSERT INTO pouzivatelia (prihlasovacie_meno,email,heslo_hash) VALUES ('t20_iny','t20_novy@test.invalid','$hash')");
    t('e-mail medzitym obsadeny', (int)$over($h, 't20_volne')['email_volny'] === 0);
    $p->exec("UPDATE pozvanky SET platne_do = NOW() - INTERVAL 1 MINUTE WHERE email='t20_novy@test.invalid'");
    t('vyprsana pozvanka', ch('CALL sp_registracia_over(?,?)', [$h, 't20_volne']) === 'POZVANKA_NEPLATNA');
} catch (Throwable $x) { $zle++; echo 'VYNIMKA: ' . $x->getMessage() . "\n"; }
$p->rollBack();
t('po ROLLBACK je stav DB rovnaky', $pred === $stav());
echo "Vysledok: $ok OK, $zle chyb\n";
exit($zle > 0 ? 1 : 0);