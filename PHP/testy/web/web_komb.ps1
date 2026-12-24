. "$PSScriptRoot\web_spolocne.ps1"
$heslo=New-Heslo; $pz="$base/pouzivatelia"
$srv=Start-Process -FilePath $php -ArgumentList '-S','127.0.0.1:8082','-t',"$b\PHP\public_html" -PassThru -WindowStyle Hidden; Start-Sleep 2
function Get-Kodstav($r){ [regex]::Match($r,'HTTP/1\.1 (\d{3})').Groups[1].Value }
try {
& $php "$s\komb.php" vytvor $heslo
if($LASTEXITCODE -ne 0){ throw 'vytvorenie zlyhalo' }
# co ma kto smiet: z=zobrazit, p=pozyvat, s=spravovat
$ocak=[ordered]@{bez='';zobrazit='z';pozyvat='p';dve='zp';spravca='zs';texty='';zakaz='p';silna_bez2fa='';silna_2fa='zp';mix='p';vypnuta='';expir=''}
foreach($m in $ocak.Keys){
 $j="$s\jar_k.txt"; if(Test-Path $j){ Remove-Item -LiteralPath $j }
 $r=Enter-Str $j "tkomb_$m" $heslo
 $vyzva = $r -match 'Location: .*nastavenie_2fa.php'
 if($m -eq 'silna_2fa'){ $n="$base/nastavenie_2fa.php"; $g=Get-Str $j "${n}?krok=2"; $t=([regex]::Match($g,'(?s)class="kluc"><code>(.*?)</code>').Groups[1].Value -replace '\s',''); $null=Send-Str $j $n @{csrf=(Get-Csrf $g);kod=(& $php "$s\totp_kod.php" $t 0).Trim()} }
 $want=$ocak[$m]
 $z=$want.Contains('z'); $p=$want.Contains('p'); $sp=$want.Contains('s')
 foreach($x in @(@('zoznam',"$pz/zoznam.php",$z),@('detail',"$pz/detail.php?id=190",$z),@('role',"$pz/role.php",$z),@('prava',"$pz/rola_prava.php?id=6",$z),@('pozvanky',"$pz/pozvanky.php",($p -or $sp)))){ $k=Get-Kodstav (Get-Str $j $x[1]); Test-Str "$m $($x[0]): $(if($x[2]){'smie'}else{'nesmie'}) (dostal $k)" $(if($x[2]){$k -eq '200'}else{$k -eq '403'}) }
 $i=Get-Str $j "$base/index.php"; Test-Str "$m menu zodpoveda pravam" ((($i -match 'pouzivatelia/zoznam.php') -eq $z) -and (($i -match 'pouzivatelia/pozvanky.php') -eq ($p -or $sp)))
 $c=Get-Csrf (Get-Str $j "$base/profil.php")
 $r=Send-Str $j "$pz/rola.php" @{csrf=$c;akcia='uloz';kod='tkomb_nova';nazov="Skuska $m";popis=''}; Test-Str "$m vytvorit rolu: $(if($sp){'smie'}else{'nesmie'})" (((Get-Kodstav $r) -eq '303') -eq $sp)
 $r=Send-Str $j "$pz/pozvanky.php" @{csrf=$c;akcia='vytvor';email="tkomb_poz_$m@test.invalid";meno=''}; Test-Str "$m pozvat: $(if($p){'smie'}else{'nesmie'})" (((Get-Kodstav $r) -eq '303') -eq $p)
 if($m -in 'silna_bez2fa','mix'){ Test-Str "$m po prihlaseni vyzva na 2FA" $vyzva }
}
if(Test-Path $j){ Remove-Item -LiteralPath $j }
$r=Enter-Str $j 'tkomb_admin_bez2fa' $heslo; $x=Get-Str $j "$pz/zoznam.php"; Test-Str 'spravca bez 2FA: len nastavenie 2FA' ($r -match 'Location: .*nastavenie_2fa.php' -and $x -match 'Location: .*nastavenie_2fa.php')
Remove-Item -LiteralPath $j; $r=Enter-Str $j 'tkomb_neaktivny' $heslo; Test-Str 'neaktivny ucet sa neprihlasi' ($r -notmatch 'Location:')
} catch { "VYNIMKA: $_ $($_.InvocationInfo.ScriptLineNumber)" } finally {
 $vys | Where-Object { -not $_.ok } | ForEach-Object { "CHYBA $($_.test)" }; "OK: $(@($vys | Where-Object ok).Count) / $($vys.Count)"
 if(-not $srv.HasExited){ Stop-Process -Id $srv.Id -Force }
 if(Test-Path "$s\komb_id.json"){ & $php "$s\komb.php" zmaz }
}
