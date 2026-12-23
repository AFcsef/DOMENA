. "$PSScriptRoot\web_spolocne.ps1"
$script:pouzite=@{}
$b='D:\CLAUDE\DOMENA\HRAME_STOLOVE_HRY'
function Get-Kod($t){ while($true){ $k=[int][Math]::Floor(([DateTimeOffset]::UtcNow.ToUnixTimeSeconds())/30); foreach($o in 0,1){ if(($k+$o) -gt [int]$script:pouzite[$t]){ $script:pouzite[$t]=$k+$o; return (& $php "$s\totp_kod.php" $t $o).Trim() } }; Start-Sleep 2 } }
function Get-Sprava($pg){ [regex]::Match($pg,'(?s)class="(?:hlaska|chyba)"[^>]*>(.*?)</p>').Groups[1].Value }
try { Start-Str; & $php "$s\uklid018.php" spravca
$h=(Get-Content "$s\test_heslo.txt" -Raw).Trim(); $taj=(Get-Content "$s\test_2fa_tajomstvo.txt" -Raw).Trim()
$null=Enter-Str $jA 't_test_2fa' $h; $df=Get-Str $jA "$base/dvojfaktor.php"; $null=Send-Str $jA "$base/dvojfaktor.php" @{csrf=(Get-Csrf $df);kod=(Get-Kod $taj)}
$h1=New-Heslo; New-Ucet $h1; $null=Confirm-Ucet
$n="$base/nastavenie_2fa.php"; $pz="$base/pouzivatelia"
$zo=Get-Str $jA "$pz/zoznam.php"; $idU=[regex]::Match($zo,'(?s)detail\.php\?id=(\d+)"[^>]*>t_test_reg<').Groups[1].Value; $du="$pz/detail.php?id=$idU"
$g=Get-Str $jA $du; $idP=[regex]::Match($g,'<option value="(\d+)">Používateľ</option>').Groups[1].Value; $idAd=[regex]::Match($g,'<option value="(\d+)">Správca</option>').Groups[1].Value
$k=Get-Kod $taj; $null=Send-Str $jA $du @{csrf=(Get-Csrf $g);akcia='vyber';stara=$idP;nova=$idAd;kod2fa=$k}; $null=Send-Str $jA $du @{csrf=(Get-Csrf $g);akcia='vymen';stara=$idP;nova=$idAd;kod2fa=$k;oznamit='nie'}
$null=Enter-Str $jB 't_test_reg' $h1; $g=Get-Str $jB "${n}?krok=2"; $t2=([regex]::Match($g,'(?s)class="kluc"><code>(.*?)</code>').Groups[1].Value -replace '\s',''); $null=Send-Str $jB $n @{csrf=(Get-Csrf $g);kod=(Get-Kod $t2)}
function Show-Str($u){ $g=Get-Str $jB $u; "=== $($u.Replace($base,'')) $([regex]::Match($g,'HTTP/1.1 (\d+)').Groups[1].Value)"; $m=[regex]::Match($g,'(?s)<main.*?</main>').Value; [IO.File]::WriteAllText("$s\str_$($script:i++).html",$m); "nadpis: $([regex]::Match($m,'<h1>(.*?)</h1>').Groups[1].Value)"; "polia: " + (([regex]::Matches($m,'<(input|select|button)\b[^>]*>') | ? { $_.Value -notmatch 'type="hidden"' } | % { $a=[regex]::Match($_.Value,'name="([^"]*)"').Groups[1].Value; if($a -eq ''){$a=[regex]::Match($_.Value,'type="([^"]*)"').Groups[1].Value}; if($_.Value -match '\sdisabled'){"$a(sede)"}else{$a} } | Group-Object | % { "$($_.Name) x$($_.Count)" }) -join ', '); "odkazy: " + (([regex]::Matches($m,'href="/HRAME_STOLOVE_HRY/([^"]*)"') | % { $_.Groups[1].Value }) -join ' ') }
Show-Str "$pz/role.php"; foreach($r in $idAd,$idP){ Show-Str "$pz/rola.php?id=$r"; Show-Str "$pz/rola_prava.php?id=$r" }
$g=Get-Str $jB "$pz/role.php"; Test-Str 'stlpec Aktivna v zozname roli' ($g -match 'class="stitok zeleny">Aktívna' -and $g -notmatch '>Aktívny<')
[IO.File]::WriteAllText("$s\str_role.html",[regex]::Match($g,'(?s)<!DOCTYPE.*</html>').Value)
Test-Str 'dve samostatne tlacidla pri roli' ([regex]::Matches($g,'class="ikonka stit"').Count -ge 2 -and [regex]::Matches($g,'class="ceruzka"').Count -ge 2)
foreach($pg in @(@('str_zoznam',"$pz/zoznam.php"),@('str_pozvanky',"$pz/pozvanky.php"),@('str_matica',"$pz/rola_prava.php?id=$idP"))){ [IO.File]::WriteAllText("$s\$($pg[0]).html",[regex]::Match((Get-Str $jB $pg[1]),'(?s)<!DOCTYPE.*</html>').Value) }
# uprava skusobnej roly
$ru="$pz/rola.php"; $g=Get-Str $jB $ru; $r=Send-Str $jB $ru @{csrf=(Get-Csrf $g);akcia='uloz';kod='t_test_rola3';nazov='Skusobna rola';popis=''}; $idR=[regex]::Match($r,'rola\.php\?id=(\d+)').Groups[1].Value
$g=Get-Str $jB "${ru}?id=$idR"; $v=[regex]::Match($g,'name="verzia" value="(\d+)"').Groups[1].Value
$null=Send-Str $jB "${ru}?id=$idR" @{csrf=(Get-Csrf $g);akcia='uloz';nazov='Skusobna rola 2';popis='p';verzia=$v}; $g=Get-Str $jB "${ru}?id=$idR"; Test-Str 'uprava nazvu a popisu' ($g -match 'Skusobna rola 2' -and $g -match 'Zmeny boli uložené')
$pu="$pz/rola_prava.php?id=$idR"; $g=Get-Str $jB $pu; $v=[regex]::Match($g,'name="verzia(?:_role)?" value="(\d+)"').Groups[1].Value; $p=[regex]::Match($g,'name="prava\[\]" value="(\d+)"').Groups[1].Value
$r=Send-Str $jB $pu @{csrf=(Get-Csrf $g);'prava[]'=$p;verzia=$v;kod2fa=(Get-Kod $t2)}; $g=Get-Str $jB $pu; Test-Str 'ulozenie prava skusobnej roly' ($g -match 'Zmeny boli uložené' -and $g -match "value=`"$p`"[^>]*checked")
} catch { "VYNIMKA: $_ $($_.InvocationInfo.ScriptLineNumber)" } finally { Stop-Str }