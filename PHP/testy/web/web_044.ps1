. 'C:\Users\AFcse\AppData\Local\Temp\claude\s\444798418061\scratchpad\web_spolocne.ps1'
$pub="$b\PHP\public_html\HRAME_STOLOVE_HRY"; $pz="$base/pouzivatelia/pozvanky.php"; $mail='t_test_reg@test.invalid'; $mena=@()
function Save-Str($n,$pg){ $css=[IO.File]::ReadAllText("$pub\assets\css\styl.css",$u8); $h=$pg.Substring($pg.IndexOf('<!DOCTYPE')) -replace '<link rel="stylesheet"[^>]*>',"<style>$($css.Replace('$','$$'))</style>" -replace '<script[^>]*></script>',''; [IO.File]::WriteAllText("$s\d_$n.html",$h,$u8) }
function Get-Pocet(){ [regex]::Matches((Read-Log),"Komu: $mail").Count }
try { Start-Str; & $php "$s\uklid018.php" spravca; Enter-Spravca
$g=Get-Str $jA $pz; Test-Str 'pole s predvolenym textom' ($g -match '<textarea id="uvod"[^>]*>Dobrý deň,' -and $g -match 'pozývame vás na web' -and $g -match 'nikde sa neuloží')
$c=Get-Csrf $g
$r=Send-Str $jA $pz @{csrf=$c;akcia='vytvor';email=$mail;meno='';uvod="Dobrý deň,`r`n`r`npozývame vás na web Hráme stolové hry."}; $m=(Read-Log); $p=$m.Substring($m.LastIndexOf("Komu: $mail")); Test-Str 'nezmeneny text: predvoleny uvod aj odkaz v e-maile' ($r -match ' 303 ' -and $p -match 'pozývame vás na web' -and $p -match 'registracia.php\?t=[0-9a-f]{64}' -and $p -match 'Zaregistrujete sa')
$tajny='TAJNY-TEXT-7341'
$r=Send-Str $jA $pz @{csrf=$c;akcia='vytvor';email=$mail;meno='';uvod="Ahoj Janko,`n$tajny <b>x</b> {odkaz}"}; $m=(Read-Log); $p=$m.Substring($m.LastIndexOf("Komu: $mail")); Test-Str 'upraveny text: odoslane, odkaz ostava' ($r -match ' 303 ' -and $p -match 'registracia.php\?t=[0-9a-f]{64}' -and $p -match 'vlastny uvod pozvanky sa nezapisuje')
$vsade = @(Get-ChildItem "$d\logy","$d\relacie" -File -ErrorAction SilentlyContinue | Select-String -SimpleMatch $tajny).Count
$dump="$s\dump_044.sql"; & $php "$b\SQL\nastroje\db.php" zaloha $dump | Out-Null; $maDump=(Test-Path $dump) -and (Get-Item $dump).Length -gt 10000; $vDb=@(Select-String -LiteralPath $dump -Pattern $tajny -SimpleMatch).Count; Remove-Item $dump
Test-Str 'upraveny text nie je v logoch, relaciach ani v databaze' ($maDump -and $vsade -eq 0 -and $vDb -eq 0)
$g=Get-Str $jA $pz; Test-Str 'po odoslani je v poli znova predvoleny text' ($g -notmatch $tajny -and $g -match 'pozývame vás na web')
$n=Get-Pocet; $r=Send-Str $jA $pz @{csrf=$c;akcia='vytvor';email=$mail;meno='';uvod=('a'*1001)}; Test-Str 'pridlhy text odmietnuty, nic neodoslane' ($r -match 'class="chyba"' -and (Get-Pocet) -eq $n)
$r=Send-Str $jA $pz @{csrf=$c;akcia='vytvor';email=$mail;meno='';uvod="zly$([char]7)znak <script>x</script>"}; Test-Str 'riadiaci znak odmietnuty a text vo formulari escapovany' ($r -match 'class="chyba"' -and (Get-Pocet) -eq $n -and $r -notmatch '<script>x')
$g=Get-Str $jA "$base/pouzivatelia/zoznam.php"; Test-Str 'zoznam pouzivatelov ma sipky' ($g -match '<tr class="klik">' -and $g -match '<td class="sipka"')
$g=Get-Str $jA "$base/pouzivatelia/role.php"; Test-Str 'zoznam roli ma sipky' ($g -match '<td class="sipka"')
Save-Str 'pozvanky_text' (Get-Str $jA $pz)
$n=Get-Pocet; $i=0
foreach($odkaz in 'http://zly.test/x','Pozri www.zly.sk','klikni zly-web.com','napis na a@zly.sk','javascript:alert(1)'){
  $r=Send-Str $jA $pz @{csrf=$c;akcia='vytvor';email=$mail;meno='';uvod="Ahoj, $odkaz"}
  Test-Str "iny odkaz odmietnuty: $odkaz" ($r -match 'nemožno vložiť odkaz' -and (Get-Pocet) -eq $n)
}
$r=Send-Str $jA $pz @{csrf=$c;akcia='vytvor';email=$mail;meno='';uvod="Ahoj, hrame o 18.30 dna 24.12.2026, t. j. v piatok."}; Test-Str 'bezny text s bodkami prejde' ($r -match ' 303 ' -and (Get-Pocet) -eq $n+1)
$g=Get-Str $jA $pz; Test-Str 'vysvetlenie pod polom hovori o odkazoch' ($g -match 'Iné odkazy a adresy v texte nie sú dovolené')
} catch { "VYNIMKA: $($_.Exception.Message)" } finally { Stop-Str }