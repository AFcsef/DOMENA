. "$PSScriptRoot\web_spolocne.ps1"
$pub="$b\PHP\public_html\HRAME_STOLOVE_HRY"
function Save-Str($n,$pg,[switch]$otvorene){ $css=[IO.File]::ReadAllText("$pub\assets\css\styl.css",$u8); $h=$pg.Substring($pg.IndexOf('<!DOCTYPE')) -replace '<link rel="stylesheet"[^>]*>',"<style>$($css.Replace('$','$$'))</style>" -replace '<script[^>]*></script>',''; if($otvorene){ $h=$h.Replace('<details class="ponuka">','<details class="ponuka" open>') }; [IO.File]::WriteAllText("$s\d_$n.html",$h,$u8) }
function Page-Str($j,$n,$u){ $g=Get-Str $j "$base/$u"; $kod=[regex]::Match($g,'HTTP/1.1 (\d+)').Groups[1].Value; if($g.Contains('<!DOCTYPE')){ Save-Str $n $g }; Test-Str "$n ($u): stav $kod, bloky $(([regex]::Matches($g,'class="(?:[a-z ]* )?blok"|class="tabulka')).Count)" ($g -match 'class="(?:[a-z ]* )?blok(?: [a-z]+)?"|class="tabulka'); $script:mena+=$n }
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
foreach($x in @(@('uvod','index.php'),@('profil','profil.php'),@('profil_zab','profil.php?cast=zabezpecenie'),@('profil_prava','profil.php?cast=opravnenia'),@('zmena_hesla','zmena_hesla.php'),@('nastavenie_2fa','nastavenie_2fa.php'),@('zoznam','pouzivatelia/zoznam.php'),@('detail','pouzivatelia/detail.php?id=190'),@('detail_iny','pouzivatelia/detail.php?id=14'),@('pozvanky','pouzivatelia/pozvanky.php'),@('role','pouzivatelia/role.php'),@('rola_nova','pouzivatelia/rola.php'),@('moduly','moduly/index.php'),@('nastavenie','moduly/nastavenie.php?id=14'),@('vzhlad','vzhlad/index.php'),@('vzhlad_upravit','vzhlad/index.php?upravit=1'),@('vzhlad_moj','vzhlad/moj.php'),@('vzhlad_moj_upravit','vzhlad/moj.php?upravit=1'))){ Page-Str $jA $x[0] $x[1] }
$ro=Get-Str $jA "$base/pouzivatelia/role.php"; foreach($id in ([regex]::Matches($ro,'rola_prava\.php\?id=(\d+)') | % { $_.Groups[1].Value } | Select-Object -Unique)){ Page-Str $jA "prava_$id" "pouzivatelia/rola_prava.php?id=$id"; Page-Str $jA "rola_$id" "pouzivatelia/rola.php?id=$id" }
# vzhľad webu a osobný vzhľad
$web=@{nazov='Hráme stolové hry';farba='#4f46e5';pozadie='#f6f7f9';rezim='svetly';pismo='system';velkost='bezna';zaoblenie='stredne';hustota='bezna';'povolene[]'='indigova'}
function Send-Vzhlad($zmeny){ $v=Get-Str $jA "$base/vzhlad/index.php?upravit=1"; $h=$web.Clone(); $h.csrf=Get-Csrf $v; $h.verzia=[regex]::Match($v,'name="verzia" value="(\d+)"').Groups[1].Value; foreach($k in $zmeny.Keys){$h[$k]=$zmeny[$k]}; Send-Str $jA "$base/vzhlad/index.php" $h }
function Send-Subor($cesta){ $v=Get-Str $jA "$base/vzhlad/index.php?upravit=1"; $a=@('-s','-i','-c',$jA,'-b',$jA); $h=$web.Clone(); $h.rezim='tmavy'; $h.velkost='velka'; $h['povolene[]']='zelena'; $h.csrf=Get-Csrf $v; $h.verzia=[regex]::Match($v,'name="verzia" value="(\d+)"').Groups[1].Value; foreach($k in $h.Keys){ if($k -eq 'nazov'){continue}; $a+=@('-F',"$k=$($h[$k])") }; [IO.File]::WriteAllText("$s\pole_nazov.txt",$web.nazov,$u8); $a+=@('-F',"nazov=<$s\pole_nazov.txt",'-F',"logo=@$cesta;type=image/png"); & curl.exe @a "$base/vzhlad/index.php" | Out-String }
function Get-Css(){ Get-Str $jC "$base/farby.php" }
function Get-Html($j,$u){ [regex]::Match((Get-Str $j "$base/$u"),'<html[^>]*>').Value }
$r=Get-Str $jC "$base/vzhlad/index.php"; Test-Str 'vzhlad: neprihlaseny presmerovany' ($r -match 'Location: .*prihlasenie.php')
$r=Get-Str $jC "$base/vzhlad/moj.php"; Test-Str 'osobny vzhlad: neprihlaseny presmerovany' ($r -match 'Location: .*prihlasenie.php')
$r=Get-Css; Test-Str 'farby.php: povodne farby, bez cookie' ($r -match 'Content-Type: text/css' -and $r.Contains('--akcent: #4f46e5') -and $r.Contains('--pozadie-stranky: #f6f7f9') -and $r -notmatch 'Set-Cookie')
$r=Get-Str $jA "$base/vzhlad/index.php"; Test-Str 'zobrazenie s ceruzkami, ziadny riadok nie je otvoreny' ($r -match 'class="ceruzka"' -and $r -notmatch '<details class="uprava" open')
$r=Send-Vzhlad @{farba='#ffff00'}; Test-Str 'svetla farba odmietnuta' ($r -match 'class="chyba"' -and (Get-Css).Contains('#4f46e5'))
$r=Send-Vzhlad @{pozadie='#333333'}; Test-Str 'tmave pozadie odmietnute' ($r -match 'class="chyba"' -and (Get-Css).Contains('#f6f7f9'))
$r=Send-Vzhlad @{rezim='x'}; Test-Str 'neplatna volba odmietnuta' ($r -match 'class="chyba"')
$r=Send-Vzhlad @{nazov='<b>x</b>'}; Test-Str 'nazov so znackami odmietnuty' ($r -match 'class="chyba"' -and (Get-Str $jC "$base/index.php").Contains('Hráme stolové hry'))
$r=Send-Str $jA "$base/vzhlad/index.php" @{csrf='zle';verzia='1';farba='#0f766e'}; Test-Str 'zly csrf odmietnuty' ($r -match '400 ' -and (Get-Css).Contains('#4f46e5'))
$r=Send-Vzhlad @{farba='#0f766e';pozadie='#eef2ff';rezim='tmavy';pismo='patkove';velkost='velka';zaoblenie='ziadne';hustota='vzdusna';nazov='Skusobny nazov';'povolene[]'='zelena'}
$h=Get-Html $jC 'index.php'; $c=Get-Css
Test-Str 'ulozene volby plati na celom webe' ($r -match '303 ' -and $c.Contains('#0f766e') -and $c.Contains('#eef2ff') -and $h -match 'data-rezim="tmavy" data-pismo="patkove" data-velkost="velka" data-zaoblenie="ziadne" data-hustota="vzdusna"' -and (Get-Str $jC "$base/index.php").Contains('Skusobny nazov'))
$v=Get-Str $jA "$base/vzhlad/index.php?upravit=1"; $x=$web.Clone(); $x.csrf=Get-Csrf $v; $x.verzia='1'; $x.farba='#123456'; $r=Send-Str $jA "$base/vzhlad/index.php" $x; Test-Str 'stara verzia = konflikt' ($r -match 'class="chyba"' -and (Get-Css).Contains('#0f766e'))
# logo: platny PNG (1x1) s prilepenym textom a neplatne subory
& $php "$s\png_gen.php" | Out-Null; $dl=[IO.File]::ReadAllText("$s\dlzka.txt")
[IO.File]::WriteAllText("$s\pole_zle.png",'<svg onload=alert(1)>')
$r=Send-Subor "$s\pole_zle.png"; Test-Str 'falosny obrazok odmietnuty' ($r -match 'class="chyba"' -and (Get-Str $jC "$base/logo.php") -match '404 ')
$r=Send-Subor "$s\pole_logo_ok.png"; $l=Get-Str $jC "$base/logo.php"
Test-Str 'logo ulozene, prilepeny text odstraneny' ($r -match '303 ' -and $l -match 'Content-Type: image/png' -and $l -match "Content-Length: $dl\b" -and -not $l.Contains('php echo'))
$i=Get-Str $jC "$base/index.php"; Test-Str 'logo v liste a ako ikona karty' ($i -match 'class="logo" src="/HRAME_STOLOVE_HRY/logo.php' -and $i -match 'rel="icon"')
# osobny vzhlad
$m=Get-Str $jA "$base/vzhlad/moj.php?upravit=1"; $r=Send-Str $jA "$base/vzhlad/moj.php" @{csrf=(Get-Csrf $m);rezim='svetly';velkost='';hustota='kompaktna';farba='zelena';animacie='0'}
$h=Get-Html $jA 'index.php'; $hc=Get-Html $jC 'index.php'
Test-Str 'osobne nastavenie plati len pre mna' ($r -match '303 ' -and $h -match 'data-rezim="svetly".*data-velkost="velka".*data-hustota="kompaktna" data-farba="zelena" data-animacie="nie"' -and $hc -match 'data-rezim="tmavy"' -and $hc -notmatch 'data-farba')
$m=Get-Str $jA "$base/vzhlad/moj.php?upravit=1"; $r=Send-Str $jA "$base/vzhlad/moj.php" @{csrf=(Get-Csrf $m);farba='modra';animacie='1'}; Test-Str 'nepovolena farba odmietnuta' ($r -match 'class="chyba"')
$r=Send-Str $jA "$base/vzhlad/moj.php" @{csrf='zle';farba='zelena'}; Test-Str 'osobny: zly csrf' ($r -match '400 ')
$m=Get-Str $jA "$base/vzhlad/moj.php?upravit=1"; $r=Send-Str $jA "$base/vzhlad/moj.php" @{csrf=(Get-Csrf $m);povodne='1'}; $h=Get-Html $jA 'index.php'; Test-Str 'osobny: obnovit predvolene = podla webu' ($r -match '303 ' -and $h -match 'data-rezim="tmavy"' -and $h -notmatch 'data-farba|data-animacie')
$r=Send-Vzhlad @{logo_odstranit='1'}; Test-Str 'logo odstranene' ($r -match '303 ' -and (Get-Str $jC "$base/logo.php") -match '404 ')
$r=Send-Vzhlad @{povodne='1'}; $c=Get-Css; $h=Get-Html $jC 'index.php'
Test-Str 'obnovit predvolene' ($r -match '303 ' -and $c.Contains('#4f46e5') -and $c.Contains('#f6f7f9') -and $h -match 'data-rezim="svetly" data-pismo="system" data-velkost="bezna" data-zaoblenie="stredne" data-hustota="bezna"')
# úprava po jednom riadku
function Send-Riadok($pole,$zmeny){ $v=Get-Str $jA "$base/vzhlad/index.php"; $h=@{csrf=(Get-Csrf $v);verzia=[regex]::Match($v,'name="verzia" value="(\d+)"').Groups[1].Value;pole=$pole}; foreach($k in $zmeny.Keys){$h[$k]=$zmeny[$k]}; Send-Str $jA "$base/vzhlad/index.php" $h }
$r=Send-Riadok 'farba' @{farba='#0f766e';pismo='patkove'}; $h=Get-Html $jC 'index.php'; Test-Str 'riadok: ulozi sa len farba' ($r -match '303 ' -and (Get-Css).Contains('#0f766e') -and $h -match 'data-pismo="system"' -and (Get-Str $jC "$base/index.php").Contains('Hráme stolové hry'))
$r=Send-Riadok 'rezim' @{rezim='x'}; Test-Str 'riadok: neplatna hodnota ostane otvorena s chybou' ($r -match 'class="chyba"' -and $r -match '<details class="uprava" open')
$r=Send-Riadok 'farba' @{farba='#4f46e5'}; Test-Str 'riadok: farba spat' ($r -match '303 ')
$m=Get-Str $jA "$base/vzhlad/moj.php"; $r=Send-Str $jA "$base/vzhlad/moj.php" @{csrf=(Get-Csrf $m);pole='hustota';hustota='vzdusna';rezim='tmavy'}; $h=Get-Html $jA 'index.php'; Test-Str 'osobny riadok: len hustota' ($r -match '303 ' -and $h -match 'data-rezim="svetly".*data-hustota="vzdusna"')
$m=Get-Str $jA "$base/vzhlad/moj.php"; $null=Send-Str $jA "$base/vzhlad/moj.php" @{csrf=(Get-Csrf $m);povodne='1'}
$mm=Get-Str $jA "$base/moduly/index.php"; $idN=[regex]::Match($mm,'nastavenie\.php\?id=(\d+)').Groups[1].Value
$r=Send-Str $jA "$base/moduly/nastavenie.php?id=$idN" @{csrf=(Get-Csrf $mm);vriadku='1';verzia='1';hodnota='999999'}; Test-Str 'moduly riadok: chyba na zozname' ($r -match 'class="chyba"' -and $r -match '<details class="modul blok" open' -and $r -match '<details class="uprava" open')
[IO.File]::WriteAllLines("$s\d_mena.txt",[string[]]$script:mena)
} catch { "VYNIMKA: $($_.Exception.Message)" } finally { Stop-Str }