<?php
$e=[];foreach(file('D:/.env/.env',FILE_IGNORE_NEW_LINES|FILE_SKIP_EMPTY_LINES) as $r){if($r[0]==='#'||!str_contains($r,'='))continue;[$k,$v]=explode('=',$r,2);$e[trim($k)]=trim($v," \"'");}
$p=new PDO("mysql:host={$e['DB_HOST']};port=".($e['DB_PORT']??3306).";dbname={$e['DB_NAME']};charset=utf8mb4",$e['DB_USER'],$e['DB_PASSWORD'],[PDO::ATTR_ERRMODE=>PDO::ERRMODE_EXCEPTION]);
$m="('t_test_reg@test.invalid','t_test_reg2@test.invalid')";
if($argv[1]==='prava'){ echo 'prava: ',$p->exec("INSERT INTO pouzivatelia_prava (id_pouzivatelia,id_prava,povolene) SELECT 190,id,1 FROM prava WHERE kod IN ('pouzivatelia.pozyvat','pouzivatelia.zobrazit','pouzivatelia.spravovat')"),"\n"; exit; }
if($argv[1]==='spravca'){ echo 'docasny spravca: ',$p->exec("INSERT INTO pouzivatelia_role (id_pouzivatelia,id_role) SELECT 190,id FROM role WHERE kod='admin'"),"\n"; exit; }
if($argv[1]==='uklid'){
 $p->beginTransaction();
 echo 'historia ',$p->exec("DELETE h FROM pozvanky_historia h JOIN pozvanky z ON z.id=h.id_pozvanky WHERE z.email IN $m AND z.id_pouzivatelia_pozval=190"),
 ', pozvanky ',$p->exec("DELETE FROM pozvanky WHERE email IN $m AND id_pouzivatelia_pozval=190"),
 ', ucty ',$p->exec("DELETE FROM pouzivatelia WHERE email IN $m AND prihlasovacie_meno='t_test_reg'"),
 ', prava ',$p->exec("DELETE FROM pouzivatelia_prava WHERE id_pouzivatelia=190"),
 ', docasny spravca ',$p->exec("DELETE ur FROM pouzivatelia_role ur JOIN role r ON r.id=ur.id_role AND r.kod='admin' WHERE ur.id_pouzivatelia=190"),
 ', rola ',$p->exec("DELETE FROM role WHERE kod='t_test_rola3'"),"\n"; $p->commit(); }
foreach(['pouzivatelia','role','pouzivatelia_role','pouzivatelia_prava','pozvanky','pozvanky_historia','overovacie_tokeny'] as $t) echo $t,'=',$p->query("SELECT COUNT(*) FROM $t")->fetchColumn(),' '; echo "\n";