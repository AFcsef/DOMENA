. 'C:\Users\AFcse\AppData\Local\Temp\claude\s\444798418061\scratchpad\web_spolocne.ps1'
$pub="$b\PHP\public_html\HRAME_STOLOVE_HRY"; $tx="$base/texty/index.php"
function Save-Str($n,$pg,[switch]$otvorene){ $css=[IO.File]::ReadAllText("$pub\assets\css\styl.css",$u8); $h=$pg.Substring($pg.IndexOf('<!DOCTYPE')) -replace '<link rel="stylesheet"[^>]*>',"<style>$($css.Replace('$','$$'))</style>" -replace '<script[^>]*></script>',''; if($otvorene){ $h=([regex]'<details class="uprava">').Replace($h,'<details class="uprava" open>',1) }; [IO.File]::WriteAllText("$s\d_$n.html",$h,$u8); $script:mena+=$n }
function Get-Pole($pg,$meno){ [Net.WebUtility]::HtmlDecode([regex]::Match($pg,"name=`"$meno`"[^>]*?value=`"([^`"]*)`"").Groups[1].Value) }
$script:mena=@()
try { Start-Str; & $php "$s\uklid018.php" spravca
$r=Get-Str $jC $tx; Test-Str 'texty: neprihlaseny presmerovany' ($r -match 'Location: .*prihlasenie.php')
Save-Str 'prihlasenie' (Get-Str $jC "$base/prihlasenie.php")
Enter-Spravca
$g=Get-Str $jA $tx; Test-Str 'texty: spravca vidi obrazovku, pocty a ceruzky' ($g -match '200 OK' -and $g -match '<h1>Texty a bubliny</h1>' -and $g -match 'class="pocet">\d+' -and $g -match 'summary class="ceruzka"' -and $g -match 'texty/index.php"[^>]*>Texty a bubliny')
Save-Str 'texty' $g
$g=Get-Str $jA "$tx`?t=bublina"; Test-Str 'filter typu bublina' ($g -match 'typ-bublina' -and $g -notmatch 'typ-chyba">')
Save-Str 'texty_bubliny' $g -otvorene
$g=Get-Str $jA "$tx`?k=vzhlad"; Test-Str 'filter komponentu' ($g -match 'text-riadok' -and $g -match 'k=vzhlad" aria-current')
$g=Get-Str $jA "$tx`?q=zzzz_nic"; Test-Str 'hladanie bez vysledku' ($g -match 'Nič sa nenašlo')
$g=Get-Str $jA "$tx`?q=%3Cscript%3Ealert(1)%3C%2Fscript%3E&k=%22%3E%3Cb&t=zle&s=-1"; Test-Str 'filter: nebezpecny vstup je escapovany, neplatne hodnoty zahodene' ($g -match '200 OK' -and $g -notmatch '<script>alert' -and $g -notmatch '"><b')
$e=Get-Str $jA "$tx`?t=email"; if($e -match 'typ-email'){ Save-Str 'texty_email' $e -otvorene; Test-Str 'e-mailovy text: zamok a pole kodu' ($e -match 'name="kod2fa"') } else { 'INFO: ziadne e-mailove texty' }
$g=Get-Str $jA "$tx`?q=jadro.web.nazov"; $u="$tx`?q=jadro.web.nazov"
$id=Get-Pole $g 'id'; $ver=Get-Pole $g 'verzia'; $orig=[Net.WebUtility]::HtmlDecode([regex]::Match($g,'(?s)<textarea name="hodnota"[^>]*>(.*?)</textarea>').Groups[1].Value); $c=Get-Csrf $g
$r=Send-Str $jA $u @{csrf='zle';id=$id;verzia=$ver;hodnota='Pokus'}; Test-Str 'zly csrf odmietnuty' ($r -match ' 400 ')
$r=Send-Str $jA $u @{csrf=$c;id=$id;verzia=$ver;hodnota='<b>x</b>'}; Test-Str 'HTML v texte odmietnute' ($r -match 'Text sa nepodarilo ulo')
$r=Send-Str $jA $u @{csrf=$c;id=$id;verzia=$ver;hodnota='Skusobny nazov 039'}; Test-Str 'ulozenie textu' ($r -match ' 303 ')
$g=Get-Str $jA $u; Test-Str 'zmeneny text sa ukaze a da sa vratit' ($g -match 'Skusobny nazov 039' -and ($orig -eq 'Hráme stolové hry' -and $g -match 'value="obnov"' -or $orig -ne 'Hráme stolové hry'))
$r=Send-Str $jA $u @{csrf=$c;id=$id;verzia=$ver;hodnota='Iny'}; Test-Str 'subezna zmena: konflikt verzie' ($r -match 'medzitým zmenil')
$g=Get-Str $jA $u; $ver=Get-Pole $g 'verzia'; $r=Send-Str $jA $u @{csrf=(Get-Csrf $g);id=$id;verzia=$ver;hodnota='Hráme stolové hry'}; Test-Str 'povodna hodnota vratena' ($r -match ' 303 ' -and (Get-Str $jA $u).Contains('Hráme stolové hry'))
$h1=New-Heslo; New-Ucet $h1; $z=Get-Str $jB "$base/registracia.php?t=$(Get-Tok 'registracia.php')"
$null=Confirm-Ucet; $null=Enter-Str $jB 't_test_reg' $h1
$g=Get-Str $jB $tx; Test-Str 'bez prava: 403 a ziadne texty' ($g -match ' 403 ' -and $g -notmatch 'text-riadok')
$g=Get-Str $jB "$base/profil.php"; Test-Str 'bez prava: odkaz v menu chyba' ($g -notmatch 'texty/index.php')
$r=Send-Str $jB $u @{csrf=(Get-Csrf $g);id=$id;verzia='1';hodnota='Utok'}; Test-Str 'bez prava: ulozenie neprejde' ($r -match ' 403 ' -and (Get-Str $jA $u) -notmatch '>Utok<')
Save-Str 'profil_bez_prav' $g -otvorene
$g=Get-Str $jA "$base/profil.php?cast=zabezpecenie"; Save-Str 'profil_heslo' ([regex]::Replace($g,'(<div class="riadok-nazov">Heslo</div>(?s:.*?))<details class="uprava">','$1<details class="uprava" open>'))
$p=Get-Str $jA "$base/pouzivatelia/pozvanky.php"; $null=Send-Str $jA "$base/pouzivatelia/pozvanky.php" @{csrf=(Get-Csrf $p);akcia='vytvor';email='t_test_reg2@test.invalid';meno=''}
Save-Str 'registracia' (Get-Str $jC "$base/registracia.php?t=$(Get-Tok 'registracia.php')")
$m=@(Get-Content "$s\d_mena.txt" -ErrorAction SilentlyContinue) + $script:mena | Select-Object -Unique
[IO.File]::WriteAllLines("$s\d_mena.txt",[string[]]$m)
} catch { "VYNIMKA: $($_.Exception.Message)" } finally { Stop-Str }