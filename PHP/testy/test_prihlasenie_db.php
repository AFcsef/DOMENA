<?php
declare(strict_types=1);

// Test logiky prihlásenia proti reálnej DB. Všetko beží v jednej transakcii (testovací používatelia sa vytvoria
// a na konci sa ROLLBACK-ne), nepotrebuje heslo skutočného správcu. Spúšťať s lokálnou konfiguráciou s DB:
//   $env:HRAME_KONFIGURACIA = '...\conf\HRAME_STOLOVE_HRY\konfiguracia.lokalna_db.php'
ob_start();
define('HSH_DATA', dirname(__DIR__) . '/data/HRAME_STOLOVE_HRY');
foreach (['jadro/Konfiguracia', 'jadro/DbChyba', 'jadro/Db', 'jadro/Hlavicky', 'jadro/Csrf', 'jadro/Relacia',
          'pouzivatelia/Heslo', 'pouzivatelia/Dvojfaktor', 'pouzivatelia/ZapamatanieZariadenia', 'pouzivatelia/StavOverenia', 'pouzivatelia/Prihlasenia', 'pouzivatelia/Prihlasenie', 'pouzivatelia/Prava'] as $s) {
    require HSH_DATA . '/src/' . $s . '.php';
}

use Hsh\Jadro\Db;
use Hsh\Jadro\DbChyba;
use Hsh\Jadro\Konfiguracia;
use Hsh\Jadro\Relacia;
use Hsh\Pouzivatelia\Dvojfaktor;
use Hsh\Pouzivatelia\Heslo;
use Hsh\Pouzivatelia\Prava;
use Hsh\Pouzivatelia\Prihlasenie;

$ok = 0; $zle = 0;
function t(string $n, bool $v): void { global $ok, $zle; if ($v) { $ok++; } else { $zle++; fwrite(STDERR, "CHYBA: $n\n"); } }
function rovnake(mixed $a, mixed $b): bool { return $a == $b; }

$c = Konfiguracia::daj('db');
$pdo = new PDO(sprintf('mysql:host=%s;port=%d;dbname=%s;charset=utf8mb4', $c['host'], (int)$c['port'], $c['nazov']), (string)$c['pouzivatel'], (string)$c['heslo'],
    [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION, PDO::ATTR_EMULATE_PREPARES => false, PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC]);
// Db použije toto isté spojenie (aby bola celá skúška v jednej transakcii)
(new ReflectionProperty(Db::class, 'pdo'))->setValue(null, $pdo);
$val = fn(string $sql, array $a = []) => (function () use ($pdo, $sql, $a) { $s = $pdo->prepare($sql); $s->execute($a); $r = $s->fetchColumn(); $s->closeCursor(); return $r; })();

session_save_path(sys_get_temp_dir());
session_name('hsh_test');
session_start();

$heslo = 'Testovacia-veta-pre-skusku-123';
$hash = Heslo::hashuj($heslo);
$tajomstvo = 'GEZDGNBVGY3TQOJQGEZDGNBVGY3TQOJQ';
$kluc = Dvojfaktor::base32Dekoduj($tajomstvo);
$ip = '203.0.113.7';

