. "$PSScriptRoot\web_spolocne.ps1"
$script:pouzite=@{}
function Get-Kod($t){ while($true){ $k=[int][Math]::Floor(([DateTimeOffset]::UtcNow.ToUnixTimeSeconds())/30); foreach($o in 0,1){ if(($k+$o) -gt [int]$script:pouzite[$t]){ $script:pouzite[$t]=$k+$o; return (& $php "$s\totp_kod.php" $t $o).Trim() } }; Start-Sleep 2 } }
function Get-Stav($r){ [regex]::Match($r,'HTTP/1\.1 (\d{3})').Groups[1].Value }
try { Start-Str
$h=(Get-Content "$s\test_heslo.txt" -Raw).Trim(); $taj=(Get-Content "$s\test_2fa_tajomstvo.txt" -Raw).Trim()
$null=Enter-Str $jA 't_test_2fa' $h; $df=Get-Str $jA "$base/dvojfaktor.php"; $null=Send-Str $jA "$base/dvojfaktor.php" @{csrf=(Get-Csrf $df);kod=(Get-Kod $taj)}
$h1=New-Heslo; New-Ucet $h1; $null=Confirm-Ucet
$pz="$base/pouzivatelia"
$zo=Get-Str $jA "$pz/zoznam.php"; $idU=[regex]::Match($zo,'(?s)detail\.php\?id=(\d+)"[^>]*>t_test_reg<').Groups[1].Value; $du="$pz/detail.php?id=$idU"
$g=Get-Str $jA $du; $idP=[regex]::Match($g,'<option value="(\d+)">Používateľ</option>').Groups[1].Value; $idAd=[regex]::Match($g,'<option value="(\d+)">Administrátor</option>').Groups[1].Value
$k=Get-Kod $taj
$a=Send-Str $jA $du @{csrf=(Get-Csrf $g);akcia='vyber';stara=$idP;nova=$idAd;kod2fa=$k}
$b2=Send-Str $jA $du @{csrf=(Get-Csrf $g);akcia='vymen';stara=$idP;nova=$idAd;kod2fa=$k;oznamit='nie'}
$po=Get-Str $jA $du
Test-Str "ne-spravca neprideli Administratora (vyber $(Get-Stav $a), vymena $(Get-Stav $b2))" ((Get-Stav $b2) -notin '500','303' -and $po -notmatch 'Administrátor <code>')
Test-Str 'odmietnutie nie je chyba servera' ((Get-Stav $a) -ne '500' -and (Get-Stav $b2) -ne '500')
$ru="$pz/rola.php"; $g=Get-Str $jA $ru; $r=Send-Str $jA $ru @{csrf=(Get-Csrf $g);akcia='uloz';kod='t_test_rola3';nazov='Skusobna rola';popis=''}; $idR=[regex]::Match($r,'rola\.php\?id=(\d+)').Groups[1].Value
Test-Str 'ne-spravca vytvori prazdnu rolu' ($idR -ne '')
$pu="$pz/rola_prava.php?id=$idR"; $g=Get-Str $jA $pu; $v=[regex]::Match($g,'name="verzia(?:_role)?" value="(\d+)"').Groups[1].Value
$cudzie=[regex]::Matches($g,'name="prava\[\]" value="(\d+)"') | % { $_.Groups[1].Value } | Select-Object -Last 1
$r=Send-Str $jA $pu @{csrf=(Get-Csrf $g);'prava[]'=$cudzie;verzia=$v;kod2fa=(Get-Kod $taj)}; $po=Get-Str $jA $pu
Test-Str "ne-spravca nepridelí cudzie pravo (stav $(Get-Stav $r))" ((Get-Stav $r) -ne '500' -and $po -notmatch "value=`"$cudzie`"[^>]*checked")
"hlaska: " + [regex]::Match($r,'(?s)<h1>(.*?)</h1>').Groups[1].Value + ' | ' + [regex]::Match($r,'(?s)class="(?:hlaska|chyba)[^"]*"[^>]*>(.*?)<').Groups[1].Value.Trim()
} catch { "VYNIMKA: $_ $($_.InvocationInfo.ScriptLineNumber)" } finally { Stop-Str }