. "$PSScriptRoot\web_spolocne.ps1"
$pub="$b\PHP\public_html\HRAME_STOLOVE_HRY"; $von="$s\s124"; New-Item -ItemType Directory -Force $von | Out-Null
function Sql($code){ [IO.File]::WriteAllText("$s\sqlp.php","<?php require '$($b.Replace('\','/'))/SQL/testy/spolocne.php'; $code",$u8); (& $php "$s\sqlp.php") -join "`n" }
$a=0
try { Start-Str | Out-Null; & $php "$s\uklid018.php" spravca | Out-Null; Enter-Spravca
  $r="$base/moduly/rozlozenie.php"; $z="$base/moduly/zobrazenie.php"
  $stav={ Sql "foreach(`$p->query('SELECT kod,zobrazenie,id_komponenty_hostitel h,nazov_zalozky n,poradie o FROM komponenty WHERE systemovy=0 ORDER BY kod') as `$x){echo `$x['kod'],'|',`$x['zobrazenie'],'|',`$x['h'],'|',`$x['n'],'|',`$x['o'],';';}" }
  $pred=& $stav; $pred
  $pg=Get-Str $jA $r
  Test-Str 'stranka bez sipok a s Pridat modul' (($pg -match 'rm-pridat') -and ($pg -notmatch '&#8593;'))
  $null=Send-Str $jA $z @{csrf=(Get-Csrf $pg);modul='t_skusobny_1';zobrazenie='zalozka';nazov='Test zalozka'}
  Test-Str 'premenovanie zalozky' ((& $stav) -match 't_skusobny_1\|zalozka\|\|Test zalozka')
  $pg=Get-Str $jA $r
  $null=Send-Str $jA $z @{csrf=(Get-Csrf $pg);modul='t_skusobny_1';zobrazenie='zalozka';nazov=''}
  $po=& $stav; $po
  Test-Str 'povodny stav po teste' ($po -eq $pred)
  $hlavne={ Sql "foreach(`$p->query('SELECT kod FROM komponenty WHERE systemovy=0 AND zobrazenie=\'zalozka\' ORDER BY poradie,nazov') as `$x){echo `$x['kod'],';';}" }
  $h0=& $hlavne
  $pg=Get-Str $jA $r
  $null=Send-Str $jA $z @{csrf=(Get-Csrf $pg);modul='stolove_hry';zobrazenie='zalozka';nazov='';pred='t_skusobny_1'}
  Test-Str 'presun zalozky dolava' ((& $hlavne) -eq 'stolove_hry;t_skusobny_1;')
  $pg=Get-Str $jA $r
  $null=Send-Str $jA $z @{csrf=(Get-Csrf $pg);modul='stolove_hry';zobrazenie='zalozka';nazov='';pred='*'}
  Test-Str 'presun zalozky doprava spat' ((& $hlavne) -eq $h0)
} finally { Stop-Str }