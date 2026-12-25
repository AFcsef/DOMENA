<?php
declare(strict_types=1);
// Neprihlásený (id NULL) vidí len zverejnené hry. Beží v transakcii, na konci ROLLBACK.
//   $env:HRAME_KONFIGURACIA = '...\conf\HRAME_STOLOVE_HRY\konfiguracia.lokalna_db.php'
define('HSH_DATA', dirname(__DIR__, 2) . '/PHP/data/HRAME_STOLOVE_HRY');
require HSH_DATA . '/src/jadro/Konfiguracia.php';
use Hsh\Jadro\Konfiguracia;

$c = Konfiguracia::daj('db');
$p = new PDO(sprintf('mysql:host=%s;port=%d;dbname=%s;charset=utf8mb4', $c['host'], (int)$c['port'], $c['nazov']), (string)$c['pouzivatel'], (string)$c['heslo'],
    [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION, PDO::ATTR_EMULATE_PREPARES => false, PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC]);
$ok = 0; $zle = 0;
function t(string $n, bool $v): void { global $ok, $zle; if ($v) { $ok++; } else { $zle++; echo "CHYBA: $n\n"; } }
function riadky(PDO $p, string $sql): array|string {
    try { $s = $p->query($sql); $r = $s->columnCount() ? $s->fetchAll() : []; while ($s->nextRowset()) {} $s->closeCursor(); return $r; }
    catch (PDOException $e) { return $e->errorInfo[2] ?? 'chyba'; }
}
function zoznam(PDO $p, string $filter = 'NULL'): array|string {
    return riadky($p, "CALL sp_stolove_hry_zoznam(NULL,'',NULL,NULL,$filter,1,200,NULL,0,NULL,NULL,NULL,3,0,NULL,0,NULL,0)");
}

$p->beginTransaction();
try {
    $hra = (int)($p->query('SELECT id_stolove_hry FROM stolove_hry_vazby ORDER BY id LIMIT 1')->fetchColumn() ?: 0);
    $roz = (int)($p->query("SELECT id_stolove_hry_rozsirenie FROM stolove_hry_vazby WHERE id_stolove_hry = $hra ORDER BY id LIMIT 1")->fetchColumn() ?: 0);
    t('je hra s rozšírením na skúšku', $hra > 0 && $roz > 0);
    $p->exec("UPDATE stolove_hry SET stav = 2 WHERE id IN ($hra, $roz)");
    $vsetky = zoznam($p);
    $zverejnene = (int)$p->query('SELECT COUNT(*) FROM stolove_hry WHERE stav = 2')->fetchColumn();
    t('zoznam vráti práve zverejnené hry a rozšírenia', is_array($vsetky) && count($vsetky) === min(200, $zverejnene));
    t('osobný filter sa neprihlásenému neuplatní', count((array)zoznam($p, "'koncepty'")) === count((array)$vsetky));
    foreach ([0 => 'rozpracovaná', 1 => 'na schválení', 3 => 'len pre mňa'] as $stav => $nazov) {
        $p->exec("UPDATE stolove_hry SET stav = $stav WHERE id = $roz");
        t("$nazov: nie je v zozname", !in_array($roz, array_column((array)zoznam($p), 'id'), false));
        t("$nazov: nedá sa otvoriť", riadky($p, "CALL sp_stolove_hry_nacitaj(NULL,$roz)") === 'HRA_NEEXISTUJE');
        t("$nazov: časti sa nedajú čítať", riadky($p, "CALL sp_stolove_hry_casti(NULL,$roz,'prilohy')") === 'HRA_NEEXISTUJE');
        t("$nazov: nie je medzi rozšíreniami", !in_array($roz, array_column((array)riadky($p, "CALL sp_stolove_hry_casti(NULL,$hra,'vazby')"), 'id_hry'), false));
        $cesta = $p->query("SELECT cesta FROM stolove_hry_prilohy WHERE id_stolove_hry = $roz AND ulozisko = 'server' LIMIT 1")->fetchColumn();
        if ($cesta !== false) {
            t("$nazov: súbor sa nevydá", riadky($p, 'CALL sp_stolove_hry_subor(NULL,' . $p->quote((string)$cesta) . ')') === []);
        }
    }
    $r = riadky($p, "CALL sp_stolove_hry_nacitaj(NULL,$hra)");
    t('zverejnená sa otvorí bez mien, záznamu a práv', is_array($r) && $r[0]['vytvoril'] === null && $r[0]['vytvorene'] === null && (int)$r[0]['moze_upravit'] === 0 && (int)$r[0]['moze_schvalit'] === 0 && (int)$r[0]['moze_zmazat'] === 0 && (int)$r[0]['moja'] === 0);
    t('vlastníkov neprihlásený nedostane', is_string(riadky($p, 'CALL sp_stolove_hry_vlastnici(NULL)')));
    $p->exec("UPDATE komponenty SET aktivny = 0 WHERE kod = 'stolove_hry'");
    t('vypnutý modul: verejnosť nevidí nič', zoznam($p) === 'PRISTUP_ZAMIETNUTY');
} finally {
    $p->rollBack();
}
echo "Vysledok: $ok OK, $zle chyb\n";
exit($zle === 0 ? 0 : 1);
