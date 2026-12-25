. "$PSScriptRoot\web_spolocne.ps1"
Start-Str | Out-Null
function Sql($code){ [IO.File]::WriteAllText("$s\sqlp.php","<?php require '$($b.Replace('\','/'))/SQL/testy/spolocne.php'; $code",$u8); (& $php "$s\sqlp.php") -join "`n" }
$a=0;$r2=0
try {
  & $php "$s\uklid018.php" spravca | Out-Null; Enter-Spravca
  $csrf=Get-Csrf (Get-Str $jA "$base/stolove_hry/uprava.php")
  $a=[int][regex]::Match((Send-Str $jA "$base/stolove_hry/uprava.php" @{csrf=$csrf;akcia='zaklad';auto='1';nazov='t_mazanie_zaklad';typ='1';czsk_stav='neoverene'}),'"id":(\d+)').Groups[1].Value
  $r2=[int][regex]::Match((Send-Str $jA "$base/stolove_hry/uprava.php" @{csrf=$csrf;akcia='zaklad';auto='1';nazov='t_mazanie_rozs';typ='2';czsk_stav='neoverene'}),'"id":(\d+)').Groups[1].Value
  Test-Str "skusobne hry ($a, $r2)" ($a -gt 0 -and $r2 -gt 0)
  $null=Sql "rows('INSERT INTO stolove_hry_vazby (id_stolove_hry,id_stolove_hry_rozsirenie) VALUES ($a,$r2)'); rows('INSERT INTO stolove_hry_komponenty (id_stolove_hry,nazov) VALUES ($a,CHAR(120))'); `$rod=rows('SELECT MAX(id) i FROM stolove_hry_komponenty WHERE id_stolove_hry=$a')[0]['i']; rows('INSERT INTO stolove_hry_komponenty (id_stolove_hry,id_stolove_hry_komponenty,nazov) VALUES ($a,'.`$rod.',CHAR(121))');"
  $k=Sql "echo rows('SELECT MIN(id) i FROM stolove_hry_komponenty WHERE id_stolove_hry=$a')[0]['i'];"
  $u="$base/stolove_hry/uprava.php?id=$a"
  $pocet={ Sql "echo count(rows('SELECT id FROM stolove_hry_komponenty WHERE id_stolove_hry=$a AND zmazane IS NULL'));" }
  $o=Send-Str $jA $u @{csrf=$csrf;akcia='zmazat_riadok';cast='komponenty';id_riadku="$k"}
  Test-Str 'komponent s podradenymi sa bez volby nezmaze' ((& $pocet) -eq '2' -and $o.Contains('class="chyba"'))
  Test-Str 'editor ma otazku pred zmazanim' ((Get-Str $jA $u).Contains('data-naozaj='))
  $null=Send-Str $jA $u @{csrf=$csrf;akcia='zmazat_riadok';cast='komponenty';id_riadku="$k";aj_podriadene='1'}
  Test-Str 's volbou sa zmaze aj s podradenymi' ((& $pocet) -eq '0')
  $h=Get-Str $jA "$base/stolove_hry/hra.php?id=$a"
  Test-Str 'stranka hry s rozsirenim neponuka zmazanie' (-not $h.Contains('name="kod2fa"'))
  Start-Sleep 31
  $taj=(Get-Content "$s\test_2fa_tajomstvo.txt" -Raw).Trim()
  $o=Send-Str $jA "$base/stolove_hry/hra.php?id=$a" @{csrf=$csrf;akcia='zmazat';kod2fa=(& $php "$s\totp_kod.php" $taj 0).Trim()}
  Test-Str 'zakladna hra s rozsirenim sa nezmaze ani priamou poziadavkou' ((Sql "echo count(rows('SELECT id FROM stolove_hry WHERE id=$a'));") -eq '1' -and $o.Contains('class="chyba"'))
  function Kod { Start-Sleep 31; (& $php "$s\totp_kod.php" (Get-Content "$s\test_2fa_tajomstvo.txt" -Raw).Trim() 0).Trim() }
  $zm="$base/stolove_hry/zmazane.php"
  $o=Get-Str $jA $zm
  Test-Str 'zmazany komponent je v Zmazanych (raz, aj s podradenym)' ([regex]::Matches($o,'name="akcia" value="obnov"').Count -eq 1 -and $o.Contains('name="druh" value="komponent"'))
  $null=Send-Str $jA $zm @{csrf=$csrf;akcia='obnov';druh='komponent';id="$k"}
  Test-Str 'obnovenie vrati komponent aj s podradenym' ((& $pocet) -eq '2')
  $null=Send-Str $jA "$base/stolove_hry/hra.php?id=$r2" @{csrf=$csrf;akcia='zmazat';kod2fa=(Kod)}
  Test-Str 'rozsirenie ide do Zmazanych, v databaze ostava' ((Sql "echo rows('SELECT stav FROM stolove_hry WHERE id=$r2')[0]['stav'];") -eq '4')
  Test-Str 'zmazana hra sa neda otvorit' (-not (Get-Str $jA "$base/stolove_hry/hra.php?id=$r2").Contains('t_mazanie_rozs'))
  Test-Str 'zmazana hra nie je v zozname' (-not (Get-Str $jA "$base/stolove_hry/index.php?hladaj=t_mazanie_rozs").Contains("hra.php?id=$r2`""))
  $null=Send-Str $jA "$base/stolove_hry/hra.php?id=$a" @{csrf=$csrf;akcia='zmazat';kod2fa=(Kod)}
  Test-Str 'zakladna hra sa po zmazani rozsirenia da zmazat' ((Sql "echo rows('SELECT stav FROM stolove_hry WHERE id=$a')[0]['stav'];") -eq '4')
  $null=Send-Str $jA $zm @{csrf=$csrf;akcia='obnov';druh='hra';id="$a"}
  Test-Str 'obnovena hra ma povodny stav a komponenty' ((Sql "echo rows('SELECT stav FROM stolove_hry WHERE id=$a')[0]['stav'];") -eq '0' -and (& $pocet) -eq '2')
  $o=Send-Str $jA $zm @{csrf=$csrf;akcia='natrvalo';druh='hra';id="$r2";kod2fa='000000'}
  Test-Str 'natrvalo bez spravneho kodu nezmaze' ((Sql "echo count(rows('SELECT id FROM stolove_hry WHERE id=$r2'));") -eq '1')
  $null=Send-Str $jA $zm @{csrf=$csrf;akcia='natrvalo';druh='hra';id="$a";kod2fa=(Kod)}
  Test-Str 'natrvalo sa neda zmazat hra, ktora nie je v Zmazanych' ((Sql "echo count(rows('SELECT id FROM stolove_hry WHERE id=$a'));") -eq '1')
  # dva subory: jeden len pri mazanej hre, druhy zdielany so zakladnou
  $sub="$b\PHP\data\HRAME_STOLOVE_HRY\subory\stolove_hry"; $f1=('a'*60)+'0001.pdf'; $f2=('a'*60)+'0002.pdf'; foreach($n in $f1,$f2){ [IO.File]::WriteAllText("$sub\$n",'%PDF-test') }
  $ad='/HRAME_STOLOVE_HRY/stolove_hry/subor.php?s='
  foreach($x in @(@($r2,$f1),@($r2,$f2),@($a,$f2))){ $null=Sql "rows(`"INSERT INTO stolove_hry_prilohy (id_stolove_hry,druh,nazov,cesta,ulozisko) VALUES ($($x[0]),'subor','t','$ad$($x[1])','server')`");" }
  $null=Send-Str $jA $zm @{csrf=$csrf;akcia='natrvalo';druh='hra';id="$r2";kod2fa=(Kod)}
  Test-Str 'natrvalo zmaze aj subor, ktory nic nepouziva' (-not (Test-Path "$sub\$f1"))
  Test-Str 'subor pouzivany inou hrou ostane' (Test-Path "$sub\$f2")
  Remove-Item "$sub\$f1","$sub\$f2" -ErrorAction SilentlyContinue
  Test-Str 'natrvalo zmaze hru zo Zmazanych' ((Sql "echo count(rows('SELECT id FROM stolove_hry WHERE id=$r2'));") -eq '0')
  $null=Send-Str $jA $u @{csrf=$csrf;akcia='zmazat_riadok';cast='komponenty';id_riadku="$k";aj_podriadene='1'}
  [IO.File]::WriteAllText("$s\zmazane.html",(Get-Str $jA $zm),$u8)
}
finally {
  $null=Sql "rows('DELETE FROM stolove_hry WHERE id IN ($r2,$a) AND id_pouzivatelia_vytvoril=190');"
  Stop-Str
}