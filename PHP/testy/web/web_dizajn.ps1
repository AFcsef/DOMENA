. "$PSScriptRoot\web_spolocne.ps1"
$pub="$b\PHP\public_html\HRAME_STOLOVE_HRY"
function Save-Str($n,$pg,[switch]$otvorene){ $css=[IO.File]::ReadAllText("$pub\assets\css\styl.css",$u8); $h=$pg.Substring($pg.IndexOf('<!DOCTYPE')) -replace '<link rel="stylesheet"[^>]*>',"<style>$($css.Replace('$','$$'))</style>" -replace '<script[^>]*></script>',''; if($otvorene){ $h=$h.Replace('<details class="ponuka">','<details class="ponuka" open>') }; [IO.File]::WriteAllText("$s\d_$n.html",$h,$u8) }
try { Start-Str; & $php "$s\uklid018.php" spravca
Save-Str 'verejna' (Get-Str $jC "$base/index.php")
$r=Get-Str $jC "$base/pouzivatelia/zoznam.php"; Test-Str 'neprihlaseny: sprava presmeruje' ($r -match 'Location: .*prihlasenie.php')
$r=Get-Str $jC "$base/profil.php"; Test-Str 'neprihlaseny: profil presmeruje' ($r -match 'Location: .*prihlasenie.php')
$r=Get-Str $jC "$base/assets/js/ponuka.js"; Test-Str 'skript menu sa nacita' ($r -match '200 OK')
Enter-Spravca
$i=Get-Str $jA "$base/index.php"; Save-Str 'uvod' $i; Save-Str 'menu' $i -otvorene
Test-Str 'prihlaseny: meno a odkazy v menu' ($i -match 'class="ponuka"' -and $i -match 'profil.php">Môj profil' -and $i -match 'pouzivatelia/role.php' -and $i -match 'Vitajte medzi stolovými hrami' -and $i -notmatch 'class="bok"')
$z=Get-Str $jA "$base/pouzivatelia/zoznam.php"; Save-Str 'zoznam' $z; Test-Str 'zoznam: bocny panel a zvyraznena polozka' ($z -match 'class="bok"' -and $z -match 'zoznam.php" aria-current="page"')
$ro=Get-Str $jA "$base/pouzivatelia/role.php"; $id=[regex]::Matches($ro,'rola_prava\.php\?id=(\d+)') | % { $_.Groups[1].Value } | Select-Object -Unique
$n=0; foreach($x in $id){ $m=Get-Str $jA "$base/pouzivatelia/rola_prava.php?id=$x"; if($m -notmatch 'checkbox" name="prava\[\]"[^>]*disabled'){ Save-Str 'matica' $m; break } }
$p=Get-Str $jA "$base/profil.php"; Test-Str 'profil: zoznam opravneni' ($p -match 'Vaše oprávnenia')
} catch { "VYNIMKA: $($_.Exception.Message)" } finally { Stop-Str }