<?php
// Sucasne (subezne) upravy z dvoch samostatnych spojeni. ZAPISUJE docasne data (predpona tsub_) a na konci ich zmaze,
// preto sa nevola test_*.php a spusta sa len rucne po zalohe.
$e = [];
foreach (file('D:/.env/.env', FILE_IGNORE_NEW_LINES | FILE_SKIP_EMPTY_LINES) as $r) {
    if ($r[0] === '#' || !str_contains($r, '=')) continue;
    [$k, $v] = explode('=', $r, 2); $e[trim($k)] = trim($v, " \"'");
}
function db(): PDO { global $e; return new PDO("mysql:host={$e['DB_HOST']};port=" . ($e['DB_PORT'] ?? 3306) . ";dbname={$e['DB_NAME']};charset=utf8mb4", $e['DB_USER'], $e['DB_PASSWORD'], [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION]); }
function ch(PDO $p, string $sql): string { try { $s = $p->query($sql); if ($s) { $s->closeCursor(); } return ''; } catch (PDOException $x) { return (string)($x->errorInfo[2] ?? $x->getMessage()); } }

// pracovnik: pocka na dany cas, v transakcii zavola SQL, chvilu drzi zamky a potvrdi
if (($argv[1] ?? '') === 'pracovnik') {
    $p = db();
    [$sql, $start] = [base64_decode($argv[2]), (float)$argv[3]];
    while (microtime(true) < $start) { usleep(2000); }
    $p->beginTransaction();
    $v = ch($p, $sql);
    $ok = null;
    if ($v === '' && str_contains($sql, '@ok')) { $ok = $p->query('SELECT @ok')->fetchColumn(); }
    usleep(1500000);
    if ($v === '') { $p->commit(); } else { $p->rollBack(); }
    echo $v !== '' ? $v : ($ok === null ? 'OK' : ((int)$ok === 1 ? 'OK' : 'ODMIETNUTE'));
    exit;
}

/** Dve volania naraz: prve zacne skor a drzi zamok, druhe pride pocas neho. */
function naraz(string $a, string $b): array
{
    $start = microtime(true) + 2;
    $beh = [];
    foreach ([[$a, $start], [$b, $start + 0.5]] as [$sql, $kedy]) {
        $proc = proc_open([PHP_BINARY, __FILE__, 'pracovnik', base64_encode($sql), (string)$kedy], [1 => ['pipe', 'w']], $rury);
        $beh[] = [$proc, $rury[1]];
    }
    $v = [];
    foreach ($beh as [$proc, $rura]) { $v[] = trim(stream_get_contents($rura)); proc_close($proc); }
    return $v;
}

$ok = 0; $zle = 0;
function t(string $n, bool $v, array $vysl): void { global $ok, $zle; if ($v) { $ok++; echo "OK    $n\n"; } else { $zle++; echo "CHYBA $n: " . implode(' / ', $vysl) . "\n"; } }
$p = db();
$hash = '$argon2id$v=19$m=19456,t=2,p=1$' . str_repeat('A', 60);
$h = fn(string $x) => hash('sha256', 'tsub' . $x);
$pocty = fn() => implode(',', array_map(fn($x) => $p->query("SELECT COUNT(*) FROM $x")->fetchColumn(), ['pouzivatelia', 'role', 'pouzivatelia_role', 'pouzivatelia_prava', 'pozvanky', 'overovacie_tokeny']));
$pred = $pocty();
try {
    $p->exec("INSERT INTO pouzivatelia (prihlasovacie_meno,email,email_overeny_o,heslo_hash,dvojfaktor_zapnuty) VALUES ('tsub_a','tsub_a@test.invalid',NOW(),'$hash',1)");
    $a = (int)$p->lastInsertId();
    $p->exec("INSERT INTO pouzivatelia_prava (id_pouzivatelia,id_prava,povolene) SELECT $a,id,1 FROM prava WHERE kod IN ('pouzivatelia.spravovat','pouzivatelia.zobrazit','pouzivatelia.pozyvat')");
    $p->exec("INSERT INTO role (kod,nazov) VALUES ('tsub_rola','Subeh')");
    $rola = (int)$p->lastInsertId();

    $v = naraz("CALL sp_role_zmen($a,$rola,'Prvy',NULL,1)", "CALL sp_role_zmen($a,$rola,'Druhy',NULL,1)");
    t('dve upravy tej istej roly: druha dostane KONFLIKT_ZMENY', $v === ['OK', 'KONFLIKT_ZMENY'] && $p->query("SELECT nazov FROM role WHERE id=$rola")->fetchColumn() === 'Prvy', $v);

    $p->beginTransaction(); ch($p, "CALL sp_pozvanky_vytvor($a,'tsub_p@test.invalid',NULL,'" . $h('p') . "',@x)"); $p->commit();
    $v = naraz("CALL sp_pozvanky_prijmi('" . $h('p') . "','tsub_b','$hash','" . $h('o1') . "',0,@x)", "CALL sp_pozvanky_prijmi('" . $h('p') . "','tsub_c','$hash','" . $h('o2') . "',0,@x)");
    t('jedna pozvanka prijata dvakrat naraz: vznikne jeden ucet', $v[0] === 'OK' && $v[1] !== 'OK' && (int)$p->query("SELECT COUNT(*) FROM pouzivatelia WHERE email='tsub_p@test.invalid'")->fetchColumn() === 1, $v);

    $krok = intdiv(time(), 30);
    $v = naraz("CALL sp_pouzivatelia_totp_krok($a,$krok,@ok)", "CALL sp_pouzivatelia_totp_krok($a,$krok,@ok)");
    t('ten isty kod 2FA naraz dvakrat: prejde len raz', $v === ['OK', 'ODMIETNUTE'], $v);

    $v = naraz("CALL sp_role_pridaj($a,'tsub_dve','Dve',NULL)", "CALL sp_role_pridaj($a,'tsub_dve','Dve',NULL)");
    t('rovnaka nova rola naraz: vznikne len jedna', (int)$p->query("SELECT COUNT(*) FROM role WHERE kod='tsub_dve'")->fetchColumn() === 1 && $v[0] === 'OK', $v);
    echo 'hlaska druheho pri rovnakej roli: ', str_contains($v[1], 'ROLA_EXISTUJE') ? 'ROLA_EXISTUJE' : (str_contains($v[1], 'Duplicate') ? 'vseobecna chyba databazy (duplicita)' : $v[1]), "\n";
} finally {
    if ($p->inTransaction()) { $p->rollBack(); }
    $p->exec("DELETE h FROM pozvanky_historia h JOIN pozvanky z ON z.id=h.id_pozvanky WHERE z.email LIKE 'tsub\\_%'");
    $p->exec("DELETE FROM pozvanky WHERE email LIKE 'tsub\\_%'");
    $p->exec("DELETE FROM pouzivatelia WHERE prihlasovacie_meno IN ('tsub_a','tsub_b','tsub_c')");
    $p->exec("DELETE FROM role WHERE kod IN ('tsub_rola','tsub_dve')");
}
echo $pred === $pocty() ? "data po teste upratane\n" : "POZOR: pocty sa lisia $pred / " . $pocty() . "\n";
echo "Vysledok: $ok OK, $zle chyb\n";
exit($zle > 0 ? 1 : 0);
