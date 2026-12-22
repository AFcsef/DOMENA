<?php
// Spolocne funkcie testov, ktore bezia v transakcii s ROLLBACK.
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
