$u8=New-Object Text.UTF8Encoding $false; $s='C:\Users\AFcse\AppData\Local\Temp\claude\s\444798418061\scratchpad'; $php='D:\CLAUDE\NASTROJE\php\php.exe'; $b='D:\CLAUDE\DOMENA\HRAME_STOLOVE_HRY'; $base='http://127.0.0.1:8081/HRAME_STOLOVE_HRY'; $d="$b\PHP\data\HRAME_STOLOVE_HRY"
$env:HRAME_KONFIGURACIA="$b\PHP\conf\HRAME_STOLOVE_HRY\konfiguracia.lokalna_db.php"; [Console]::OutputEncoding=[Text.Encoding]::UTF8
$jA="$s\jar_a.txt"; $jB="$s\jar_b.txt"; $jC="$s\jar_c.txt"; $vys=@(); $log="$d\logy\posta_lokalna.log"
function Get-Csrf($pg){ [regex]::Match($pg,'name="csrf"[^>]*value="([^"]+)"').Groups[1].Value }
function Get-Str($j,$u){ curl.exe -s -i -c $j -b $j $u | Out-String }
function Send-Str($j,$u,$h){ $n=0; $a=@('-s','-i','-c',$j,'-b',$j); foreach($k in $h.Keys){ $n++; [IO.File]::WriteAllText("$s\pole$n.txt",[string]$h[$k],$u8); $a+=@('--data-urlencode',"$k@$s\pole$n.txt") }; & curl.exe @a $u | Out-String }
function Test-Str($n,$v){ $script:vys += [pscustomobject]@{ok=[bool]$v;test=$n} }
function Read-Log(){ [IO.File]::ReadAllText($log,$u8) }
function Get-Tok($str){ $m=[regex]::Matches((Read-Log),"$str\?t=([0-9a-f]{64})"); if($m.Count -eq 0){ throw "token $str nie je v logu" }; $m[$m.Count-1].Groups[1].Value }
function Enter-Str($j,$m,$h){ $l=Get-Str $j "$base/prihlasenie.php"; Send-Str $j "$base/prihlasenie.php" @{csrf=(Get-Csrf $l);meno=$m;heslo=$h} }
function New-Heslo(){ [Guid]::NewGuid().ToString('N') }
function Start-Str(){ Remove-Item $jA,$jB,$jC -ErrorAction SilentlyContinue; $script:srv=Start-Process -FilePath $php -ArgumentList '-S','127.0.0.1:8081','-t',"$b\PHP\public_html" -PassThru -WindowStyle Hidden; Start-Sleep 2; & $php "$s\uklid018.php" prava }
function Enter-Spravca(){ $h=(Get-Content "$s\test_heslo.txt" -Raw).Trim(); $taj=(Get-Content "$s\test_2fa_tajomstvo.txt" -Raw).Trim(); $null=Enter-Str $jA 't_test_2fa' $h; $df=Get-Str $jA "$base/dvojfaktor.php"; $null=Send-Str $jA "$base/dvojfaktor.php" @{csrf=(Get-Csrf $df);kod=(& $php "$s\totp_kod.php" $taj 0).Trim()} }
function New-Ucet($h){ $z=Get-Str $jA "$base/pouzivatelia/pozvanky.php"; $null=Send-Str $jA "$base/pouzivatelia/pozvanky.php" @{csrf=(Get-Csrf $z);akcia='vytvor';email='t_test_reg@test.invalid';meno=''}; $t=Get-Tok 'registracia.php'; $g=Get-Str $jB "$base/registracia.php?t=$t"; $r=Send-Str $jB "$base/registracia.php" @{csrf=(Get-Csrf $g);t=$t;meno='t_test_reg';heslo=$h;heslo2=$h}; if($r -notmatch 'Location: .*overenie.php'){ throw 'registracia zlyhala' } }
function Confirm-Ucet(){ $v=Get-Tok 'overenie.php'; $o=Get-Str $jB "$base/overenie.php?t=$v"; Send-Str $jB "$base/overenie.php" @{csrf=(Get-Csrf $o);akcia='potvrd';t=$v} }
function Stop-Str(){ $vys | % { "{0} {1}" -f $(if($_.ok){'OK   '}else{'CHYBA'}),$_.test }; "OK: $(@($vys | ? ok).Count) / $($vys.Count)"; if(-not $srv.HasExited){ Stop-Process -Id $srv.Id -Force }; & $php "$s\uklid018.php" uklid; Remove-Item $jA,$jB,$jC,"$s\pole*.txt" -ErrorAction SilentlyContinue }