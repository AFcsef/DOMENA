<?php
// Roly a ich kombinacie (viac roli naraz, priame prava, platnost, deaktivacia, cakajuca rola, spravca). ROLLBACK.
require __DIR__ . '/spolocne.php';
$pred = $stav();
$p->beginTransaction();
try {
    $id = [];
    foreach (['sp', 'u', 'a', 'm', 'x'] as $n) { $p->exec("INSERT INTO pouzivatelia (prihlasovacie_meno,email,email_overeny_o,heslo_hash) VALUES ('tk_$n','tk_$n@test.invalid',NOW(),'$hash')"); $id[$n] = (int)$p->lastInsertId(); }
    ['sp' => $sp, 'u' => $u, 'a' => $a, 'm' => $mng, 'x' => $x] = $id;
    $p->exec("INSERT INTO role (kod,nazov) VALUES ('tk_a','A'),('tk_b','B'),('tk_c','C'),('tk_s','Silna'),('tk_m','Spravcovska')");
    foreach (['a', 'b', 'c', 's', 'm'] as $n) { $R[$n] = (int)z("SELECT id FROM role WHERE kod='tk_$n'"); }
    $R['admin'] = (int)z("SELECT id FROM role WHERE kod='admin'");
    $pr = fn(string $k): int => (int)z("SELECT id FROM prava WHERE kod='$k'");
    $daj = function (int $rola, string ...$k) use ($p, $pr) { foreach ($k as $kod) { $p->exec("INSERT INTO role_prava (id_role,id_prava) VALUES ($rola," . $pr($kod) . ')'); } };
    $prirad = fn(int $kto, int $rola, string $od = 'NULL', string $do = 'NULL') => $p->exec("INSERT INTO pouzivatelia_role (id_pouzivatelia,id_role,platne_od,platne_do) VALUES ($kto,$rola,$od,$do)");
    $priame = fn(int $kto, string $k, int $povolene, string $do = 'NULL') => $p->exec("INSERT INTO pouzivatelia_prava (id_pouzivatelia,id_prava,povolene,platne_do) VALUES ($kto," . $pr($k) . ",$povolene,$do)");
    $zrusPriame = fn(int $kto) => $p->exec("DELETE FROM pouzivatelia_prava WHERE id_pouzivatelia=$kto");
    $vyz = fn(int $kto): string => (string)z("SELECT fn_vyzadovane_overenie($kto)");
    $daj($R['a'], 'texty.vidi', 'nastavenia.zobrazit');
    $daj($R['b'], 'texty.vidi', 'texty.upravit');
    $daj($R['s'], 'pouzivatelia.zobrazit');
    $daj($R['m'], 'pouzivatelia.spravovat');
    $p->exec("UPDATE role SET overenie='aplikacia' WHERE id={$R['s']}");

    // zjednotenie
    t('bez roly ziadne pravo', pravo($u, 'texty.vidi') === 0 && $vyz($u) === 'ziadne');
    $prirad($u, $R['a']); $prirad($u, $R['b']);
    t('dve roly: zjednotenie prav', pravo($u, 'texty.vidi') && pravo($u, 'nastavenia.zobrazit') && pravo($u, 'texty.upravit') && !pravo($u, 'pouzivatelia.zobrazit'));
    $p->exec("DELETE FROM pouzivatelia_role WHERE id_pouzivatelia=$u AND id_role={$R['a']}");
    t('po odobrati jednej roly ostane spolocne pravo, ostatne zmizne', pravo($u, 'texty.vidi') && !pravo($u, 'nastavenia.zobrazit'));
    $prirad($u, $R['a']);
    // priame prava
    $priame($u, 'texty.vidi', 0);
    t('priamy zakaz prebije obe roly', !pravo($u, 'texty.vidi') && pravo($u, 'texty.upravit'));
    $zrusPriame($u); $priame($u, 'texty.vidi', 0, 'NOW() - INTERVAL 1 DAY');
    t('expirovany zakaz neplati', pravo($u, 'texty.vidi') === 1);
    $zrusPriame($u); $priame($u, 'pouzivatelia.zobrazit', 1);
    t('priame povolenie prida pravo', pravo($u, 'pouzivatelia.zobrazit') === 1);
    $zrusPriame($u);
    // platnost priradenia
    $prirad($x, $R['a'], 'NOW() + INTERVAL 1 DAY'); $prirad($x, $R['b'], 'NULL', 'NOW() - INTERVAL 1 DAY');
    t('buduce a expirovane priradenie nedava prava', !pravo($x, 'texty.vidi') && !pravo($x, 'texty.upravit'));
    // najprisnejsie overenie
    $prirad($u, $R['s']);
    t('kombinacia ziadne + aplikacia = aplikacia', $vyz($u) === 'aplikacia');
    t('bez 2FA: bezne roly platia, silna nie', pravo($u, 'texty.vidi') && pravo($u, 'texty.upravit') && !pravo($u, 'pouzivatelia.zobrazit'));
    t('po zapnuti 2FA plati vsetko', zapni($u) === '' && pravo($u, 'pouzivatelia.zobrazit') === 1);
    // deaktivovana rola a komponent, neaktivny ucet
    $p->exec("UPDATE role SET aktivna=0 WHERE id={$R['s']}");
    t('deaktivovana rola nedava prava ani nevyzaduje overenie', !pravo($u, 'pouzivatelia.zobrazit') && $vyz($u) === 'ziadne');
    $p->exec("UPDATE komponenty SET aktivny=0 WHERE kod='nastavenia'");
    t('vypnuty modul: pravo neplati', pravo($u, 'nastavenia.zobrazit') === 0);
    $p->exec("UPDATE komponenty SET aktivny=1 WHERE kod='nastavenia'");
    $p->exec("UPDATE pouzivatelia SET aktivny=0 WHERE id=$u");
    t('neaktivny ucet nema nic', !pravo($u, 'texty.vidi') && !pravo($u, 'texty.upravit'));
    // spravca
    $prirad($a, $R['admin']); $prirad($a, $R['a']);
    t('spravca bez 2FA: admin nic, bezna rola plati', pravo($a, 'texty.vidi') === 1 && pravo($a, 'texty.upravit') === 0);
    zapni($a); $priame($a, 'texty.upravit', 0);
    t('spravca s 2FA ma vsetko, priamy zakaz ho neobmedzi', pravo($a, 'texty.upravit') && pravo($a, 'pouzivatelia.spravovat') && $vyz($a) === 'aplikacia');

    // vymeny pri viacerych rolach
    $p->exec("UPDATE role SET aktivna=1 WHERE id={$R['s']}");
    $p->exec("UPDATE pouzivatelia SET dvojfaktor_zapnuty=1 WHERE id=$sp");
    foreach (['pouzivatelia.spravovat', 'pouzivatelia.zobrazit'] as $k) { $priame($sp, $k, 1); }
    $vym = fn(int $kto, int $z, int $na): string => ch("CALL sp_pouzivatelia_role_vymen($sp,$kto,$z,$na," . K($sp) . ')');
    $p->exec("DELETE FROM pouzivatelia_role WHERE id_pouzivatelia=$x"); $prirad($x, $R['a']); $prirad($x, $R['b']);
    t('vymena jednej z dvoch roli druhu necha', $vym($x, $R['a'], $R['c']) === '' && role($x) === 'tk_b,tk_c');
    t('vymena za uz drzanu rolu odmietnuta', $vym($x, $R['b'], $R['c']) === 'UZ_PRIRADENA');
    $vym($x, $R['b'], $R['s']);
    t('cakajuca popri inej role', role($x) === 'tk_b,tk_c,tk_s*');
    t('iny vyber na povodnej role zrusi cakajucu', $vym($x, $R['b'], $R['a']) === '' && role($x) === 'tk_a,tk_c');
    $vym($x, $R['a'], $R['s']); $p->exec("UPDATE role SET overenie='aplikacia' WHERE id={$R['b']}"); $vym($x, $R['c'], $R['b']);
    t('dve cakajuce naraz', role($x) === 'tk_a,tk_b*,tk_c,tk_s*' && $vyz($x) === 'aplikacia');
    t('zapnutie 2FA dokonci obe', zapni($x) === '' && role($x) === 'tk_b,tk_s');

    // co smie spravca pouzivatelov, ktory nie je Administrator
    $prirad($mng, $R['m']); $prirad($sp, $R['c']);
    $ako = fn(string $sql) => ch($sql);
    $vysl = [];
    $vysl['prida vlastnej role vsetky prava'] = zapni($mng) === '' && $ako("CALL sp_role_prava_uloz($mng,{$R['m']},'" . implode(',', array_column(rows('SELECT id FROM prava WHERE aktivne=1'), 'id')) . "',(SELECT verzia FROM role WHERE id={$R['m']})," . K($mng) . ')') === '';
    $vysl['prideli inemu uctu rolu Administrator'] = $ako("CALL sp_pouzivatelia_role_vymen($mng,$sp,{$R['c']},{$R['admin']}," . K($mng) . ')') === '';
    foreach ($vysl as $n => $v) { echo 'ZISTENIE: ne-spravca s pravom spravovat ' . $n . ': ' . ($v ? 'ANO' : 'nie') . "\n"; }
    // deaktivovana cakajuca rola
    $p->exec("INSERT INTO pouzivatelia (prihlasovacie_meno,email,email_overeny_o,heslo_hash) VALUES ('tk_y','tk_y@test.invalid',NOW(),'$hash')"); $y = (int)$p->lastInsertId();
    $prirad($y, $R['a']); $vym($y, $R['a'], $R['s']); $p->exec("UPDATE role SET aktivna=0 WHERE id={$R['s']}"); zapni($y);
    echo 'ZISTENIE: cakajuca rola medzitym deaktivovana, po zapnuti 2FA ostane: ' . role($y) . ' (pravo z povodnej roly: ' . (pravo($y, 'texty.vidi') ? 'ano' : 'nie') . ")\n";
} catch (Throwable $e) {
    $zle++; echo 'VYNIMKA: ' . $e->getMessage() . ' r. ' . $e->getLine() . "\n";
}
$p->rollBack();
t('po ROLLBACK je stav DB rovnaky', $pred === $stav());
echo "Vysledok: $ok OK, $zle chyb\n";
exit($zle > 0 ? 1 : 0);