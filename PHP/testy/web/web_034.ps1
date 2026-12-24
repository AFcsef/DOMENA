. "$PSScriptRoot\web_spolocne.ps1"
$taj=(Get-Content "$s\test_2fa_tajomstvo.txt" -Raw).Trim()
function Get-Kod(){ Start-Sleep 31; (& $php "$s\totp_kod.php" $taj 0).Trim() }
function Get-Pocet($re){ [regex]::Matches((Read-Log),$re).Count }
try { Start-Str; & $php "$s\uklid018.php" spravca
Enter-Spravca
$h1=New-Heslo; New-Ucet $h1; $null=Confirm-Ucet
$zoz=Get-Str $jA "$base/pouzivatelia/zoznam.php"
$idU=[regex]::Match($zoz,'detail\.php\?id=(\d+)"[^>]*>t_test_reg<').Groups[1].Value
$det="$base/pouzivatelia/detail.php?id=$idU"
$d1=Get-Str $jA $det; Test-Str 'spravca vidi zmenu e-mailu pri cudzom ucte' ($d1 -match 'name="akcia" value="email"')
$own=Get-Str $jA "$base/pouzivatelia/detail.php?id=190"; Test-Str 'pri vlastnom ucte formular nie je' ($own -notmatch 'name="akcia" value="email"')
$r=Send-Str $jA $det @{csrf=(Get-Csrf $d1);akcia='email';email='t_test_reg2@test.invalid';kod2fa='000000'}; Test-Str 'zly kod 2FA odmietnuty' ($r -match 'class="chyba"')
$r=Send-Str $jA $det @{csrf='zle';akcia='email';email='t_test_reg2@test.invalid';kod2fa='000000'}; Test-Str 'zly csrf' ($r -match '400 ')
$r=Send-Str $jA $det @{csrf=(Get-Csrf $d1);akcia='email';email='t_test_reg2@test.invalid';kod2fa=(Get-Kod)}
Test-Str 'spravca zadal novu adresu' ($r -match '303 ' -and (Read-Log) -match 'Komu: t_test_reg2@test.invalid')
Test-Str 'oznam na povodnu adresu' ((Read-Log) -match 'Komu: t_test_reg@test.invalid\r?\nPredmet: \S+ o zmenu')
$d2=Get-Str $jA $det; Test-Str 'e-mail sa pred potvrdenim nemeni' ($d2.Contains('t_test_reg@test.invalid'))
$null=Confirm-Ucet; $d3=Get-Str $jA $det; Test-Str 'po potvrdeni plati nova adresa' ($d3.Contains('riadok-hodnota">t_test_reg2@test.invalid<'))

$null=Enter-Str $jB 't_test_reg' $h1
$pr=Get-Str $jB "$base/profil.php"; Test-Str 'pouzivatel vidi zalozny e-mail' ($pr -match 'value="zalozny"')
$c=Get-Csrf $pr
$r=Send-Str $jB "$base/profil.php" @{csrf=$c;akcia='zalozny';email='t_test_reg2@test.invalid';sucasne=$h1}; Test-Str 'zalozna = hlavna odmietnuta' ($r -match 'class="chyba"')
$n0=Get-Pocet 'Komu: t_test_zal@'; $r=Send-Str $jB "$base/profil.php" @{csrf=$c;akcia='zalozny';email='t_test_zal@test.invalid';sucasne='zle-heslo-zle'}; Test-Str 'zle heslo odmietnute' ($r -match 'class="chyba"' -and (Get-Pocet 'Komu: t_test_zal@') -eq $n0)
$r=Send-Str $jB "$base/profil.php" @{csrf=$c;akcia='zalozny';email='t_test_2fa@test.invalid';sucasne=$h1}; Test-Str 'cudzia adresa: rovnaka odpoved, majitel dostane upozornenie bez odkazu' ($r -match '303 ' -and (Read-Log) -match 'Komu: t_test_2fa@test.invalid\r?\nPredmet: Niekto zadal' -and (Read-Log) -notmatch 'Komu: t_test_2fa@test.invalid\r?\nPredmet: Overte')
$r=Send-Str $jB "$base/profil.php" @{csrf=$c;akcia='zalozny';email='t_test_zal@test.invalid';sucasne=$h1}; Test-Str 'ziadost o zaloznu adresu' ($r -match '303 ' -and (Read-Log) -match 'Komu: t_test_zal@test.invalid')
Test-Str 'oznam na hlavnu adresu' ((Read-Log) -match 'Komu: t_test_reg2@test.invalid\r?\nPredmet: Zmena z')
$null=Confirm-Ucet
$pr=Get-Str $jB "$base/profil.php"; Test-Str 'profil ukazuje zaloznu adresu' ($pr.Contains('riadok-hodnota">t_test_zal@test.invalid<'))
$z=Get-Str $jC "$base/zabudnute_heslo.php"; $n=Get-Pocet 'reset_hesla\.php\?t='
$null=Send-Str $jC "$base/zabudnute_heslo.php" @{csrf=(Get-Csrf $z);email='t_test_zal@test.invalid'}
Test-Str 'zabudnute heslo posle odkaz na zaloznu adresu' ((Get-Pocet 'reset_hesla\.php\?t=') -eq $n+1 -and (Read-Log) -match 'Komu: t_test_zal@test.invalid\r?\nPredmet: [^\n]*hesl')
$tok=Get-Tok 'reset_hesla.php'; $h2=New-Heslo; $g=Get-Str $jC "$base/reset_hesla.php?t=$tok"
$r=Send-Str $jC "$base/reset_hesla.php" @{csrf=(Get-Csrf $g);t=$tok;heslo=$h2;heslo2=$h2}; Test-Str 'obnova hesla cez zaloznu adresu' ($r -match '303 ')
Remove-Item $jB; $r=Enter-Str $jB 't_test_reg' $h2; Test-Str 'prihlasenie novym heslom' ($r -match '30[23] ' -and (Get-Str $jB "$base/profil.php") -match 'value="zalozny"')
$r=Send-Str $jB $det @{csrf=(Get-Csrf (Get-Str $jB "$base/profil.php"));akcia='email';email='x@test.invalid';kod2fa='000000'}; Test-Str 'bezny pouzivatel nezmeni cudzi e-mail' ($r -match '403 ')
$c=Get-Csrf (Get-Str $jB "$base/profil.php")
$r=Send-Str $jB "$base/profil.php" @{csrf=$c;akcia='zalozny_odstran';sucasne='zle-heslo-zle'}; Test-Str 'odstranenie so zlym heslom odmietnute' ($r -match 'class="chyba"')
$r=Send-Str $jB "$base/profil.php" @{csrf=$c;akcia='zalozny_odstran';sucasne=$h2}; Test-Str 'zalozny e-mail odstraneny' ($r -match '303 ' -and -not (Get-Str $jB "$base/profil.php").Contains('t_test_zal@'))
$h3=New-Heslo; $c=Get-Csrf (Get-Str $jB "$base/profil.php"); $r=Send-Str $jB "$base/profil.php" @{csrf=$c;akcia='heslo';sucasne='zle-heslo-zle';heslo=$h3;heslo2=$h3}; Test-Str 'zmena hesla v profile: zle sucasne heslo' ($r -match 'class="chyba"' -and $r -match '<details class="uprava" open')
$c=Get-Csrf (Get-Str $jB "$base/profil.php"); $r=Send-Str $jB "$base/profil.php" @{csrf=$c;akcia='heslo';sucasne=$h2;heslo=$h3;heslo2=$h3}; Test-Str 'zmena hesla v profile' ($r -match '303 ')
$z=Get-Str $jC "$base/zabudnute_heslo.php"; $n=Get-Pocet 'reset_hesla\.php\?t='
$null=Send-Str $jC "$base/zabudnute_heslo.php" @{csrf=(Get-Csrf $z);email='t_test_zal@test.invalid'}
Test-Str 'po odstraneni sa na zaloznu nic neposiela' ((Get-Pocet 'reset_hesla\.php\?t=') -eq $n)
} catch { "VYNIMKA: $($_.Exception.Message) $($_.InvocationInfo.ScriptLineNumber)" } finally { Stop-Str }