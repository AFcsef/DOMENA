. "$PSScriptRoot\web_spolocne.ps1"
function Get-Kodstav($r){ [regex]::Match($r,'HTTP/1\.1 (\d{3})').Groups[1].Value }
try { Start-Str
$h=(Get-Content "$s\test_heslo.txt" -Raw).Trim(); Enter-Spravca; $h1=New-Heslo; New-Ucet $h1; $null=Confirm-Ucet
$pz="$base/pouzivatelia"
# vstupy na prihlaseni
$r=Enter-Str $jC "' OR 1=1 -- " "' OR '1'='1"; Test-Str 'SQL vstup v prihlaseni nepusti' ($r -notmatch 'Location:' -and $r -match 'Prihlásenie sa nepodarilo' -and $r -notmatch 'SQLSTATE|Warning|Fatal')
Remove-Item $jC -ErrorAction SilentlyContinue; $l=Get-Str $jC "$base/prihlasenie.php"
Test-Str 'bezpecnostne hlavicky' ($l -match '(?im)^Content-Security-Policy:' -and $l -match '(?im)^X-Content-Type-Options:\s*nosniff' -and ($l -match '(?im)^X-Frame-Options:' -or $l -match 'frame-ancestors'))
Test-Str 'cookie HttpOnly a SameSite=Strict' ($l -match '(?im)^Set-Cookie: hsh=[^\r\n]*HttpOnly' -and $l -match '(?im)^Set-Cookie: hsh=[^\r\n]*SameSite=Strict')
# ucet bez prav
$null=Enter-Str $jB 't_test_reg' $h1
foreach($u in "$pz/zoznam.php","$pz/detail.php?id=190","$pz/pozvanky.php","$pz/role.php","$pz/rola.php","$pz/rola.php?id=5","$pz/rola_prava.php?id=6"){ $r=Get-Str $jB $u; Test-Str "bez prav odmietnute: $($u.Replace($pz,''))" ((Get-Kodstav $r) -eq '403' -and $r -notmatch 't_test_2fa@') }
$c=Get-Csrf (Get-Str $jB "$base/profil.php")
$r=Send-Str $jB "$pz/rola.php" @{csrf=$c;akcia='uloz';kod='t_test_utok';nazov='Utok';popis=''}; Test-Str 'bez prav: vytvorenie roly odmietnute' ((Get-Kodstav $r) -eq '403')
$r=Send-Str $jB "$pz/rola_prava.php?id=6" @{csrf=$c;'prava[]'='1';verzia='1';kod2fa='000000'}; Test-Str 'bez prav: zmena prav roly odmietnuta' ((Get-Kodstav $r) -ne '303')
$r=Send-Str $jB "$pz/pozvanky.php" @{csrf=$c;akcia='vytvor';email='t_test_reg2@test.invalid';meno=''}; Test-Str 'bez prav: pozvanka odmietnuta' ((Get-Kodstav $r) -ne '303')
# cudzi formular (bez alebo so zlym CSRF)
foreach($u in "$base/profil.php","$base/zmena_hesla.php","$base/nastavenie_2fa.php","$base/zabudnute_heslo.php"){ $r=Send-Str $jB $u @{csrf='zle';akcia='meno';zobrazene_meno='cudzi';email='x@test.invalid'}; Test-Str "cudzi formular odmietnuty: $($u.Replace($base,''))" ((Get-Kodstav $r) -in '400','403') }
foreach($u in "$pz/pozvanky.php","$pz/rola.php","$pz/rola_prava.php?id=6","$pz/detail.php?id=190"){ $r=Send-Str $jA $u @{csrf='zle';akcia='uloz';kod='t_test_utok';nazov='x'}; Test-Str "cudzi formular (spravca) odmietnuty: $($u.Replace($pz,''))" ((Get-Kodstav $r) -in '400','403') }
Test-Str 'po cudzich formularoch je ucet stale prihlaseny' ((Get-Kodstav (Get-Str $jB "$base/profil.php")) -eq '200')
$null=Send-Str $jB "$base/odhlasenie.php" @{csrf='zle'}; Test-Str 'cudzi formular neodhlasi' ((Get-Kodstav (Get-Str $jB "$base/profil.php")) -eq '200')
# parametre v adrese
$ok=$true; foreach($x in 'abc','-1','99999999999999','1%20OR%201=1','1%27'){ foreach($u in "$pz/detail.php?id=$x","$pz/rola.php?id=$x","$pz/rola_prava.php?id=$x"){ $r=Get-Str $jA $u; if((Get-Kodstav $r) -notmatch '^(200|303|302|400|403|404)$' -or $r -match 'SQLSTATE|Warning:|Fatal error'){ $ok=$false; "zly: $u $(Get-Kodstav $r)" } } }; Test-Str 'pokazene id v adrese: ziadna chyba servera' $ok
$r=Get-Str $jA "$pz/zoznam.php?hladat=%3Cscript%3Ealert(1)%3C%2Fscript%3E&q=%3Cscript%3E"; Test-Str 'skript v hladani sa nevykona' ($r -notmatch '<script>alert' -and (Get-Kodstav $r) -eq '200')
$r=Get-Str $jA "$pz/zoznam.php?hladat=%27%20OR%201%3D1%20--%20&q=%27%20OR%201%3D1%20--%20&strana=-5"; Test-Str 'SQL vstup v hladani: bez chyby' ((Get-Kodstav $r) -eq '200' -and $r -notmatch 'SQLSTATE|Fatal')
$z=Get-Str $jA "$pz/pozvanky.php"; $null=Send-Str $jA "$pz/pozvanky.php" @{csrf=(Get-Csrf $z);akcia='vytvor';email='t_test_reg2@test.invalid';meno='<img src=x onerror=alert(1)>'}; $z=Get-Str $jA "$pz/pozvanky.php"; Test-Str 'skript v mene pozvaneho je neskodny' ($z -notmatch '<img src=x')
$g=Get-Str $jA "$pz/rola.php"; $r=Send-Str $jA "$pz/rola.php" @{csrf=(Get-Csrf $g);akcia='uloz';kod='t_test_utok';nazov='<b>x</b>';popis=''}; Test-Str 'znacky v nazve roly odmietnute' ((Get-Kodstav $r) -ne '303')
# dvojite odoslanie
$a=@{csrf=(Get-Csrf $g);akcia='uloz';kod='t_test_rola3';nazov='Skusobna rola';popis=''}; $r1=Send-Str $jA "$pz/rola.php" $a; $r2=Send-Str $jA "$pz/rola.php" $a
Test-Str 'dvakrat ta ista rola: druha odmietnuta' ((Get-Kodstav $r1) -eq '303' -and (Get-Kodstav $r2) -ne '303' -and $r2 -match 'už existuje')
$t=Get-Tok 'registracia.php'; $x=Get-Str $jC "$base/registracia.php?t=$t"; $f=@{csrf=(Get-Csrf $x);t=$t;meno='t_test_reg';heslo=(New-Heslo);heslo2=''}; $f.heslo2=$f.heslo
$r=Send-Str $jC "$base/registracia.php" $f; Test-Str 'registracia: obsadene meno odmietnute' ($r -notmatch 'Location: .*overenie.php' -and (Get-Kodstav $r) -ne '500')
$o=[regex]::Matches((Read-Log),'overenie\.php\?t=([0-9a-f]{64})'); $v=$o[$o.Count-1].Groups[1].Value; $r=Send-Str $jB "$base/overenie.php" @{csrf=(Get-Csrf (Get-Str $jB "$base/profil.php"));akcia='potvrd';t=$v}; Test-Str 'pouzity overovaci odkaz druhy raz nic nezmeni' ((Get-Kodstav $r) -ne '500' -and $r -notmatch 'SQLSTATE|Fatal')
# vyprsanie relacie
function Set-Cas($j,$pole,$sek){ $sid=(Select-String -Path $j -Pattern "`thsh`t(.+)$").Matches[0].Groups[1].Value.Trim(); $f="$d\relacie\sess_$sid"; $t=[IO.File]::ReadAllText($f); $n=[DateTimeOffset]::UtcNow.ToUnixTimeSeconds()-$sek; [IO.File]::WriteAllText($f,($t -replace "$pole\|i:\d+;","$pole|i:$n;"),$u8) }
Set-Cas $jB 'posledna' 1100; Test-Str 'necinnost 18 minut: stale prihlaseny' ((Get-Kodstav (Get-Str $jB "$base/profil.php")) -eq '200')
Set-Cas $jB 'posledna' 1300; Test-Str 'necinnost nad 20 minut: odhlaseny' ((Get-Str $jB "$base/profil.php") -match 'Location: .*prihlasenie.php')
$null=Enter-Str $jB 't_test_reg' $h1; Set-Cas $jB 'zaciatok' 28900; Test-Str 'po 8 hodinach odhlaseny' ((Get-Str $jB "$base/profil.php") -match 'Location: .*prihlasenie.php')
# odhlasenie
$null=Enter-Str $jB 't_test_reg' $h1; Copy-Item $jB "$s\jar_stara.txt" -Force; $i=Get-Str $jB "$base/profil.php"; $null=Send-Str $jB "$base/odhlasenie.php" @{csrf=(Get-Csrf $i)}; Test-Str 'stara cookie po odhlaseni neplati' ((Get-Str "$s\jar_stara.txt" "$base/profil.php") -match 'Location: .*prihlasenie.php'); Remove-Item "$s\jar_stara.txt"
} catch { "VYNIMKA: $_ $($_.InvocationInfo.ScriptLineNumber)" } finally { Stop-Str }