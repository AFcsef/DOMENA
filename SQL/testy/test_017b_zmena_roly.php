<?php
// Test SQL 017b (zmena roly pouzivatelovi, efektivne prava s nazvami, role pouzivatela). Vsetko v transakcii, na konci ROLLBACK.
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
$hash = '$argon2id$v=19$m=19456,t=2,p=1$' . str_repeat('A', 60);
$krok = intdiv(time(), 30);
function K(PDO $p, int ...$ids): int { global $krok; $p->exec('UPDATE pouzivatelia SET dvojfaktor_posledny_krok = NULL WHERE id IN (' . implode(',', $ids) . ')'); return $krok; }
$stav = fn() => implode(',', [z($p, 'SELECT COUNT(*) FROM role'), z($p, 'SELECT COUNT(*) FROM pouzivatelia_role'), z($p, 'SELECT COUNT(*) FROM pouzivatelia'), z($p, 'SELECT COUNT(*) FROM pouzivatelia_prava'), z($p, 'SELECT COUNT(*) FROM texty')]);
$pred = $stav();

$p->beginTransaction();
try {
    $adm = (int)z($p, "SELECT pr.id_pouzivatelia FROM pouzivatelia_role pr JOIN role r ON r.id=pr.id_role AND r.kod='admin' ORDER BY pr.id_pouzivatelia LIMIT 1");
    $ids = [];
    foreach (['t17_sprava', 't17_bez2fa', 't17_ciel', 't17_ciel2', 't17_admin2'] as $m) {
        $p->exec("INSERT INTO pouzivatelia (prihlasovacie_meno, email, email_overeny_o, heslo_hash) VALUES ('$m','$m@test.invalid',NOW(),'$hash')");
        $ids[$m] = (int)$p->lastInsertId();
    }
    $sp = $ids['t17_sprava']; $b2 = $ids['t17_bez2fa']; $ci = $ids['t17_ciel']; $c2 = $ids['t17_ciel2']; $a2 = $ids['t17_admin2'];
    $p->exec("UPDATE pouzivatelia SET dvojfaktor_zapnuty = 1, dvojfaktor_posledny_krok = NULL WHERE id IN ($sp, $adm, $a2)");
    $p->exec("INSERT INTO pouzivatelia_prava (id_pouzivatelia, id_prava, povolene) SELECT u.id, p.id, 1 FROM prava p JOIN pouzivatelia u ON u.id IN ($sp, $b2) WHERE p.aktivne=1"); // nie spravcovia, ale maju vsetky prava
    $rAdmin = (int)z($p, "SELECT id FROM role WHERE kod='admin'"); $rPouz = (int)z($p, "SELECT id FROM role WHERE kod='pouzivatel'");
    $p->exec("INSERT INTO role (kod, nazov, systemova) VALUES ('t17_redaktor','Redaktor test',0), ('t17_neaktivna','Neaktivna test',0)");
    $rRed = (int)z($p, "SELECT id FROM role WHERE kod='t17_redaktor'"); $rNea = (int)z($p, "SELECT id FROM role WHERE kod='t17_neaktivna'");
    $p->exec("UPDATE role SET aktivna=0 WHERE id=$rNea");
    $p->exec("INSERT INTO role_prava (id_role, id_prava) SELECT $rRed, id FROM prava WHERE kod IN ('texty.vidi','texty.upravit')");
    $p->exec("INSERT INTO pouzivatelia_role (id_pouzivatelia, id_role) VALUES ($ci, $rPouz), ($c2, $rPouz), ($a2, $rAdmin)");
    $pred_audit = (int)z($p, "SELECT COUNT(*) FROM audit_zmien WHERE akcia='pouzivatelia.role_vymen' AND uspesne=1");

    // --- pristup a validacia
    t('bez prava (bez2fa nema pravo cez rolu, ale ma priame) -> ma pravo spravovat, ale bez 2FA: DVOJFAKTOR_POTREBNY', str_contains(ch($p, "CALL sp_pouzivatelia_role_vymen($b2,$ci,$rPouz,$rRed," . K($p, $b2) . ")"), 'DVOJFAKTOR_POTREBNY'));
    t('bez prava vobec: zamietnute + audit', str_contains(ch($p, "CALL sp_pouzivatelia_role_vymen($c2,$ci,$rPouz,$rRed,$krok)"), 'PRISTUP_ZAMIETNUTY') && (int)z($p, "SELECT COUNT(*) FROM audit_zmien WHERE akcia='pouzivatelia.role_vymen' AND uspesne=0") >= 1);
    t('NULL a rovnake role: neplatna hodnota', str_contains(ch($p, "CALL sp_pouzivatelia_role_vymen($sp,$ci,$rPouz,$rPouz," . K($p, $sp) . ")"), 'NEPLATNA_HODNOTA') && str_contains(ch($p, "CALL sp_pouzivatelia_role_vymen($sp,NULL,$rPouz,$rRed,$krok)"), 'NEPLATNA_HODNOTA'));
    t('vlastna zmena zamietnuta', str_contains(ch($p, "CALL sp_pouzivatelia_role_vymen($sp,$sp,$rPouz,$rRed," . K($p, $sp) . ")"), 'VLASTNA_ZMENA'));
    t('neexistujuci pouzivatel', str_contains(ch($p, "CALL sp_pouzivatelia_role_vymen($sp,99999999,$rPouz,$rRed," . K($p, $sp) . ")"), 'POUZIVATEL_NEEXISTUJE'));
    t('neexistujuca rola', str_contains(ch($p, "CALL sp_pouzivatelia_role_vymen($sp,$ci,$rPouz,99999999," . K($p, $sp) . ")"), 'ROLA_NEEXISTUJE'));
    t('stara rola nie je priradena', str_contains(ch($p, "CALL sp_pouzivatelia_role_vymen($sp,$ci,$rRed,$rPouz," . K($p, $sp) . ")"), 'PRIRADENIE_NEEXISTUJE'));
    $p->exec("INSERT INTO pouzivatelia_role (id_pouzivatelia, id_role) VALUES ($c2, $rRed)");
    t('nova rola uz priradena', str_contains(ch($p, "CALL sp_pouzivatelia_role_vymen($sp,$c2,$rPouz,$rRed," . K($p, $sp) . ")"), 'UZ_PRIRADENA'));
    $p->exec("DELETE FROM pouzivatelia_role WHERE id_pouzivatelia=$c2 AND id_role=$rRed");
    t('nova rola neaktivna', str_contains(ch($p, "CALL sp_pouzivatelia_role_vymen($sp,$ci,$rPouz,$rNea," . K($p, $sp) . ")"), 'ROLA_NEAKTIVNA'));

    // --- posledny sprava
    $p->exec("DELETE FROM pouzivatelia_role WHERE id_pouzivatelia=$a2 AND id_role=$rAdmin");
    t('ne-spravca neodoberie admin rolu ani so vsetkymi pravami', str_contains(ch($p, "CALL sp_pouzivatelia_role_vymen($sp,$adm,$rAdmin,$rRed," . K($p, $sp) . ")"), 'PRISTUP_ZAMIETNUTY') && (int)z($p, "SELECT COUNT(*) FROM pouzivatelia_role WHERE id_pouzivatelia=$adm AND id_role=$rAdmin") === 1);

    // --- 2FA: zly kod nezmeni nic, platny kod zmeni, spotrebuje sa len pri uspechu
    K($p, $sp);
    t('stary krok TOTP: OVERENIE_2FA, role nezmenene', str_contains(ch($p, "CALL sp_pouzivatelia_role_vymen($sp,$ci,$rPouz,$rRed," . ($krok - 5) . ")"), 'OVERENIE_2FA') && (int)z($p, "SELECT COUNT(*) FROM pouzivatelia_role WHERE id_pouzivatelia=$ci AND id_role=$rPouz") === 1);
    t('chyba validacie nespotrebuje kod 2FA', (function () use ($p, $sp, $ci, $rPouz, $rNea, $krok) {
        K($p, $sp);
        ch($p, "CALL sp_pouzivatelia_role_vymen($sp,$ci,$rPouz,$rNea,$krok)");
        return z($p, "SELECT dvojfaktor_posledny_krok FROM pouzivatelia WHERE id=$sp") === null;
    })());
    t('pred zmenou nema pravo texty.upravit', (int)z($p, "SELECT fn_ma_pravo($ci,'texty.upravit')") === 0);
    K($p, $sp);
    $p->exec("CALL sp_pouzivatelia_role_vymen($sp,$ci,$rPouz,$rRed,$krok)");
    t('zmena prebehla: stara rola preč, nova je', (int)z($p, "SELECT COUNT(*) FROM pouzivatelia_role WHERE id_pouzivatelia=$ci AND id_role=$rPouz") === 0 && (int)z($p, "SELECT COUNT(*) FROM pouzivatelia_role WHERE id_pouzivatelia=$ci AND id_role=$rRed") === 1);
    t('zmena platí hned (nove pravo)', (int)z($p, "SELECT fn_ma_pravo($ci,'texty.upravit')") === 1);
    t('audit: stara -> nova, 1 zaznam', (int)z($p, "SELECT COUNT(*) FROM audit_zmien WHERE akcia='pouzivatelia.role_vymen' AND uspesne=1 AND zmeny='pouzivatel -> t17_redaktor' AND id_objektu=$ci") === 1 && (int)z($p, "SELECT COUNT(*) FROM audit_zmien WHERE akcia='pouzivatelia.role_vymen' AND uspesne=1") === $pred_audit + 1);
    t('kod 2FA sa spotreboval (rovnaky krok znova nejde)', str_contains(ch($p, "CALL sp_pouzivatelia_role_vymen($sp,$c2,$rPouz,$rRed,$krok)"), 'OVERENIE_2FA'));

    // --- druhy admin: odobratie admin role uz ide
    $p->exec("INSERT INTO pouzivatelia_role (id_pouzivatelia, id_role) VALUES ($a2, $rAdmin)");
    K($p, $a2);
    $p->exec("CALL sp_pouzivatelia_role_vymen($a2,$adm,$rAdmin,$rRed,$krok)");
    t('s druhym adminom sa admin rola odobrat da', (int)z($p, "SELECT COUNT(*) FROM pouzivatelia_role WHERE id_pouzivatelia=$adm AND id_role=$rAdmin") === 0);

    // --- role pouzivatela a efektivne prava s nazvami
    $rz = rows($p, "CALL sp_pouzivatelia_role_zoznam($sp,$ci)");
    t('role_zoznam: 1 rola Redaktor test', count($rz) === 1 && $rz[0]['kod'] === 't17_redaktor' && isset($rz[0]['nazov'], $rz[0]['aktivna']));
    t('role_zoznam: vlastne role vidi aj bez prava zobrazit', count(rows($p, "CALL sp_pouzivatelia_role_zoznam($ci,$ci)")) === 1);
    t('role_zoznam: cudzie bez prava zamietnute', str_contains(ch($p, "CALL sp_pouzivatelia_role_zoznam($c2,$ci)"), 'PRISTUP_ZAMIETNUTY'));
    $ef = rows($p, "CALL sp_pouzivatelia_efektivne_prava($sp,$ci)");
    t('efektivne prava: kod + komponent_nazov + nazov + akcia, 2 prava modulu texty', count($ef) === 2 && isset($ef[0]['kod'], $ef[0]['komponent_nazov'], $ef[0]['nazov'], $ef[0]['akcia']) && $ef[0]['komponent_nazov'] === 'Texty a bubliny');
    $efA = rows($p, "CALL sp_pouzivatelia_efektivne_prava($a2,$a2)");
    t('efektivne prava admina: vsetky aktivne prava', count($efA) === (int)z($p, 'SELECT COUNT(*) FROM prava WHERE aktivne=1'));
    t('efektivne prava: cudzie bez prava zamietnute', str_contains(ch($p, "CALL sp_pouzivatelia_efektivne_prava($c2,$ci)"), 'PRISTUP_ZAMIETNUTY'));
    t('texty 017b-d: 27 (18 + 2 z 022 + 4 z 034 + 3 z 054), e-mail telo ma povinne symboly', (int)z($p, "SELECT COUNT(*) FROM texty WHERE kluc LIKE 'detail.%' OR kluc LIKE 'email.zmena_roly.%'") === 27 && z($p, "SELECT povinne_parametre FROM texty WHERE kluc='email.zmena_roly.telo'") === 'rola,opravnenia');
} catch (Throwable $x) {
    $zle++; echo 'VYNIMKA: ' . $x->getMessage() . "\n";
}
$p->rollBack();
$po = $stav();
t('po ROLLBACK je stav DB rovnaky', $pred === $po);
echo "Po ROLLBACK: $po\n";
echo "Vysledok: $ok OK, $zle chyb\n";
exit($zle > 0 ? 1 : 0);