<?php
// Použitie: php db.php zaloha <vystup.sql> | php db.php spusti <subor.sql> | php db.php kontrola
$env = [];
foreach (file('D:\\.env\\.env', FILE_IGNORE_NEW_LINES) as $l) {
    $l = trim($l);
    if ($l === '' || $l[0] === '#' || strpos($l, '=') === false) continue;
    [$k, $v] = explode('=', $l, 2);
    $env[trim($k)] = trim(trim($v), "\"'");
}
foreach (['DB_HOST','DB_PORT','DB_NAME','DB_USER','DB_PASSWORD'] as $k) if (!isset($env[$k])) { fwrite(STDERR, "chyba kluc $k\n"); exit(2); }
try {
    $pdo = new PDO("mysql:host={$env['DB_HOST']};port={$env['DB_PORT']};dbname={$env['DB_NAME']};charset=utf8mb4",
        $env['DB_USER'], $env['DB_PASSWORD'], [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION]);
} catch (PDOException $e) { echo "Pripojenie zlyhalo (kod ".$e->getCode().")\n"; exit(1); }
$mode = $argv[1] ?? '';
if ($mode === 'zaloha') {
    $out = "-- Zaloha DB (bez hesiel) " . date('Y-m-d H:i:s') . "\nSET NAMES utf8mb4;\n\n";
    $schema = $pdo->query('SELECT DEFAULT_CHARACTER_SET_NAME, DEFAULT_COLLATION_NAME FROM information_schema.SCHEMATA WHERE SCHEMA_NAME=DATABASE()')->fetch(PDO::FETCH_NUM);
    $out .= "ALTER DATABASE CHARACTER SET {$schema[0]} COLLATE {$schema[1]};\n\n"; // inak po obnove procedury padaju na zmiesanom porovnavani
    $ine = (int)$pdo->query('SELECT (SELECT COUNT(*) FROM information_schema.VIEWS WHERE TABLE_SCHEMA=DATABASE()) + (SELECT COUNT(*) FROM information_schema.EVENTS WHERE EVENT_SCHEMA=DATABASE())')->fetchColumn();
    if ($ine > 0) { fwrite(STDERR, "chyba: databaza ma pohlady alebo udalosti, tato zaloha ich neuklada\n"); exit(4); }
    foreach ($pdo->query('SHOW FULL TABLES')->fetchAll(PDO::FETCH_NUM) as [$t, $typ]) {
        if ($typ !== 'BASE TABLE') continue;
        $out .= "DROP TABLE IF EXISTS `$t`;\n" . $pdo->query("SHOW CREATE TABLE `$t`")->fetch(PDO::FETCH_NUM)[1] . ";\n\n";
        foreach ($pdo->query("SELECT * FROM `$t`")->fetchAll(PDO::FETCH_ASSOC) as $r) {
            $vals = array_map(fn($v) => $v === null ? 'NULL' : $pdo->quote((string)$v), $r);
            $out .= "INSERT INTO `$t` (`" . implode('`,`', array_keys($r)) . "`) VALUES (" . implode(',', $vals) . ");\n";
        }
        $out .= "\n";
    }
    $out = str_replace("SET NAMES utf8mb4;\n", "SET NAMES utf8mb4;\nSET FOREIGN_KEY_CHECKS=0;\n", $out);
    $out .= "DELIMITER ;;\n\n"; $pocet = 0;
    foreach ($pdo->query("SELECT ROUTINE_NAME, ROUTINE_TYPE FROM information_schema.ROUTINES WHERE ROUTINE_SCHEMA=DATABASE() ORDER BY ROUTINE_TYPE, ROUTINE_NAME")->fetchAll(PDO::FETCH_NUM) as [$n, $typ]) {
        $r = $pdo->query("SHOW CREATE $typ `$n`")->fetch(PDO::FETCH_NUM);
        $telo = $r[2];
        if (!is_string($telo) || $telo === '') { fwrite(STDERR, "chyba: chyba telo $n\n"); exit(3); }
        $out .= "DROP $typ IF EXISTS `$n`;;\nSET sql_mode='{$r[1]}';;\nSET NAMES {$r[3]} COLLATE {$r[4]};;\n$telo;;\n\n"; $pocet++;
    }
    foreach ($pdo->query('SHOW TRIGGERS')->fetchAll(PDO::FETCH_ASSOC) as $r) {
        $c = $pdo->query("SHOW CREATE TRIGGER `{$r['Trigger']}`")->fetch(PDO::FETCH_NUM);
        $out .= "DROP TRIGGER IF EXISTS `{$r['Trigger']}`;;\nSET sql_mode='{$c[1]}';;\nSET NAMES {$c[3]} COLLATE {$c[4]};;\n{$c[2]};;\n\n"; $pocet++;
    }
    $out .= "SET sql_mode=DEFAULT;;\nSET NAMES utf8mb4;;\nDELIMITER ;\nSET FOREIGN_KEY_CHECKS=1;\n";
    echo "procedur, funkcii a triggerov: $pocet\n";
    file_put_contents($argv[2], $out);
    echo "Zaloha ulozena, " . strlen($out) . " bajtov\n";
} elseif ($mode === 'spusti') {
    $pdo->exec('SET SESSION progress_report_time=0'); // inak server pri dlhsom ALTER posiela hlasenia, ktore PDO berie ako chybu
    $preskoc = (int)($argv[3] ?? 0);
    $sql = preg_replace('/^--.*$/m', '', ltrim(file_get_contents($argv[2]), "\xEF\xBB\xBF"));
    $casti = preg_split('/^(?=CREATE\s|INSERT\s|ALTER\s|DROP\s|UPDATE\s)/m', $sql, -1, PREG_SPLIT_NO_EMPTY);
    foreach (array_slice(array_values(array_filter(array_map('trim', $casti))), $preskoc) as $stmt) {
        $pdo->exec(preg_replace('/;\s*$/', '', $stmt) . (preg_match('/\bEND$/', preg_replace('/;\s*$/', '', $stmt)) ? '' : ''));
        echo "OK: " . substr(preg_replace('/\s+/', ' ', $stmt), 0, 60) . "\n";
    }
} elseif ($mode === 'exec') {
    $pdo->exec($argv[2]); echo "OK: " . $argv[2] . "\n";
} elseif ($mode === 'kontrola') {
    foreach ($pdo->query('SHOW TABLES')->fetchAll(PDO::FETCH_NUM) as [$t]) echo "tabulka: $t\n";
    foreach ($pdo->query('SHOW TRIGGERS')->fetchAll(PDO::FETCH_ASSOC) as $r) echo "trigger: {$r['Trigger']} na {$r['Table']} ({$r['Event']})\n";
}
