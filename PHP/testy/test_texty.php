<?php
declare(strict_types=1);

// Test triedy Texty a prepisanych stranok (prihlasenie, 2FA kod, uvod, zaklad). Len citanie z DB (sp_texty_nacitaj), nic sa nezapisuje.
//   $env:HRAME_KONFIGURACIA = '...\conf\HRAME_STOLOVE_HRY\konfiguracia.lokalna_db.php'
ob_start();
define('HSH_DATA', dirname(__DIR__) . '/data/HRAME_STOLOVE_HRY');
foreach (['jadro/Konfiguracia', 'jadro/DbChyba', 'jadro/Db', 'jadro/Sablona', 'jadro/Texty'] as $s) {
    require HSH_DATA . '/src/' . $s . '.php';
}
use Hsh\Jadro\Db;
use Hsh\Jadro\Konfiguracia;
use Hsh\Jadro\Texty;

$ok = 0; $zle = 0;
function t(string $n, bool $v): void { global $ok, $zle; if ($v) { $ok++; } else { $zle++; fwrite(STDERR, "CHYBA: $n\n"); } }
ini_set('error_log', sys_get_temp_dir() . '/hsh_test_texty.log'); // chybajuce kluce sa zapisuju sem, nie na obrazovku

$c = Konfiguracia::daj('db');
$pdo = new PDO(sprintf('mysql:host=%s;port=%d;dbname=%s;charset=utf8mb4', $c['host'], (int)$c['port'], $c['nazov']), (string)$c['pouzivatel'], (string)$c['heslo'],
    [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION, PDO::ATTR_EMULATE_PREPARES => false, PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC]);

// --- zakladne citanie
t('text: nadpis prihlasenia z DB', Texty::text('prihlasenie.nadpis') === 'Prihlásenie');
t('t: escapovany text (apostrof a znaky)', Texty::t('prihlasenie.pole_meno') === 'Prihlasovacie meno alebo e-mail');
t('text: nazov webu', Texty::text('jadro.web.nazov') === 'Hráme stolové hry');
t('chyba prihlasenia je z DB a jedina', Texty::text('prihlasenie.chyba_vseobecna') === 'Prihlásenie sa nepodarilo. Skontrolujte údaje a skúste to znova.');

// --- symboly a escapovanie parametrov
$x = Texty::t('uvod.naposledy', ['cas' => '2026-12-22 13:30:17']);
t('t: symbol {cas} dosadeny, ziadna zlozena zatvorka', str_contains($x, '2026-12-22 13:30:17') && !str_contains($x, '{') && !str_contains($x, '}'));
$x = Texty::t('uvod.naposledy', ['cas' => '<script>alert(1)</script>']);
t('t: parameter sa escapuje (ziadne <script>)', !str_contains($x, '<script') && str_contains($x, '&lt;script&gt;'));
$x = Texty::t('uvod.naposledy', ['cas' => '{cas}']);
t('t: parameter obsahujuci {cas} sa nedosadza znova', substr_count($x, '{cas}') === 1);
t('t: chybajuci parameter = prazdno, bez zatvoriek', !str_contains(Texty::t('uvod.naposledy'), '{'));
t('text: neescapovany (apostrofy/zatvorky ostanu)', Texty::text('uvod.naposledy', ['cas' => "a'b"]) !== '' && str_contains(Texty::text('uvod.naposledy', ['cas' => "a'b"]), "a'b"));

// --- chybajuci kluc a zaloha
@unlink(sys_get_temp_dir() . '/hsh_test_texty.log');
t('chybajuci kluc = prazdny text', Texty::text('prihlasenie.neexistuje_toto') === '' && Texty::t('uvod.neexistuje_toto') === '');
t('chybajuci kluc sa zapise do logu', is_file(sys_get_temp_dir() . '/hsh_test_texty.log') && str_contains((string)file_get_contents(sys_get_temp_dir() . '/hsh_test_texty.log'), 'prihlasenie.neexistuje_toto'));
Texty::zabudni();
$r = new ReflectionClass(Texty::class);
$n = $r->getProperty('nacitane'); $n->setAccessible(true); $n->setValue(null, ['jadro.' => true, 'prihlasenie.' => true]); // akoby nacitanie zlyhalo
t('zaloha: kriticky text bez DB', Texty::text('jadro.chyba.csrf') === 'Požiadavku sa nepodarilo overiť. Skúste to znova.' && Texty::text('prihlasenie.chyba_vseobecna') !== '');
t('zaloha: nekriticky text bez DB je prazdny', Texty::text('prihlasenie.nadpis') === '');
Texty::zabudni();

