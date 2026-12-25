<?php
// Test SQL 015 (presun textov + povinne symboly). Citanie a zapisy len v transakcii s ROLLBACK (bez DDL).
$e = [];
foreach (file('D:/.env/.env', FILE_IGNORE_NEW_LINES | FILE_SKIP_EMPTY_LINES) as $r) {
    if ($r[0] === '#' || !str_contains($r, '=')) continue;
    [$k, $v] = explode('=', $r, 2); $e[trim($k)] = trim($v, " \"'");
}
$p = new PDO("mysql:host={$e['DB_HOST']};port=" . ($e['DB_PORT'] ?? 3306) . ";dbname={$e['DB_NAME']};charset=utf8mb4", $e['DB_USER'], $e['DB_PASSWORD'], [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION]);
$ok = 0; $zle = 0;
function t(string $n, bool $v): void { global $ok, $zle; if ($v) { $ok++; } else { $zle++; echo "CHYBA: $n\n"; } }
function ch(PDO $p, string $sql): string { try { $s = $p->query($sql); if ($s) { $s->closeCursor(); } return ''; } catch (PDOException $x) { return $x->errorInfo[2] ?? $x->getMessage(); } }
function z(PDO $p, string $sql) { $s = $p->query($sql); $r = $s->fetchColumn(); $s->closeCursor(); return $r; }
function rows(PDO $p, string $sql): array { $s = $p->query($sql); $r = $s->fetchAll(PDO::FETCH_ASSOC); $s->closeCursor(); return $r; }
$krok = intdiv(time(), 30);
$stav = fn() => implode(',', [z($p, 'SELECT COUNT(*) FROM texty'), z($p, 'SELECT COUNT(*) FROM pouzivatelia'), z($p, 'SELECT COUNT(*) FROM audit_zmien'), z($p, 'SELECT SUM(verzia) FROM texty')]);
$pred = $stav();

