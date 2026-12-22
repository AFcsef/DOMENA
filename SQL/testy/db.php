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
    foreach ($pdo->query('SHOW FULL TABLES')->fetchAll(PDO::FETCH_NUM) as [$t, $typ]) {
        if ($typ !== 'BASE TABLE') continue;
        $out .= "DROP TABLE IF EXISTS `$t`;\n" . $pdo->query("SHOW CREATE TABLE `$t`")->fetch(PDO::FETCH_NUM)[1] . ";\n\n";
        foreach ($pdo->query("SELECT * FROM `$t`")->fetchAll(PDO::FETCH_ASSOC) as $r) {
            $vals = array_map(fn($v) => $v === null ? 'NULL' : $pdo->quote((string)$v), $r);
            $out .= "INSERT INTO `$t` (`" . implode('`,`', array_keys($r)) . "`) VALUES (" . implode(',', $vals) . ");\n";
        }
        $out .= "\n";
    }
    file_put_contents($argv[2], $out);
    echo "Zaloha ulozena, " . strlen($out) . " bajtov\n";
} elseif ($mode === 'spusti') {
    $sql = preg_replace('/^--.*$/m', '', ltrim(file_get_contents($argv[2]), "\xEF\xBB\xBF"));
    $casti = preg_split('/^(?=CREATE\s|INSERT\s|ALTER\s|DROP\s)/m', $sql, -1, PREG_SPLIT_NO_EMPTY);
    foreach (array_filter(array_map('trim', $casti)) as $stmt) {
        $pdo->exec(preg_replace('/;\s*$/', '', $stmt) . (preg_match('/\bEND$/', preg_replace('/;\s*$/', '', $stmt)) ? '' : ''));
        echo "OK: " . substr(preg_replace('/\s+/', ' ', $stmt), 0, 60) . "\n";
    }
} elseif ($mode === 'exec') {
    $pdo->exec($argv[2]); echo "OK: " . $argv[2] . "\n";
} elseif ($mode === 'kontrola') {
    foreach ($pdo->query('SHOW TABLES')->fetchAll(PDO::FETCH_NUM) as [$t]) echo "tabulka: $t\n";
    foreach ($pdo->query('SHOW TRIGGERS')->fetchAll(PDO::FETCH_ASSOC) as $r) echo "trigger: {$r['Trigger']} na {$r['Table']} ({$r['Event']})\n";
}
