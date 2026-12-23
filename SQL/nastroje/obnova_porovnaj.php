<?php
// Porovna ostru databazu (len cita) s obnovenou kopiou na 127.0.0.1. Ziadne hodnoty z riadkov nevypisuje.
$env = [];
foreach (file('D:\\.env\\.env', FILE_IGNORE_NEW_LINES) as $l) {
    $l = trim($l);
    if ($l === '' || $l[0] === '#' || strpos($l, '=') === false) continue;
    [$k, $v] = explode('=', $l, 2);
    $env[trim($k)] = trim(trim($v), "\"'");
}
$o = [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION, PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC];
try {
    $a = new PDO("mysql:host={$env['DB_HOST']};port={$env['DB_PORT']};dbname={$env['DB_NAME']};charset=utf8mb4", $env['DB_USER'], $env['DB_PASSWORD'], $o);
} catch (PDOException $e) { echo "Pripojenie k ostrej DB zlyhalo (kod " . $e->getCode() . ")\n"; exit(1); }
$b = new PDO('mysql:host=127.0.0.1;port=' . getenv('TEST_PORT') . ';dbname=obnova;charset=utf8mb4', 'root', getenv('MYSQL_PWD'), $o);

$q = static fn(PDO $p, string $s): array => $p->query($s)->fetchAll();
$chyb = 0;
$over = static function (string $co, bool $ok) use (&$chyb): void { if (!$ok) { $chyb++; echo "ROZDIEL: $co\n"; } };

$objekty = [
    'tabulky a pohlady' => "SELECT CONCAT(TABLE_TYPE,' ',TABLE_NAME) n FROM information_schema.TABLES WHERE TABLE_SCHEMA=DATABASE() ORDER BY 1",
    'procedury a funkcie' => "SELECT CONCAT(ROUTINE_TYPE,' ',ROUTINE_NAME,' ',SHA2(ROUTINE_DEFINITION,256),' ',SQL_MODE,' ',SECURITY_TYPE,' ',COLLATION_CONNECTION,' ',DATABASE_COLLATION) n FROM information_schema.ROUTINES WHERE ROUTINE_SCHEMA=DATABASE() ORDER BY 1",
    'parametre' => "SELECT CONCAT(SPECIFIC_NAME,' ',ORDINAL_POSITION,' ',IFNULL(PARAMETER_MODE,''),' ',DTD_IDENTIFIER) n FROM information_schema.PARAMETERS WHERE SPECIFIC_SCHEMA=DATABASE() ORDER BY 1",
    'triggery' => "SELECT CONCAT(TRIGGER_NAME,' ',SHA2(ACTION_STATEMENT,256)) n FROM information_schema.TRIGGERS WHERE TRIGGER_SCHEMA=DATABASE() ORDER BY 1",
    'udalosti' => "SELECT EVENT_NAME n FROM information_schema.EVENTS WHERE EVENT_SCHEMA=DATABASE() ORDER BY 1",
];
foreach ($objekty as $nazov => $sql) {
    $x = array_column($q($a, $sql), 'n');
    $y = array_column($q($b, $sql), 'n');
    echo "$nazov: ostra " . count($x) . ", obnovena " . count($y) . "\n";
    $over($nazov, $x === $y); if ($x !== $y) { foreach (array_slice(array_diff($x, $y), 0, 3) as $r) echo "  ostra: $r\n"; foreach (array_slice(array_diff($y, $x), 0, 3) as $r) echo "  obnovena: $r\n"; }
}
$riadkov = 0;
$tabulky = array_column($q($a, "SELECT TABLE_NAME n FROM information_schema.TABLES WHERE TABLE_SCHEMA=DATABASE() AND TABLE_TYPE='BASE TABLE' ORDER BY 1"), 'n');
foreach ($tabulky as $t) {
    try {
        $struktura = static fn(PDO $p): string => preg_replace('/ AUTO_INCREMENT=\d+/', '', array_values($q($p, "SHOW CREATE TABLE `$t`")[0])[1]);
        $over("struktura $t", $struktura($a) === $struktura($b));
        $data = static function (PDO $p) use ($q, $t): array {
            $r = array_map('serialize', $q($p, "SELECT * FROM `$t`"));
            sort($r);
            return $r;
        };
        $x = $data($a);
        $riadkov += count($x);
        $over("data $t", $x === $data($b));
    } catch (PDOException $e) { $over("$t (kod {$e->getCode()})", false); }
}
echo "tabuliek porovnanych: " . count($tabulky) . ", riadkov v ostrej: $riadkov\n";
// obnovena kopia musi aj fungovat: procedura na citanie nastaveni ako spravca
try {
    $id = (int)$b->query("SELECT ur.id_pouzivatelia FROM pouzivatelia_role ur JOIN role r ON r.id=ur.id_role AND r.kod='admin' LIMIT 1")->fetchColumn();
    $s = $b->query("CALL sp_nastavenia_zoznam($id)");
    $n = count($s->fetchAll());
    echo "procedura v obnovenej kopii vratila nastaveni: $n\n";
    $over('procedura sp_nastavenia_zoznam', $n > 0);
} catch (PDOException $e) { $over('volanie procedury: ' . $e->getMessage(), false); }
echo "ROZDIELOV: $chyb\n";
exit($chyb > 0 ? 1 : 0);
