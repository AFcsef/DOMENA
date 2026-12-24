<?php
// Test SQL 034 (zmena e-mailu spravcom, zalozny e-mail). Vsetko v transakcii, na konci ROLLBACK.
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
function K(PDO $p, int ...$ids): int { global $krok; $p->exec('UPDATE pouzivatelia SET dvojfaktor_posledny_krok = NULL WHERE id IN (' . implode(',', $ids) . ')'); return $krok; }



$h = fn(string $c) => str_repeat($c, 64);
$p->beginTransaction();
try {
    $ids = [];
    foreach (['t34_op', 't34_ciel', 't34_silny', 't34_bez'] as $m) {
        $p->exec("INSERT INTO pouzivatelia (prihlasovacie_meno, email, email_overeny_o, heslo_hash) VALUES ('$m','$m@test.invalid',NOW(),'$hash')");
        $ids[$m] = (int)$p->lastInsertId();
    }
    $op = $ids['t34_op']; $ci = $ids['t34_ciel']; $si = $ids['t34_silny']; $be = $ids['t34_bez'];
    $rPouz = (int)z($p, "SELECT id FROM role WHERE kod='pouzivatel'");
    $p->exec("INSERT INTO pouzivatelia_role (id_pouzivatelia, id_role) VALUES ($op,$rPouz), ($ci,$rPouz)");
    $p->exec("INSERT INTO pouzivatelia_prava (id_pouzivatelia, id_prava, povolene) SELECT $op, id, 1 FROM prava WHERE kod IN ('pouzivatelia.email_zmenit','pouzivatelia.zobrazit')");
    $p->exec("INSERT INTO pouzivatelia_prava (id_pouzivatelia, id_prava, povolene) SELECT $si, id, 1 FROM prava WHERE kod='nastavenia.spravovat'");
    $p->exec("UPDATE pouzivatelia SET dvojfaktor_zapnuty=1 WHERE id=$op");
    $z = fn(int $kto, int $koho, string $mail, string $tok, string $k) => ch($p, "CALL sp_pouzivatelia_email_zmen_spravca($kto,$koho,'$mail','{$h($tok)}',$k)");

    t('bez prava: zamietnute', str_contains($z($be, $ci, 'n1@test.invalid', 'a', (string)$krok), 'PRISTUP_ZAMIETNUTY'));
    t('vlastny e-mail touto cestou nie', str_contains($z($op, $op, 'n1@test.invalid', 'a', (string)K($p, $op)), 'VLASTNA_ZMENA'));
    t('ucet s pravom, ktore nemam: zamietnute', str_contains($z($op, $si, 'n1@test.invalid', 'a', (string)K($p, $op)), 'PRISTUP_ZAMIETNUTY'));
    $adm = (int)z($p, "SELECT pr.id_pouzivatelia FROM pouzivatelia_role pr JOIN role r ON r.id=pr.id_role AND r.kod='admin' ORDER BY 1 LIMIT 1");
    t('ucet spravcu nesmie menit nespravca', str_contains($z($op, $adm, 'n1@test.invalid', 'a', (string)K($p, $op)), 'PRISTUP_ZAMIETNUTY'));
    t('zly kod 2FA: nic', str_contains($z($op, $ci, 'n1@test.invalid', 'a', (string)($krok - 9)), 'OVERENIE_2FA'));
    t('obsadena adresa', str_contains($z($op, $ci, 't34_bez@test.invalid', 'a', (string)K($p, $op)), 'EMAIL_OBSADENY'));
    t('platna ziadost', $z($op, $ci, 'n1@test.invalid', 'a', (string)K($p, $op)) === '');
    t('e-mail sa nezmenil pred potvrdenim', z($p, "SELECT email FROM pouzivatelia WHERE id=$ci") === 't34_ciel@test.invalid');
    t('potvrdenie zmeni e-mail', ch($p, "CALL sp_overovacie_tokeny_over('{$h('a')}',@u,@i)") === '' && z($p, "SELECT email FROM pouzivatelia WHERE id=$ci") === 'n1@test.invalid');
    t('odkaz len raz', str_contains(ch($p, "CALL sp_overovacie_tokeny_over('{$h('a')}',@u,@i)"), 'TOKEN_NEPLATNY'));

    // --- zalozny e-mail
    $p->exec("UPDATE pouzivatelia SET dvojfaktor_zapnuty=0 WHERE id=$ci");
    $zi = function (int $kto, string $mail, string $tok) use ($p, $h) { $e = ch($p, "CALL sp_zalozny_email_ziadost($kto,'$mail','{$h($tok)}',NULL,@v)"); return $e !== '' ? $e : (string)z($p, 'SELECT @v'); };
    t('bez prava (ucet bez role) zamietnute', str_contains($zi($be, 'z1@test.invalid', 'b'), 'PRISTUP_ZAMIETNUTY'));
    t('adresa, ktoru ma iny ucet: stav 2', $zi($ci, 't34_bez@test.invalid', 'b') === '2');
    for ($i = 0; $i < 4; $i++) { $zi($ci, 't34_bez@test.invalid', 'b'); }
    t('po 5 ziadostiach (volne aj obsadene) limit, stav 3', $zi($ci, 't34_bez@test.invalid', 'b') === '3' && $zi($ci, 'volna34@test.invalid', 'b') === '3');
    $p->exec("UPDATE audit_zmien SET cas = NOW() - INTERVAL 2 HOUR WHERE akcia='pouzivatelia.email_obsadeny' AND id_pouzivatelia_konajuci=$ci");
    t('platna ziadost', $zi($ci, 'z1@test.invalid', 'c') === '1');
    $pz = function (string $mail, string $tok) use ($p, $h) { ch($p, "CALL sp_overovacie_tokeny_poziadaj('$mail','reset_hesla','{$h($tok)}',@id)"); return z($p, 'SELECT @id'); };
    t('neoverena zalozna adresa heslo neobnovi', $pz('z1@test.invalid', 'd') === null);
    t('potvrdenie zaloznej', ch($p, "CALL sp_overovacie_tokeny_over('{$h('c')}',@u,@i)") === '' && z($p, "SELECT email FROM pouzivatelia_zalozny_email WHERE id_pouzivatelia=$ci") === 'z1@test.invalid');
    t('overena zalozna adresa obnovi heslo spravneho uctu', (int)$pz('z1@test.invalid', 'e') === $ci);
    $p->exec("INSERT INTO pouzivatelia_prava (id_pouzivatelia, id_prava, povolene) SELECT $ci, id, 0 FROM prava WHERE kod='pouzivatelia.zalozny_email'");
    t('po odobrati prava zalozna adresa neplati', $pz('z1@test.invalid', 'f') === null);
    $p->exec("DELETE FROM pouzivatelia_prava WHERE id_pouzivatelia=$ci");
    t('cudzia zalozna adresa sa neda ziskat', $zi($op, 'z1@test.invalid', '1') !== '1');
    t('odstranenie zrusi aj odkaz na obnovu hesla', ch($p, "CALL sp_zalozny_email_odstran($ci,NULL)") === '' && (int)z($p, "SELECT COUNT(*) FROM pouzivatelia_zalozny_email WHERE id_pouzivatelia=$ci") === 0
        && (int)z($p, "SELECT COUNT(*) FROM overovacie_tokeny WHERE id_pouzivatelia=$ci AND ucel='reset_hesla' AND platne_do > NOW()") === 0);
} finally {
    $p->rollBack();
}
echo "Vysledok: $ok OK, $zle chyb\n";
