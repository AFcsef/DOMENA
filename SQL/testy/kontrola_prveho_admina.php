<?php
// kontrola prvého správcu: len počty a boolean hodnoty, žiadne údaje o účte
$e = [];
foreach (file('D:/.env/.env', FILE_IGNORE_NEW_LINES | FILE_SKIP_EMPTY_LINES) as $r) {
    if ($r[0] === '#' || !str_contains($r, '=')) continue;
    [$k, $v] = explode('=', $r, 2); $e[trim($k)] = trim($v, " \"'");
}
$p = new PDO("mysql:host={$e['DB_HOST']};port=" . ($e['DB_PORT'] ?? 3306) . ";dbname={$e['DB_NAME']};charset=utf8mb4", $e['DB_USER'], $e['DB_PASSWORD'], [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION]);
$q = fn(string $s) => $p->query($s)->fetchColumn();
echo 'pouzivatelov: ' . $q('SELECT COUNT(*) FROM pouzivatelia') . "\n";
echo 'ma rolu admin: ' . $q("SELECT COUNT(*) FROM pouzivatelia_role pr JOIN role r ON r.id=pr.id_role WHERE r.kod='admin'") . "\n";
echo 'email overeny: ' . $q('SELECT email_overeny_o IS NOT NULL FROM pouzivatelia LIMIT 1') . "\n";
echo 'aktivny: ' . $q('SELECT aktivny FROM pouzivatelia LIMIT 1') . "\n";
echo 'hash je argon2id: ' . $q("SELECT heslo_hash LIKE '\$argon2id\$%' FROM pouzivatelia LIMIT 1") . "\n";
echo 'audit instalacia: ' . $q("SELECT COUNT(*) FROM audit_zmien WHERE akcia='instalacia.prvy_admin'") . "\n";