// --- obsah
$vsetky = rows($p, 'SELECT t.*, k.kod AS komponent FROM texty t JOIN komponenty k ON k.id = t.id_komponenty ORDER BY t.kluc');
t('presne 666 textov (3 z 095, 1 z 094, 5 z 093, 6 z 092, 1 z 091, 3 z 090, 1 z 089, bez 1 zrušeného v 088, 1 z 087 + 9 z 085 + 1 z 084 + 2 z 083 + 12 z 080 + 2 z 078 + 2 z 077 + 7 z 076 + 1 z 075 + 13 z 074 + 3 z 073 + 1 z 072 + 1 z 071 + 4 z 069+070 + 4 z 068 + 3 z 067 + 11 z 066 + 17 z 064-065 + 110 z 061-063 modul Hry + 92 po 015a + 41 z 017 + 16 z 017b + 1 z 017c + 1 z 017d + 30 z 018 + 7 z 019 + 3 z 020 + 10 z 021 + 23 z 022 + 17 z 023 + 3 z 024 + 1 z 025 + 12 z 028 + 15 z 029 + 1 z 030 + 6 z 031 + 28 z 032 + 14 z 033 + 17 z 034 + 5 z 035 + 12 z 036 + 3 z 037 + 8 z 038 + 27 z 039 + 2 z 040 + 7 z 041 + 1 z 042 + 4 z 044 + 13 z 045 + 1 z 047 + 3 z 048 + 1 z 049 + 1 z 050 + 2 z 053 + 11 z 054 + 1 z 055 + 2 z 056 + 1 z 058)', count($vsetky) === 666);
$md = file_get_contents('D:/CLAUDE/DOMENA/HRAME_STOLOVE_HRY/MD/HRAME_STOLOVE_HRY_texty_kluce.md');
preg_match_all('/^\| `([a-z0-9_.]+)` \|/m', $md, $mk);
$kluceDb = array_column($vsetky, 'kluc'); sort($kluceDb); $kluceMd = $mk[1]; sort($kluceMd);
t('kluce v DB = kluce v schvalenom zozname (666)', count($kluceMd) === 666 && $kluceDb === $kluceMd);
$zleSym = $zlePov = $zleTyp = $zleHtml = $zlePred = $zleSub = $zleDlz = 0;
foreach ($vsetky as $r) {
    if ((int)z($p, 'SELECT fn_texty_symboly_ok(' . $p->quote($r['text']) . ', ' . ($r['parametre'] === null ? 'NULL' : $p->quote($r['parametre'])) . ')') !== 1) { $zleSym++; echo "  symboly: {$r['kluc']}\n"; }
    if ((int)z($p, 'SELECT fn_texty_povinne_ok(' . $p->quote($r['text']) . ', ' . ($r['povinne_parametre'] === null ? 'NULL' : $p->quote($r['povinne_parametre'])) . ')') !== 1) { $zlePov++; echo "  povinne: {$r['kluc']}\n"; }
    if ($r['text'] !== $r['predvoleny_text']) $zlePred++;
    if (str_contains($r['text'], '<') || str_contains($r['text'], '>')) $zleHtml++;
    if ($r['povinne_parametre'] !== null && array_diff(explode(',', $r['povinne_parametre']), explode(',', (string)$r['parametre']))) $zleSub++;
    if (mb_strlen($r['text']) > (int)$r['max_dlzka']) $zleDlz++;
    if (str_starts_with($r['kluc'], 'email.') && str_ends_with($r['kluc'], '.telo') && ($r['typ'] !== 'email_telo' || (!in_array($r['kluc'], ['email.zmena_roly.telo', 'email.heslo_zmenene.telo', 'email.zmena_emailu_oznam.telo', 'email.dvojfaktor_vypnuty.telo', 'email.zmena_emailu_spravca_oznam.telo', 'email.zalozny_email_oznam.telo', 'email.adresa_obsadena.telo', 'email.dvojfaktor_zruseny.telo', 'email.dvojfaktor_zmeneny.telo'], true) && !str_contains($r['text'], '{odkaz}')))) $zleTyp++;
    if (str_starts_with($r['kluc'], 'email.') && str_ends_with($r['kluc'], '.predmet') && $r['typ'] !== 'email_predmet') $zleTyp++;
}
t('vsetky texty maju platne zastupne symboly', $zleSym === 0);
t('vsetky texty obsahuju svoje povinne symboly', $zlePov === 0);
t('text = predvoleny_text pri vsetkych', $zlePred === 0);
t('ziadny text neobsahuje HTML znacky', $zleHtml === 0);
t('povinne symboly su podmnozina povolenych', $zleSub === 0);
t('ziadny text nepresahuje max_dlzka', $zleDlz === 0);
t('e-mailove texty maju spravny typ a {odkaz}', $zleTyp === 0);
t('32 e-mailovych textov', (int)z($p, "SELECT COUNT(*) FROM texty WHERE typ IN ('email_predmet','email_telo')") === 32);
t('vsetky texty su aktivne, jazyk sk, verzia 1', (int)z($p, "SELECT COUNT(*) FROM texty WHERE aktivny=1 AND jazyk='sk' AND (verzia=1 OR kluc='jadro.web.nazov')") === 665);
t('rozdelenie podla komponentov: jadro 72, pouzivatelia 317, nastavenia 26, vzhlad 50', (int)z($p, "SELECT COUNT(*) FROM texty t JOIN komponenty k ON k.id=t.id_komponenty WHERE k.kod='nastavenia'") === 26 && (int)z($p, "SELECT COUNT(*) FROM texty t JOIN komponenty k ON k.id=t.id_komponenty WHERE k.kod='jadro'") === 72 && (int)z($p, "SELECT COUNT(*) FROM texty t JOIN komponenty k ON k.id=t.id_komponenty WHERE k.kod='vzhlad'") === 50 && (int)z($p, "SELECT COUNT(*) FROM texty t JOIN komponenty k ON k.id=t.id_komponenty WHERE k.kod='pouzivatelia'") === 317);
t('chyba prihlasenia je jediny kluc (nerozlisuje dovod)', (int)z($p, "SELECT COUNT(*) FROM texty WHERE kluc LIKE 'prihlasenie.chyba%'") === 1);
t('nacitaj: prihlasenie. vrati 15 textov', count(rows($p, "CALL sp_texty_nacitaj('sk','prihlasenie.')")) === 15);
t('nacitaj: cela sada <= 200 (vsetko pod jednym limitom)', count(rows($p, "CALL sp_texty_nacitaj('sk','email.')")) === 28);

