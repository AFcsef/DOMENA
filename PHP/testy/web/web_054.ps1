. 'C:\Users\AFcse\AppData\Local\Temp\claude\s\444798418061\scratchpad\web_spolocne.ps1'
$base='http://127.0.0.1:8082/HRAME_STOLOVE_HRY'; $pub="$b\PHP\public_html"
function Kod($taj,$o){ (& $php "$s\totp_kod.php" $taj $o).Trim() }
function Taj($pg){ [regex]::Match($pg,'class="kluc"><code>([^<]+)</code>').Groups[1].Value }
function Kody($pg){ @([regex]::Matches($pg,'<li><code>([^<]+)</code></li>') | % { $_.Groups[1].Value }) }
function Zapni($j){ $g=Get-Str $j "$base/nastavenie_2fa.php?krok=2"; $taj=Taj $g; $g3=Get-Str $j "$base/nastavenie_2fa.php?krok=3"; $r=Send-Str $j "$base/nastavenie_2fa.php?krok=3" @{csrf=(Get-Csrf $g3);kod=(Kod $taj 0)}; @{taj=$taj;kody=(Kody $r);r=$r} }
function Save-Str($n,$pg){ $css=[IO.File]::ReadAllText("$pub\HRAME_STOLOVE_HRY\assets\css\styl.css",$u8); $h=$pg.Substring($pg.IndexOf('<!DOCTYPE')) -replace '<link rel="stylesheet"[^>]*>',"<style>$($css.Replace('$','$$'))</style>" -replace '<script[^>]*></script>',''; [IO.File]::WriteAllText("$s\d_$n.html",$h,$u8) }
$srv=$null
try {
Remove-Item $jA,$jB,$jC -ErrorAction SilentlyContinue
$srv=Start-Process -FilePath $php -ArgumentList '-S','127.0.0.1:8082','-t',"$pub" -PassThru -WindowStyle Hidden; Start-Sleep 2
& $php "$s\uklid018.php" prava; & $php "$s\uklid018.php" spravca
Enter-Spravca
$h=New-Heslo; New-Ucet $h; $null=Confirm-Ucet; $null=Enter-Str $jB 't_test_reg' $h
$a=Zapni $jB; Test-Str 'zapnutie 2FA: 10 zaloznych kodov' ($a.kody.Count -eq 10)
$null=Enter-Str $jC 't_test_reg' $h; $df=Get-Str $jC "$base/dvojfaktor.php"; Test-Str 'zadanie kodu: hlaska o zaloznom kode' ($df -match 'Stratili ste telef'); Save-Str 'kod' $df
$r=Send-Str $jC "$base/dvojfaktor.php" @{csrf=(Get-Csrf $df);kod=$a.kody[0]}; Test-Str 'prihlasenie zaloznym kodom' ($r -match ' 303 |Location:')
$u="$base/profil.php?cast=zabezpecenie"
$p=Get-Str $jC $u; Test-Str 'profil: riadok Zmenit telefon' ($p -match 'value="telefon"'); Save-Str 'profil_telefon' ($p -replace '<details class="uprava">(?=(?:(?!</details>).)*?value="telefon")','<details class="uprava" open>')
$g=Get-Str $jC "$base/nastavenie_2fa.php?krok=2"; Test-Str 'bez overenia sa sprievodca pri zapnutej 2FA neotvori' (-not (Taj $g))
$pred=[regex]::Matches((Read-Log),'t_test_reg@test.invalid').Count
$r=Send-Str $jC $u @{csrf=(Get-Csrf $p);akcia='telefon';sucasne='zle-heslo';kod=$a.kody[1]}; Test-Str 'zle heslo: neprejde' ($r -notmatch 'Location: .*nastavenie_2fa')
$r=Send-Str $jC $u @{csrf=(Get-Csrf $p);akcia='telefon';sucasne=$h;kod='AAAA-AAAA-AAAA'}; Test-Str 'zly kod: neprejde' ($r -notmatch 'Location: .*nastavenie_2fa')
$r=Send-Str $jC $u @{csrf=(Get-Csrf $p);akcia='telefon';sucasne=$h;kod=$a.kody[1]}; Test-Str 'heslo + zalozny kod: sprievodca' ($r -match 'Location: .*nastavenie_2fa')
$n=Zapni $jC; Test-Str 'novy telefon: nove tajomstvo a 10 novych kodov' ($n.taj -and $n.taj -ne $a.taj -and $n.kody.Count -eq 10)
Test-Str 'novy telefon: e-mail pouzivatelovi' ([regex]::Matches((Read-Log),'t_test_reg@test.invalid').Count -gt $pred)
Remove-Item $jC; $null=Enter-Str $jC 't_test_reg' $h; $df=Get-Str $jC "$base/dvojfaktor.php"
$r=Send-Str $jC "$base/dvojfaktor.php" @{csrf=(Get-Csrf $df);kod=$a.kody[2]}; Test-Str 'stary zalozny kod uz neplati' ($r -notmatch 'Location:')
$z=Get-Str $jA "$base/pouzivatelia/zoznam.php?q=t_test_reg"; $id=[regex]::Match($z,'detail\.php\?id=(\d+)[^>]*>(?:(?!</a>).)*t_test_reg').Groups[1].Value
if(-not $id){ $id=[regex]::Match($z,'(?s)t_test_reg.{0,300}?detail\.php\?id=(\d+)').Groups[1].Value }
$det="$base/pouzivatelia/detail.php?id=$id"; $g=Get-Str $jA $det; Test-Str 'detail: spravca ma Zrusit overenie' ($g -match 'value="zrus2fa"'); Save-Str 'detail_zrus' ($g -replace '<details class="uprava">(?=(?:(?!</details>).)*?value="zrus2fa")','<details class="uprava" open>')
$own=Get-Str $jA "$base/pouzivatelia/detail.php?id=190"; Test-Str 'detail vlastneho uctu: bez Zrusit' ($own -match '200 OK' -and $own -notmatch 'value="zrus2fa"')
$r=Send-Str $jA $det @{csrf=(Get-Csrf $g);akcia='zrus2fa';kod2fa='000000'}; Test-Str 'zly kod spravcu: nezrusi' ($r -notmatch 'Location:' -and (Get-Str $jA $det) -match 'value="zrus2fa"')
$taj=(Get-Content "$s\test_2fa_tajomstvo.txt" -Raw).Trim(); Start-Sleep 31
$r=Send-Str $jA $det @{csrf=(Get-Csrf $g);akcia='zrus2fa';kod2fa=(Kod $taj 0)}; Test-Str 'spravca zrusil overenie' ($r -match ' 303 ')
$g=Get-Str $jA $det; Test-Str 'detail: hlaska a tlacidlo zmizlo' ($g -match 'je zru' -and $g -notmatch 'value="zrus2fa"')
Remove-Item $jC; $r=Enter-Str $jC 't_test_reg' $h; Test-Str 'po zruseni staci heslo' ($r -match 'Location:' -and $r -notmatch 'Location: .*dvojfaktor.php')
$a=Zapni $jC; Test-Str 'opatovne zapnutie' ($a.kody.Count -eq 10)
$o=(("t_test_reg`r`nine_meno`r`n") | & $php "$b\nudzove\zrus_2fa.php") -join ' '; Test-Str 'nudzovy skript: rozne mena nic nezmenia' ($o -match 'nic sa nezmenilo')
$o=(("t_test_reg`r`nt_test_reg`r`n") | & $php "$b\nudzove\zrus_2fa.php") -join ' '; 'vystup: ' + $o; Test-Str 'nudzovy skript: zrusi overenie' ($o -match 'Hotovo')
$o=(("t_test_reg`r`nt_test_reg`r`n") | & $php "$b\nudzove\zrus_2fa.php") -join ' '; Test-Str 'nudzovy skript: druhykrat uz nie' ($o -match 'neexistuje')
} catch { "VYNIMKA: $($_.Exception.Message) @ $($_.InvocationInfo.ScriptLineNumber)" } finally {
$vys | % { "{0} {1}" -f $(if($_.ok){'OK   '}else{'CHYBA'}),$_.test }; "OK: $(@($vys | ? ok).Count) / $($vys.Count)"
if($srv -and -not $srv.HasExited){ Stop-Process -Id $srv.Id -Force }; & $php "$s\uklid018.php" uklid; Remove-Item $jA,$jB,$jC,"$s\pole*.txt" -ErrorAction SilentlyContinue }