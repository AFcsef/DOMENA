. 'C:\Users\AFcse\AppData\Local\Temp\claude\s\444798418061\scratchpad\web_spolocne.ps1'
$pub="$b\PHP\public_html\HRAME_STOLOVE_HRY"; $sim="$base/pouzivatelia/simulacia.php"; $role="$base/pouzivatelia/role.php"
function Save-Str($n,$pg){ $css=[IO.File]::ReadAllText("$pub\assets\css\styl.css",$u8); $h=$pg.Substring($pg.IndexOf('<!DOCTYPE')) -replace '<link rel="stylesheet"[^>]*>',"<style>$($css.Replace('$','$$'))</style>" -replace '<script[^>]*></script>',''; [IO.File]::WriteAllText("$s\d_$n.html",$h,$u8); $script:mena+=$n }
function Get-Maska($pg){ [regex]::Matches($pg,'(?s)name="rola" value="(\d+)">\s*<button[^>]*aria-label="Simulovať rolu: ([^"]*)"') }
$script:mena=@()
try { Start-Str; & $php "$s\uklid018.php" spravca; Enter-Spravca
$g=Get-Str $jA $role; $m=Get-Maska $g; Test-Str 'roly: maska pri kazdej role' ($m.Count -ge 2 -and $m.Count -eq ([regex]::Matches($g,'rola_prava.php\?id=')).Count)
Save-Str 'sim_roly' $g
$idB=($m | ? { $_.Groups[2].Value -match 'Pou' } | Select-Object -First 1).Groups[1].Value
$idAdm=($m | ? { $_.Groups[2].Value -match 'Správca' } | Select-Object -First 1).Groups[1].Value
$c=Get-Csrf $g
$r=Send-Str $jA $sim @{csrf='zle';akcia='zacni';rola=$idB}; Test-Str 'zly csrf: simulacia sa nezapne' ($r -match ' 400 ' -and (Get-Str $jA $role) -notmatch 'class="simulacia"')
$r=Send-Str $jA $sim @{csrf=$c;akcia='zacni';rola='999999'}; Test-Str 'neexistujuca rola: odmietnuta' ($r -match ' 403 ' -and (Get-Str $jA $role) -notmatch 'class="simulacia"')
$r=Send-Str $jA $sim @{csrf=$c;akcia='zacni';rola=$idB}; Test-Str 'zapnutie simulacie: presmerovanie na profil' ($r -match 'Location: /HRAME_STOLOVE_HRY/profil.php')
$p=Get-Str $jA "$base/profil.php"; Test-Str 'stitok v liste s nazvom roly, bez odkazov spravy' ($p -match 'class="hlavicka simuluje"' -and $p -match 'Simulácia: Pou' -and $p -notmatch 'pouzivatelia/zoznam.php' -and $p -notmatch 'texty/index.php' -and $p -notmatch 'moduly/index.php' -and $p -notmatch 'href="/HRAME_STOLOVE_HRY/vzhlad/index.php"')
$p=Get-Str $jA "$base/profil.php?cast=opravnenia"; Test-Str 'profil ukazuje simulovanu rolu, nie spravcu' ($p -match 'Rola: Pou' -and $p -notmatch 'Rola: Správca')
Save-Str 'sim_profil' $p
Test-Str 'casti profilu su samostatne, bez kotiev' ($p -notmatch 'profil.php#' -and (Get-Str $jA "$base/profil.php") -notmatch 'value="heslo"' -and (Get-Str $jA "$base/profil.php?cast=zabezpecenie") -match 'value="heslo"' -and (Get-Str $jA "$base/profil.php?cast=zle") -match '<h1>Moje údaje</h1>')
foreach($u in 'pouzivatelia/role.php','pouzivatelia/zoznam.php','texty/index.php','moduly/index.php','vzhlad/index.php','pouzivatelia/pozvanky.php'){ $r=Get-Str $jA "$base/$u"; Test-Str "simulacia: $u zamietnute, stitok ostava" ($r -match ' 403 ' -and $r -match 'class="simulacia"') }
$r=Send-Str $jA "$base/texty/index.php" @{csrf=(Get-Csrf $p);id='1';verzia='1';hodnota='Utok'}; Test-Str 'simulacia: ulozenie textu zamietnute' ($r -match ' 403 ')
$r=Send-Str $jA $sim @{csrf=(Get-Csrf $p);akcia='ukonci'}; $g=Get-Str $jA $role; Test-Str 'ukoncenie vrati spravcu' ($r -match ' 303 ' -and $g -match ' 200 OK' -and $g -notmatch 'class="simulacia"' -and $g -match 'texty/index.php')
$r=Send-Str $jA $sim @{csrf=(Get-Csrf $g);akcia='zacni';rola=$idAdm}; $g=Get-Str $jA $role; Test-Str 'simulacia roly spravcu: stitok, roly viditelne, riadok zvyrazneny' ($r -match 'Location: .*role.php' -and $g -match 'class="simulacia"' -and $g -match 'class="klik simulovana"')
Save-Str 'sim_aktivna' $g
$r=Send-Str $jA $sim @{csrf=(Get-Csrf $g);akcia='zacni';rola=$idB}; Test-Str 'prepnutie z jednej simulacie do druhej' ($r -match 'Location: .*profil.php')
$p=Get-Str $jA "$base/profil.php"; $r=Send-Str $jA "$base/odhlasenie.php" @{csrf=(Get-Csrf $p)}; Start-Sleep 35; Enter-Spravca; $g=Get-Str $jA $role; Test-Str 'odhlasenie simulaciu ukonci' ($g -match ' 200 OK' -and $g -notmatch 'class="simulacia"')
$h1=New-Heslo; New-Ucet $h1; $null=Confirm-Ucet; $null=Enter-Str $jB 't_test_reg' $h1
$p=Get-Str $jB "$base/profil.php"; $r=Send-Str $jB $sim @{csrf=(Get-Csrf $p);akcia='zacni';rola=$idAdm}; Test-Str 'nie-spravca simulaciu nespusti' ($r -match ' 403 ')
$p=Get-Str $jB "$base/profil.php"; Test-Str 'nie-spravca: bez stitku a bez prav spravcu' ($p -notmatch 'class="simulacia"' -and $p -notmatch 'pouzivatelia/zoznam.php')
$l=@(Get-Content "$s\d_mena.txt") + $script:mena | Select-Object -Unique; [IO.File]::WriteAllLines("$s\d_mena.txt",[string[]]$l)
} catch { "VYNIMKA: $($_.Exception.Message)" } finally { Stop-Str }