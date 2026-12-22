<?php
// Limity pokusov a vyprsanie odkazov, pozvanok a zapamataneho zariadenia. ROLLBACK.
require __DIR__ . '/spolocne.php';
$h = fn(string $x) => hash('sha256', 'lim' . $x);
$pred = $stav();
$pocty = fn() => z("SELECT CONCAT((SELECT COUNT(*) FROM pozvanky),',',(SELECT COUNT(*) FROM overovacie_tokeny),',',(SELECT COUNT(*) FROM dovercive_zariadenia),',',(SELECT COUNT(*) FROM prihlasovacie_pokusy))");
$pred2 = $pocty();
$p->beginTransaction();
try {
    foreach (['sp', 'u', 'n'] as $n) { $p->exec("INSERT INTO pouzivatelia (prihlasovacie_meno,email,email_overeny_o,heslo_hash) VALUES ('tl_$n','tl_$n@test.invalid'," . ($n === 'n' ? 'NULL' : 'NOW()') . ",'$hash')"); $id[$n] = (int)$p->lastInsertId(); }
    ['sp' => $sp, 'u' => $u] = $id;
    $p->exec("INSERT INTO pouzivatelia_prava (id_pouzivatelia,id_prava,povolene) SELECT $sp,id,1 FROM prava WHERE kod='pouzivatelia.pozyvat'");
    // zabudnute heslo: najviac 3 za hodinu, predosly odkaz prestane platit
    $vysl = [];
    for ($i = 1; $i <= 5; $i++) { ch("CALL sp_overovacie_tokeny_poziadaj('tl_u@test.invalid','reset_hesla','" . $h("r$i") . "',@o)"); $vysl[] = z('SELECT @o') === null ? 0 : 1; }
    t('obnova hesla: 3 za hodinu, dalsie sa nevytvoria', $vysl === [1, 1, 1, 0, 0]);
    $reset = fn(string $k) => ch("CALL sp_pouzivatelia_heslo_reset('" . $h($k) . "','$hash')");
    t('starsi odkaz na heslo neplati', $reset('r1') === 'TOKEN_NEPLATNY' && $reset('r2') === 'TOKEN_NEPLATNY');
    $p->exec("UPDATE overovacie_tokeny SET platne_do = NOW() - INTERVAL 1 SECOND WHERE token_hash='" . $h('r3') . "'");
    t('vyprsany odkaz na heslo neplati', $reset('r3') === 'TOKEN_NEPLATNY');
    $p->exec("UPDATE overovacie_tokeny SET platne_do = NOW() + INTERVAL 5 MINUTE WHERE token_hash='" . $h('r3') . "'");
    t('platny odkaz raz prejde, druhykrat nie', $reset('r3') === '' && $reset('r3') === 'TOKEN_NEPLATNY');
    ch("CALL sp_overovacie_tokeny_poziadaj('tl_neexistuje@test.invalid','reset_hesla','" . $h('x') . "',@o)");
    t('neznamy e-mail: bez chyby a bez tokenu', z('SELECT @o') === null);
    ch("CALL sp_overovacie_tokeny_poziadaj('tl_n@test.invalid','registracia','" . $h('v') . "',@o)");
    $p->exec("UPDATE overovacie_tokeny SET platne_do = NOW() - INTERVAL 1 SECOND WHERE token_hash='" . $h('v') . "'");
    t('vyprsany overovaci odkaz neplati', ch("CALL sp_overovacie_tokeny_over('" . $h('v') . "',@a,@b)") === 'TOKEN_NEPLATNY');
    // pozvanky
    $vytvor = fn(string $m) => ch("CALL sp_pozvanky_vytvor($sp,'$m@test.invalid',NULL,'" . $h($m) . "',@p)");
    $prijmi = fn(string $m, string $meno) => ch("CALL sp_pozvanky_prijmi('" . $h($m) . "','$meno','$hash','" . $h('o' . $meno) . "',0,@p)");
    t('pozvanka vytvorena', $vytvor('tl_p1') === '');
    $p->exec("UPDATE pozvanky SET platne_do = NOW() - INTERVAL 1 SECOND WHERE email='tl_p1@test.invalid'");
    t('vyprsana pozvanka sa neda prijat', $prijmi('tl_p1', 'tl_prijaty') === 'POZVANKA_NEPLATNA');
    $p->exec("UPDATE pozvanky SET platne_do = NOW() + INTERVAL 1 DAY WHERE email='tl_p1@test.invalid'");
    t('pozvanka plati raz', $prijmi('tl_p1', 'tl_prijaty') === '' && $prijmi('tl_p1', 'tl_prijaty2') === 'POZVANKA_NEPLATNA');
    t('nova pozvanka na ten isty e-mail zrusi staru', $vytvor('tl_p2') === '' && ch("CALL sp_pozvanky_vytvor($sp,'tl_p2@test.invalid',NULL,'" . $h('p2b') . "',@p)") === '' && $prijmi('tl_p2', 'tl_prijaty3') === 'POZVANKA_NEPLATNA');
    $limit = (int)z("SELECT fn_nastavenie('pozvanky_limit_den')"); $n = 3; $posl = '';
    while ($posl === '' && $n <= $limit + 3) { $posl = $vytvor("tl_l$n"); if ($posl === '') { $n++; } }
    t("denny limit pozvanok ($limit)", $posl === 'LIMIT_POZVANOK' && (int)z("SELECT COUNT(*) FROM pozvanky WHERE id_pouzivatelia_pozval=$sp") === $limit);
    // zapamatane zariadenie
    zapni($u);
    $p->exec("INSERT INTO dovercive_zariadenia (id_pouzivatelia,token_hash,platne_do) VALUES ($u,'" . $h('z') . "',NOW() + INTERVAL 1 DAY)");
    $zar = function () use ($u, $h) { ch("CALL sp_dovercive_zariadenie_over($u,'" . $h('z') . "',@k)"); return (int)z('SELECT @k'); };
    t('zapamatane zariadenie plati', $zar() === 1);
    $p->exec("UPDATE dovercive_zariadenia SET platne_do = NOW() - INTERVAL 1 SECOND WHERE id_pouzivatelia=$u");
    t('po vyprsani neplati', $zar() === 0);
    // pocitadlo pokusov z adresy: len za posledne okno
    $ip = $h('ip');
    $p->exec("INSERT INTO prihlasovacie_pokusy (ip_hash,uspesny,cas) VALUES ('$ip',0,NOW()),('$ip',0,NOW() - INTERVAL 20 MINUTE)");
    t('limit adresy rata len poslednych 15 minut', (int)rows("CALL sp_prihlasovacie_pokusy_pocet_ip('$ip',15)")[0]['pokusov'] === 1);
} catch (Throwable $e) {
    $zle++; echo 'VYNIMKA: ' . $e->getMessage() . ' r. ' . $e->getLine() . "\n";
}
$p->rollBack();
t('po ROLLBACK je stav DB rovnaky', $pred === $stav() && $pred2 === $pocty());
echo "Vysledok: $ok OK, $zle chyb\n";
exit($zle > 0 ? 1 : 0);