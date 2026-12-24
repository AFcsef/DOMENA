. 'C:\Users\AFcse\AppData\Local\Temp\claude\s\444798418061\scratchpad\web_spolocne.ps1'
$mj="$base/vzhlad/moj.php"
function Get-Obchod(){ $g=Get-Str $jB "$base/nastavenie_2fa.php"; [regex]::Match($g,'<a href="https://play\.google\.com[^>]*>').Value }
function Set-Volbu($h){ $m=Get-Str $jB $mj; $h.csrf=Get-Csrf $m; Send-Str $jB $mj $h }
try { Start-Str; & $php "$s\uklid018.php" spravca; Enter-Spravca
$heslo=New-Heslo; New-Ucet $heslo; $null=Confirm-Ucet; $null=Enter-Str $jB 't_test_reg' $heslo
$g=Get-Str $jB $mj; Test-Str 'predvolene: v novej karte' ($g -match 'Externé odkazy otvárať' -and $g -match '<div class="riadok-hodnota">V novej karte')
$a=Get-Obchod; Test-Str 'externy odkaz sa otvara v novej karte s ochranou' ($a -match 'target="_blank"' -and $a -match 'rel="noopener noreferrer"')
$r=Set-Volbu @{pole='odkazy';odkazy='0'}; $g=Get-Str $jB $mj; Test-Str 'volba v tejto karte ulozena' ($r -match ' 303 ' -and $g -match '<div class="riadok-hodnota">V tejto karte')
$a=Get-Obchod; Test-Str 'externy odkaz bez target, ochrana ostava' ($a -ne '' -and $a -notmatch 'target=' -and $a -match 'rel="noopener noreferrer"')
$null=Set-Volbu @{pole='hustota';hustota='vzdusna'}; $g=Get-Str $jB $mj; Test-Str 'zmena inej volby necha odkazy' ($g -match '<div class="riadok-hodnota">V tejto karte')
$r=Send-Str $jB $mj @{csrf='zle';pole='odkazy';odkazy='1'}; $g=Get-Str $jB $mj; Test-Str 'zly csrf nic nezmeni' ($r -match ' 400 ' -and $g -match '<div class="riadok-hodnota">V tejto karte')
$g=Get-Str $jA $mj; Test-Str 'volba plati len pre jeden ucet' ($g -match '<div class="riadok-hodnota">V novej karte')
$null=Set-Volbu @{povodne='1'}; $g=Get-Str $jB $mj; Test-Str 'obnovit predvolene vrati novu kartu' ($g -match '<div class="riadok-hodnota">V novej karte')
} catch { "VYNIMKA: $($_.Exception.Message)" } finally { Stop-Str }