// --- vsetky kluce pouzite v kode existuju v DB
$kluceDb = array_column($pdo->query('SELECT kluc FROM texty')->fetchAll(), 'kluc');
$pouzite = [];
$it = new RecursiveIteratorIterator(new RecursiveDirectoryIterator(dirname(__DIR__), FilesystemIterator::SKIP_DOTS));
foreach ($it as $f) {
    $cesta = str_replace('\\', '/', $f->getPathname());
    if ($f->getExtension() !== 'php' || str_contains($cesta, '/testy/') || str_contains($cesta, '/conf/')) continue;
    preg_match_all('/(?:\bT::t|\bTexty::t|\bTexty::text)\(\s*\'([a-z0-9_.]+)\'/', (string)file_get_contents($cesta), $m);
    preg_match_all('/\'((?:jadro|prihlasenie|dvojfaktor|nastavenie_2fa|zalozne_kody|uvod|zoznam)\.[a-z0-9_.]+)\'/', (string)file_get_contents($cesta), $m2);
    $m[1] = array_merge($m[1], $m2[1]);
    foreach ($m[1] as $k) $pouzite[$k][] = basename($cesta);
}
t('kod pouziva aspon 60 kluckov (prihlasenie, 2FA, uvod, zaklad, zoznam)', count($pouzite) >= 60);
$chybaju = array_diff(array_keys($pouzite), $kluceDb);
t('vsetky kluce pouzite v kode existuju v tabulke texty' . ($chybaju ? ' (chybaju: ' . implode(', ', $chybaju) . ')' : ''), $chybaju === []);

// --- zjednotenie: ziadne dva kluce s rovnakym textom (diakritika sa rozlisuje: "dni" a "dni s dlznom" su rozne slova)
$dup = $pdo->query('SELECT GROUP_CONCAT(kluc SEPARATOR " = ") FROM texty GROUP BY text COLLATE utf8mb4_uca1400_as_ci HAVING COUNT(*) > 1')->fetchAll(PDO::FETCH_COLUMN);
t('v tabulke nie su dva kluce s rovnakym textom (pravidlo zjednotenia)' . ($dup ? ' (' . implode('; ', $dup) . ')' : ''), $dup === []);

// --- v prepisanych sablonach nezostal pevny text mimo PHP
foreach (['prihlasenie', 'dvojfaktor', 'uvod', 'zaklad', 'nastavenie_2fa', 'zalozne_kody', 'zoznam'] as $s) {
    $kod = (string)file_get_contents(HSH_DATA . "/sablony/$s.php");
    $bez = preg_replace('/<\?.*?\?>/s', '', $kod);           // bez PHP blokov
    $bez = preg_replace('/<[^>]*>/s', '', (string)$bez);      // bez znaciek a atributov
    $bez = trim(preg_replace('/\s+/', ' ', (string)$bez));
    t("sablona $s: bez pevneho textu (zostalo: '" . substr($bez, 0, 60) . "')", $bez === '' || !preg_match('/\pL{2,}/u', $bez));
}
foreach (['prihlasenie', 'dvojfaktor', 'index', 'nastavenie_2fa', 'pouzivatelia/zoznam'] as $s) {
    $kod = (string)file_get_contents(dirname(__DIR__) . "/public_html/HRAME_STOLOVE_HRY/$s.php");
    t("stranka $s.php: bez slovenskeho textu v retazcoch", !preg_match("/'[^'\n]*[áäčďéíĺľňóôŕšťúýž][^'\n]*'/u", $kod));
}
echo "OK: $ok, CHYB: $zle\n";
exit($zle > 0 ? 1 : 0);