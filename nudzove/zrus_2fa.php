<?php
declare(strict_types=1);
// Núdzové zrušenie dvojfaktorového overenia (jediný správca bez telefónu aj záložných kódov).
// Spúšťa sa len na tomto počítači z príkazového riadka, na web sa nenahráva.
if (\PHP_SAPI !== 'cli') {
    exit;
}
$konfiguracia = \getenv('HRAME_KONFIGURACIA') ?: __DIR__ . '/../PHP/conf/HRAME_STOLOVE_HRY/konfiguracia.lokalna_db.php';
$k = require $konfiguracia;
$c = $k['db'];
$p = new PDO(\sprintf('mysql:host=%s;port=%d;dbname=%s;charset=utf8mb4', $c['host'], (int)$c['port'], $c['nazov']),
    (string)$c['pouzivatel'], (string)$c['heslo'], [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION]);

echo "Zrusenie dvojfaktoroveho overenia (nudzove).\nPrihlasovacie meno: ";
// presmerovaný vstup môže začínať značkou BOM
$riadok = static fn(): string => \trim(\str_replace("\xEF\xBB\xBF", '', (string)\fgets(STDIN)));
$meno = $riadok();
echo "Na potvrdenie napis to iste meno znova: ";
if ($meno === '' || $riadok() !== $meno) {
    echo "Mena sa nezhoduju, nic sa nezmenilo.\n";
    exit(1);
}
try {
    $p->beginTransaction();
    $p->prepare('CALL sp_dvojfaktor_zrus_nudzovo(?)')->execute([$meno]);
    $p->commit();
    echo "Hotovo. Po prihlaseni heslom si overenie zapni znova.\n";
} catch (PDOException $e) {
    if ($p->inTransaction()) {
        $p->rollBack();
    }
    echo \str_contains($e->getMessage(), 'POUZIVATEL_NEEXISTUJE')
        ? "Aktivny ucet s tymto menom a zapnutym overenim neexistuje.\n"
        : "Nepodarilo sa, nic sa nezmenilo.\n";
    exit(1);
}