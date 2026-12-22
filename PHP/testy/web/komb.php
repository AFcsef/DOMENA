<?php
# vytvor|zmaz skusobnych pouzivatelov a role (predpona tkomb_). Maze len to, co sam vytvoril (podla zoznamu id).
$e=[];foreach(file('D:/.env/.env',FILE_IGNORE_NEW_LINES|FILE_SKIP_EMPTY_LINES) as $r){if($r[0]==='#'||!str_contains($r,'='))continue;[$k,$v]=explode('=',$r,2);$e[trim($k)]=trim($v," \"'");}
$p=new PDO("mysql:host={$e['DB_HOST']};port=".($e['DB_PORT']??3306).";dbname={$e['DB_NAME']};charset=utf8mb4",$e['DB_USER'],$e['DB_PASSWORD'],[PDO::ATTR_ERRMODE=>PDO::ERRMODE_EXCEPTION]);
$zoznam=__DIR__.'/komb_id.json';
function stav(){global $p;$o=[];foreach(['pouzivatelia','role','pouzivatelia_role','pouzivatelia_prava','role_prava','pozvanky','pozvanky_historia','overovacie_tokeny','zalozne_kody','dovercive_zariadenia'] as $t)$o[]="$t=".$p->query("SELECT COUNT(*) FROM $t")->fetchColumn();return implode(' ',$o);}
if($argv[1]==='vytvor'){
 if($p->query("SELECT (SELECT COUNT(*) FROM pouzivatelia WHERE prihlasovacie_meno LIKE 'tkomb\\_%')+(SELECT COUNT(*) FROM role WHERE kod LIKE 'tkomb\\_%')")->fetchColumn()>0){fwrite(STDERR,"uz existuju\n");exit(1);}
 echo 'PRED ',stav(),"\n";
 $hash=password_hash($argv[2],PASSWORD_ARGON2ID,['memory_cost'=>19456,'time_cost'=>2,'threads'=>1]);
 $role=['zobrazit'=>['pouzivatelia.zobrazit'],'pozyvat'=>['pouzivatelia.pozyvat'],'spravca'=>['pouzivatelia.zobrazit','pouzivatelia.spravovat'],'texty'=>['texty.vidi','texty.upravit'],'silna'=>['pouzivatelia.zobrazit','pouzivatelia.pozyvat'],'vypnuta'=>['pouzivatelia.zobrazit']];
 $id=['role'=>[],'ucty'=>[]];
 $p->beginTransaction();
 foreach($role as $n=>$prava){$p->exec("INSERT INTO role (kod,nazov,aktivna,overenie) VALUES ('tkomb_$n','Skuska $n',".($n==='vypnuta'?0:1).",'".($n==='silna'?'aplikacia':'ziadne')."')");$id['role'][$n]=(int)$p->lastInsertId();
  foreach($prava as $k)$p->exec("INSERT INTO role_prava (id_role,id_prava) SELECT {$id['role'][$n]},id FROM prava WHERE kod='$k'");}
 $admin=(int)$p->query("SELECT id FROM role WHERE kod='admin'")->fetchColumn();
 $ucty=['bez'=>[],'zobrazit'=>['zobrazit'],'pozyvat'=>['pozyvat'],'dve'=>['zobrazit','pozyvat'],'spravca'=>['spravca'],'texty'=>['texty'],'zakaz'=>['zobrazit','pozyvat'],'silna_bez2fa'=>['silna'],'silna_2fa'=>['silna'],'mix'=>['pozyvat','silna'],'vypnuta'=>['vypnuta'],'expir'=>['zobrazit'],'admin_bez2fa'=>['admin'],'neaktivny'=>['zobrazit']];
 foreach($ucty as $n=>$rr){$p->exec("INSERT INTO pouzivatelia (prihlasovacie_meno,email,email_overeny_o,heslo_hash,aktivny) VALUES ('tkomb_$n','tkomb_$n@test.invalid',NOW(),".$p->quote($hash).",".($n==='neaktivny'?0:1).")");$u=(int)$p->lastInsertId();$id['ucty'][$n]=$u;
  foreach($rr as $r){$p->exec("INSERT INTO pouzivatelia_role (id_pouzivatelia,id_role,platne_do) VALUES ($u,".($r==='admin'?$admin:$id['role'][$r]).",".($n==='expir'?'NOW() - INTERVAL 1 DAY':'NULL').")");}
  if($n==='zakaz')$p->exec("INSERT INTO pouzivatelia_prava (id_pouzivatelia,id_prava,povolene) SELECT $u,id,0 FROM prava WHERE kod='pouzivatelia.zobrazit'");}
 $p->commit(); file_put_contents($zoznam,json_encode($id)); echo 'vytvorene: ',count($id['ucty']),' uctov, ',count($id['role']),' roli',"\n";
}else{
 $id=json_decode(file_get_contents($zoznam),true); $u=implode(',',array_map('intval',$id['ucty'])); $r=implode(',',array_map('intval',$id['role']));
 $p->beginTransaction();
 $p->exec("DELETE h FROM pozvanky_historia h JOIN pozvanky z ON z.id=h.id_pozvanky WHERE z.id_pouzivatelia_pozval IN ($u)");
 $p->exec("DELETE FROM pozvanky WHERE id_pouzivatelia_pozval IN ($u)");
 echo 'zmazane ucty ',$p->exec("DELETE FROM pouzivatelia WHERE id IN ($u) AND prihlasovacie_meno LIKE 'tkomb\\_%'"),', role ',$p->exec("DELETE FROM role WHERE (id IN ($r) AND kod LIKE 'tkomb\\_%') OR kod='tkomb_nova'"),"\n";
 $p->commit(); unlink($zoznam); echo 'PO   ',stav(),"\n";
}