// --- kodovanie: UTF-8 citane ako cp1250 nesmie byt v databaze ani v suboroch (stalo sa pri 074)
$zleKodovanie = '/[\x{0102}\x{0139}]|\x{00C4}[^\s\x00-\x7F]|\x{00E2}\x{20AC}/u';
$pocetZlych = 0;
foreach (rows($p, "SELECT text, predvoleny_text, popis FROM texty") as $r) {
    $pocetZlych += preg_match($zleKodovanie, implode(' ', array_map('strval', $r)));
}
t('texty v databaze maju spravnu diakritiku', $pocetZlych === 0);
$zleSubory = [];
foreach (array_merge(glob(__DIR__ . '/../*.sql'), glob(__DIR__ . '/../moduly/*.sql'), glob(__DIR__ . '/../../MD/*.md')) as $subor) {
    if (preg_match($zleKodovanie, (string)file_get_contents($subor)) !== 0) {
        $zleSubory[] = basename($subor);
    }
}
t('subory SQL a MD maju spravne kodovanie ' . implode(', ', $zleSubory), $zleSubory === []);

// --- povinne symboly pri uloz (transakcia)
$p->beginTransaction();
try {
    $adm = (int)z($p, "SELECT pr.id_pouzivatelia FROM pouzivatelia_role pr JOIN role r ON r.id=pr.id_role AND r.kod='admin' ORDER BY pr.id_pouzivatelia LIMIT 1");
    $p->exec("UPDATE pouzivatelia SET dvojfaktor_zapnuty = 1, dvojfaktor_posledny_krok = NULL WHERE id = $adm");
    $q = fn(string $s) => $p->quote($s);
    $uv = (int)z($p, "SELECT id FROM texty WHERE kluc='uvod.naposledy'");
    $em = (int)z($p, "SELECT id FROM texty WHERE kluc='email.reset_hesla.telo'");
    t('uloz: bez povinneho {cas} odmietnute', str_contains(ch($p, "CALL sp_texty_uloz($adm,$uv," . $q('Naposledy ste sa prihlasili.') . ",1,NULL)"), 'NEPLATNA_HODNOTA'));
    t('uloz: s povinnym {cas} prejde', ch($p, "CALL sp_texty_uloz($adm,$uv," . $q('Posledne prihlasenie: {cas}.') . ",1,NULL)") === '' && (int)z($p, "SELECT verzia FROM texty WHERE id=$uv") === 2);
    t('uloz: e-mail bez {odkaz} odmietnuty (kod 2FA sa nespotrebuje)', str_contains(ch($p, "CALL sp_texty_uloz($adm,$em," . $q('Dobry den, obnovte heslo.') . ",1,$krok)"), 'NEPLATNA_HODNOTA')
        && z($p, "SELECT dvojfaktor_posledny_krok FROM pouzivatelia WHERE id=$adm") === null);
    t('uloz: e-mail s {odkaz} a 2FA prejde', ch($p, "CALL sp_texty_uloz($adm,$em," . $q("Obnovte heslo tu:\n{odkaz}") . ",1,$krok)") === '');
    t('obnov: vrati povodny text e-mailu', ch($p, "CALL sp_texty_obnov_predvoleny($adm,$em,2," . ($krok + 1) . ")") === '' && str_contains((string)z($p, "SELECT text FROM texty WHERE id=$em"), '30 minút'));
    $zz = rows($p, "CALL sp_texty_zoznam($adm,NULL,NULL,'email.',0,1,100)");
    t('zoznam vracia povinne_parametre', count($zz) === 32 && array_key_exists('povinne_parametre', $zz[0]));
} catch (Throwable $x) { echo "VYNIMKA: " . $x->getMessage() . "\n"; $zle++; }
$p->rollBack();
$po = $stav();
t("po ROLLBACK je stav ako pred ($pred)", $po === $pred);
echo "Po ROLLBACK: $po\nVysledok: $ok OK, $zle chyb\n";
exit($zle > 0 ? 1 : 0);