$pdo->beginTransaction();
try {
    $vloz = function (string $meno, string $extra = '') use ($pdo, $hash): int {
        $pdo->prepare("INSERT INTO pouzivatelia (prihlasovacie_meno, email, email_overeny_o, heslo_hash) VALUES (?, ?, NOW(), ?)")
            ->execute([$meno, $meno . '@test.invalid', $hash]);
        $id = (int)$pdo->lastInsertId();
        if ($extra !== '') { $pdo->exec("UPDATE pouzivatelia SET $extra WHERE id = $id"); }
        return $id;
    };
    $u = $vloz('t_prihl_a');

    // --- dobré heslo
    t('dobre heslo = OK', Prihlasenie::spracuj('t_prihl_a', $heslo, $ip) === Prihlasenie::OK);
    t('relacia nesie id', Relacia::id() === $u);
    t('posledne_prihlasenie nastavene', $val('SELECT posledne_prihlasenie IS NOT NULL FROM pouzivatelia WHERE id=?', [$u]) == 1);
    t('prve prihlasenie: ziadne predchadzajuce', array_key_exists('predchadzajuce_prihlasenie', $_SESSION) && $_SESSION['predchadzajuce_prihlasenie'] === null);
    $_SESSION = [];
    $pdo->exec("UPDATE pouzivatelia SET posledne_prihlasenie = '2026-01-02 03:04:05' WHERE id = $u");
    t('druhe prihlasenie = OK', Prihlasenie::spracuj('t_prihl_a', $heslo, $ip) === Prihlasenie::OK);
    t('druhe prihlasenie ukaze predchadzajuce (nie aktualne)', ($_SESSION['predchadzajuce_prihlasenie'] ?? null) === '2026-01-02 03:04:05');
    $_SESSION = [];

    // --- zlé heslo, neznáme meno: rovnaký výsledok
    t('zle heslo = zlyhalo', Prihlasenie::spracuj('t_prihl_a', 'zle-heslo-zle-heslo', $ip) === Prihlasenie::ZLYHALO);
    t('pocitadlo = 1', (int)$val('SELECT neuspesne_prihlasenia FROM pouzivatelia WHERE id=?', [$u]) === 1);
    t('neznamy pouzivatel = zlyhalo', Prihlasenie::spracuj('t_prihl_neexistuje', $heslo, $ip) === Prihlasenie::ZLYHALO);
    t('prazdne heslo = zlyhalo', Prihlasenie::spracuj('t_prihl_a', '', $ip) === Prihlasenie::ZLYHALO);
    t('priliš dlhe heslo = zlyhalo', Prihlasenie::spracuj('t_prihl_a', str_repeat('x', 2000), $ip) === Prihlasenie::ZLYHALO);

    // --- zamknutie po 5 zlyhaniach (2 uz boli: zle heslo + prazdne/dlhe sa nepocitaju? zistime z DB)
    $pred = (int)$val('SELECT neuspesne_prihlasenia FROM pouzivatelia WHERE id=?', [$u]);
    for ($i = $pred; $i < 5; $i++) { Prihlasenie::spracuj('t_prihl_a', 'zle-heslo-zle-heslo', $ip); }
    t('po 5 zlyhaniach je ucet zamknuty', $val('SELECT zamknuty_do > NOW() FROM pouzivatelia WHERE id=?', [$u]) == 1);
    $cnt = (int)$val('SELECT neuspesne_prihlasenia FROM pouzivatelia WHERE id=?', [$u]);
    t('dobre heslo pocas zamknutia = zlyhalo', Prihlasenie::spracuj('t_prihl_a', $heslo, $ip) === Prihlasenie::ZLYHALO);
    t('zamknuty ucet pocitadlo nezvysuje', (int)$val('SELECT neuspesne_prihlasenia FROM pouzivatelia WHERE id=?', [$u]) === $cnt);
    $_SESSION = [];

    // --- neoverený e-mail (pravidlo A), neaktívny účet
    $n = $vloz('t_prihl_n', 'email_overeny_o = NULL');
    t('neoverený e-mail = zlyhalo (aj so spravnym heslom)', Prihlasenie::spracuj('t_prihl_n', $heslo, $ip) === Prihlasenie::ZLYHALO);
    t('neoverený e-mail pocitadlo nezvysuje', (int)$val('SELECT neuspesne_prihlasenia FROM pouzivatelia WHERE id=?', [$n]) === 0);
    t('neoverený: relacia nevznikla', Relacia::id() === null);
    $vloz('t_prihl_x', 'aktivny = 0');
    t('neaktivny ucet = zlyhalo', Prihlasenie::spracuj('t_prihl_x', $heslo, $ip) === Prihlasenie::ZLYHALO);

    // --- limit pokusov z IP (20 za 15 minút)
    $ipLimit = '198.51.100.9';
    $ipH = Prihlasenie::hashIp($ipLimit);
    for ($i = 0; $i < 20; $i++) {
        $pdo->prepare('INSERT INTO prihlasovacie_pokusy (ip_hash, meno_hash, uspesny) VALUES (?, NULL, 0)')->execute([$ipH]);
    }
    $v = $vloz('t_prihl_l');
    t('limit IP = LIMIT (aj s dobrym heslom)', Prihlasenie::spracuj('t_prihl_l', $heslo, $ipLimit) === Prihlasenie::LIMIT);

    // --- 2FA
    $d = $vloz('t_prihl_d', "dvojfaktor_zapnuty = 1");
    $pdo->prepare('UPDATE pouzivatelia SET dvojfaktor_tajomstvo = ? WHERE id = ?')->execute([Dvojfaktor::zasifruj($tajomstvo), $d]);
    t('2FA: dobre heslo = DVOJFAKTOR', Prihlasenie::spracuj('t_prihl_d', $heslo, '192.0.2.10') === Prihlasenie::DVOJFAKTOR);
    t('2FA: este nie je prihlaseny', Relacia::id() === null && Relacia::cakanie2fa() !== null);
    $kod = Dvojfaktor::kod($kluc, intdiv(time(), 30));
    t('2FA: zly kod = zlyhalo', Prihlasenie::overDvojfaktor('000000' === $kod ? '111111' : '000000', '192.0.2.10') === Prihlasenie::ZLYHALO);
    t('2FA: dobry kod = OK', Prihlasenie::overDvojfaktor($kod, '192.0.2.10') === Prihlasenie::OK);
    t('2FA: prihlaseny po kode', Relacia::id() === $d);
    $_SESSION = [];
    Prihlasenie::spracuj('t_prihl_d', $heslo, '192.0.2.10');
    t('2FA: opakovany rovnaky kod = zlyhalo (ochrana proti opakovaniu)', Prihlasenie::overDvojfaktor($kod, '192.0.2.10') === Prihlasenie::ZLYHALO);
    t('2FA: bez cakania = zlyhalo', (function () { $_SESSION = []; return Prihlasenie::overDvojfaktor('123456', '192.0.2.10'); })() === Prihlasenie::ZLYHALO);
    $_SESSION = [];

    // --- záložný kód pri prihlásení (jednorazový, bez ohľadu na veľkosť písmen a pomlčku)
    $pdo->prepare('INSERT INTO zalozne_kody (id_pouzivatelia, kod_hash) VALUES (?, ?)')->execute([$d, Dvojfaktor::hashZalozneho('abcde23456')]);
    Prihlasenie::spracuj('t_prihl_d', $heslo, '192.0.2.10');
    t('zalozny kod: zly = zlyhalo', Prihlasenie::overDvojfaktor('zzzzz-22222', '192.0.2.10') === Prihlasenie::ZLYHALO);
    t('zalozny kod: platny (velke pismena, pomlcka) = OK', Prihlasenie::overDvojfaktor('ABCDE-23456', '192.0.2.10') === Prihlasenie::OK);
    $_SESSION = [];
    Prihlasenie::spracuj('t_prihl_d', $heslo, '192.0.2.10');
    t('zalozny kod: druhy raz = zlyhalo', Prihlasenie::overDvojfaktor('abcde23456', '192.0.2.10') === Prihlasenie::ZLYHALO);
    $_SESSION = [];

    // --- zapamätanie zariadenia
    $cookieNazov = \Hsh\Jadro\Hlavicky::jeHttps() ? '__Host-hsh_2fa' : 'hsh_2fa';
    $dalsi = Dvojfaktor::kod($kluc, intdiv(time(), 30) + 1);
    Prihlasenie::spracuj('t_prihl_d', $heslo, '192.0.2.10');
    t('zapamatanie: kod so zaskrtnutim = OK', Prihlasenie::overDvojfaktor($dalsi, '192.0.2.10', true, 'Test prehliadac 1.0') === Prihlasenie::OK);
    t('zapamatanie: zariadenie sa ulozilo v DB', (int)$val('SELECT COUNT(*) FROM dovercive_zariadenia WHERE id_pouzivatelia=?', [$d]) === 1);
    $_SESSION = [];
    $tok = rtrim(strtr(base64_encode(random_bytes(32)), '+/', '-_'), '=');
    Db::vola('sp_dovercive_zariadenie_pridaj', [$d, \Hsh\Pouzivatelia\ZapamatanieZariadenia::hashTokenu($tok), 'test']);
    unset($_COOKIE[$cookieNazov]);
    t('zapamatanie: bez cookie sa pyta kod', Prihlasenie::spracuj('t_prihl_d', $heslo, '192.0.2.10') === Prihlasenie::DVOJFAKTOR);
    $_SESSION = [];
    $_COOKIE[$cookieNazov] = rtrim(strtr(base64_encode(random_bytes(32)), '+/', '-_'), '=');
    t('zapamatanie: cudzia cookie sa pyta kod', Prihlasenie::spracuj('t_prihl_d', $heslo, '192.0.2.10') === Prihlasenie::DVOJFAKTOR);
    $_SESSION = [];
    $_COOKIE[$cookieNazov] = 'zly tvar';
    t('zapamatanie: zly tvar cookie sa pyta kod', Prihlasenie::spracuj('t_prihl_d', $heslo, '192.0.2.10') === Prihlasenie::DVOJFAKTOR);
    $_SESSION = [];
    $_COOKIE[$cookieNazov] = $tok;
    t('zapamatanie: platna cookie = prihlasenie bez kodu', Prihlasenie::spracuj('t_prihl_d', $heslo, '192.0.2.10') === Prihlasenie::OK);
    t('zapamatanie: relacia nesie id', Relacia::id() === $d);
    $_SESSION = [];
    t('zapamatanie: zle heslo aj s cookie = zlyhalo', Prihlasenie::spracuj('t_prihl_d', 'zle-heslo-zle-heslo', '192.0.2.10') === Prihlasenie::ZLYHALO);
    $pdo->exec("UPDATE pouzivatelia SET heslo_zmenene_o = NOW() + INTERVAL 2 SECOND WHERE id = $d");
    t('zapamatanie: po zmene hesla sa pyta kod', Prihlasenie::spracuj('t_prihl_d', $heslo, '192.0.2.10') === Prihlasenie::DVOJFAKTOR);
    $_SESSION = [];
    $pdo->exec("UPDATE pouzivatelia SET heslo_zmenene_o = NULL WHERE id = $d");
    \Hsh\Pouzivatelia\ZapamatanieZariadenia::zrusVsetky($d);
    t('zapamatanie: po zruseni sa pyta kod', Prihlasenie::spracuj('t_prihl_d', $heslo, '192.0.2.10') === Prihlasenie::DVOJFAKTOR);
    $_SESSION = [];
    unset($_COOKIE[$cookieNazov]);

    // --- platnosť relácie po zmene hesla a deaktivácii
    $zac = time() - 60;
    $pl = fn(int $id, int $z) => (int)(Db::vola('sp_pouzivatelia_relacia_platna', [$id, $z])[0]['platna'] ?? 0);
    t('relacia platna pred zmenou hesla', $pl($u, $zac) === 1);
    $pdo->exec("UPDATE pouzivatelia SET heslo_zmenene_o = NOW() WHERE id = $u");
    t('relacia starsia ako zmena hesla = neplatna', $pl($u, $zac) === 0);
    t('nova relacia po zmene hesla = platna', $pl($u, time() + 1) === 1);

    // --- práva a zoznam
    $pdo->exec("INSERT INTO pouzivatelia_role (id_pouzivatelia, id_role) SELECT $u, id FROM role WHERE kod = 'admin'");
    t('admin bez 2FA nema ziadne prava (022)', Prava::moje($u) === []);
    $pdo->exec("UPDATE pouzivatelia SET dvojfaktor_zapnuty = 1 WHERE id = $u");
    $prava = Prava::moje($u);
    t('admin ma 21 prav (8 pouzivatelia + 2 nastavenia + 3 texty + 7 stolove_hry + 1 vzhlad)', count($prava) === 21 && in_array('pouzivatelia.zobrazit', $prava, true));
    $zoznam = Db::vola('sp_pouzivatelia_zoznam', [$u, 't_prihl_', null, 1, 20]);
    t('zoznam vrati testovacich pouzivatelov', count($zoznam) >= 5);
    t('zoznam neobsahuje hash ani tajomstvo', !array_key_exists('heslo_hash', $zoznam[0]) && !array_key_exists('dvojfaktor_tajomstvo', $zoznam[0]));
    $bez = $vloz('t_prihl_bez');
    $zamietnute = false;
    try { Db::vola('sp_pouzivatelia_zoznam', [$bez, '', null, 1, 20]); } catch (DbChyba $e) { $zamietnute = $e->kod() === 'PRISTUP_ZAMIETNUTY'; }
    t('bez prava zoznam = PRISTUP_ZAMIETNUTY', $zamietnute);
    $nepovolena = false;
    try { Db::vola('DROP_TABLE', []); } catch (InvalidArgumentException) { $nepovolena = true; }
    t('nepovolena procedura sa nevykona', $nepovolena);
} finally {
    $pdo->rollBack();
}
$zostalo = (int)$val("SELECT COUNT(*) FROM pouzivatelia WHERE prihlasovacie_meno LIKE 't\\_prihl\\_%'");
t('po ROLLBACK nezostali testovacie ucty', $zostalo === 0);
t('po ROLLBACK ostal len povodny stav: ziadny t_prihl ucet a trvaly testovaci ucet t_test_2fa', (int)$val("SELECT COUNT(*) FROM pouzivatelia WHERE prihlasovacie_meno LIKE 't\_prihl\_%'") === 0 && (int)$val("SELECT COUNT(*) FROM pouzivatelia WHERE prihlasovacie_meno='t_test_2fa'") === 1);
ob_end_clean();
echo "OK: $ok, CHYB: $zle\n";
exit($zle === 0 ? 0 : 1);
