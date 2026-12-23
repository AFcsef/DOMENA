. "$PSScriptRoot\web_spolocne.ps1"
$pub="$b\PHP\public_html\HRAME_STOLOVE_HRY"
function Save-Str($n,$pg,[switch]$otvorene){ $css=[IO.File]::ReadAllText("$pub\assets\css\styl.css",$u8); $h=$pg.Substring($pg.IndexOf('<!DOCTYPE')) -replace '<link rel="stylesheet"[^>]*>',"<style>$($css.Replace('$','$$'))</style>" -replace '<script[^>]*></script>',''; if($otvorene){ $h=$h.Replace('<details class="ponuka">','<details class="ponuka" open>') }; [IO.File]::WriteAllText("$s\d_$n.html",$h,$u8) }
function Page-Str($j,$n,$u){ $g=Get-Str $j "$base/$u"; $kod=[regex]::Match($g,'HTTP/1.1 (\d+)').Groups[1].Value; if($g.Contains('<!DOCTYPE')){ Save-Str $n $g }; Test-Str "$n ($u): stav $kod, bloky $(([regex]::Matches($g,'class="(?:[a-z ]* )?blok"|class="tabulka')).Count)" ($g -match 'class="(?:[a-z ]* )?blok"|class="tabulka'); $script:mena+=$n }
$script:mena=@()
try { Start-Str; & $php "$s\uklid018.php" spravca
Page-Str $jC 'uvod_verejny' 'index.php'
Page-Str $jC 'prihlasenie' 'prihlasenie.php'
Page-Str $jC 'zabudnute' 'zabudnute_heslo.php'
Page-Str $jC 'overenie' 'overenie.php'
Page-Str $jC 'registracia_bez_tokenu' 'registracia.php?t=x'
Page-Str $jC 'reset_bez_tokenu' 'reset_hesla.php?t=x'
Enter-Spravca
$p=Get-Str $jA "$base/pouzivatelia/pozvanky.php"; $null=Send-Str $jA "$base/pouzivatelia/pozvanky.php" @{csrf=(Get-Csrf $p);akcia='vytvor';email='t_test_reg@test.invalid';meno='Skusobny Pozvany'}
$tk=Get-Tok 'registracia.php'
Page-Str $jC 'registracia' "registracia.php?t=$tk"
foreach($x in @(@('uvod','index.php'),@('profil','profil.php'),@('zmena_hesla','zmena_hesla.php'),@('nastavenie_2fa','nastavenie_2fa.php'),@('zoznam','pouzivatelia/zoznam.php'),@('detail','pouzivatelia/detail.php?id=190'),@('detail_iny','pouzivatelia/detail.php?id=14'),@('pozvanky','pouzivatelia/pozvanky.php'),@('role','pouzivatelia/role.php'),@('rola_nova','pouzivatelia/rola.php'),@('moduly','moduly/index.php'),@('nastavenie','moduly/nastavenie.php?id=14'),@('vzhlad','vzhlad/index.php'))){ Page-Str $jA $x[0] $x[1] }
$ro=Get-Str $jA "$base/pouzivatelia/role.php"; foreach($id in ([regex]::Matches($ro,'rola_prava\.php\?id=(\d+)') | % { $_.Groups[1].Value } | Select-Object -Unique)){ Page-Str $jA "prava_$id" "pouzivatelia/rola_prava.php?id=$id"; Page-Str $jA "rola_$id" "pouzivatelia/rola.php?id=$id" }
# vzhľad: farba zvýraznenia (právo, čitateľnosť, uloženie, návrat na pôvodnú)
function Send-Vzhlad($pole){ $v=Get-Str $jA "$base/vzhlad/index.php"; $h=@{csrf=(Get-Csrf $v);verzia=[regex]::Match($v,'name="verzia" value="(\d+)"').Groups[1].Value}; foreach($k in $pole.Keys){$h[$k]=$pole[$k]}; Send-Str $jA "$base/vzhlad/index.php" $h }
$r=Get-Str $jC "$base/vzhlad/index.php"; Test-Str 'vzhlad: neprihlaseny presmerovany' ($r -match 'Location: .*prihlasenie.php')
$r=Get-Str $jC "$base/farby.php"; Test-Str 'farby.php: css s povodnou farbou, bez cookie' ($r -match 'Content-Type: text/css' -and $r.Contains('--akcent: #4f46e5') -and $r -notmatch 'Set-Cookie')
$r=Send-Vzhlad @{farba='#ffff00'}; Test-Str 'svetla farba odmietnuta' ($r -match 'class="chyba"' -and (Get-Str $jC "$base/farby.php").Contains('#4f46e5'))
$r=Send-Vzhlad @{farba='red;}body{x'}; Test-Str 'neplatny tvar odmietnuty' ($r -match 'class="chyba"' -and (Get-Str $jC "$base/farby.php").Contains('#4f46e5'))
$r=Send-Str $jA "$base/vzhlad/index.php" @{csrf='zle';verzia='1';farba='#0f766e'}; Test-Str 'zly csrf odmietnuty' ($r -match '400 ' -and (Get-Str $jC "$base/farby.php").Contains('#4f46e5'))
$r=Send-Vzhlad @{farba='#0f766e'}; Test-Str 'tmava farba ulozena' ($r -match '303 ' -and (Get-Str $jC "$base/farby.php").Contains('#0f766e'))
$v=Get-Str $jA "$base/vzhlad/index.php"; $r=Send-Str $jA "$base/vzhlad/index.php" @{csrf=(Get-Csrf $v);verzia='1';farba='#123456'}; Test-Str 'stara verzia = konflikt' ($r -match 'class="chyba"' -and (Get-Str $jC "$base/farby.php").Contains('#0f766e'))
$r=Send-Vzhlad @{farba='#000000';povodna='1'}; Test-Str 'vratit povodnu' ($r -match '303 ' -and (Get-Str $jC "$base/farby.php").Contains('#4f46e5'))
[IO.File]::WriteAllLines("$s\d_mena.txt",[string[]]$script:mena)
} catch { "VYNIMKA: $($_.Exception.Message)" } finally { Stop-Str }