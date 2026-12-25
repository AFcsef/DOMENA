. "$PSScriptRoot\web_spolocne.ps1"
Start-Str | Out-Null
function Sql($code){ [IO.File]::WriteAllText("$s\sqlp.php","<?php require '$($b.Replace('\','/'))/SQL/testy/spolocne.php'; $code",$u8); (& $php "$s\sqlp.php") -join "`n" }
function Val($q){ Sql "`$x=rows(`"$q`"); echo `$x ? array_values(`$x[0])[0] : '';" }
$h0=0;$idr=0
try {
  & $php "$s\uklid018.php" spravca | Out-Null; Enter-Spravca
  $hb=New-Heslo; New-Ucet $hb; $null=Confirm-Ucet
  $idr=[int](Val "SELECT id FROM pouzivatelia WHERE prihlasovacie_meno='t_test_reg'")
  $null=Sql "rows(`"INSERT INTO pouzivatelia_prava (id_pouzivatelia,id_prava,povolene) SELECT $idr, id, 1 FROM prava WHERE kod IN ('stolove_hry.zobrazit','stolove_hry.navrhnut')`");"
  $null=Enter-Str $jC 't_test_reg' $hb
  # zverejnena hra spravcu s komponentom a sekciou
  $up="$base/stolove_hry/uprava.php"
  $cA=Get-Csrf (Get-Str $jA $up)
  $h0=[int][regex]::Match((Send-Str $jA $up @{csrf=$cA;akcia='zaklad';auto='1';nazov='t_edit_hra';typ='1';czsk_stav='neoverene';popis='povodny popis'}),'"id":(\d+)').Groups[1].Value
  Test-Str "hra ($h0)" ($h0 -gt 0)
  $null=Send-Str $jA "$up`?id=$h0" @{csrf=$cA;akcia='komponent';cast='komponenty';druh='polozka';nazov='t_kocka';pocet='2'}
  $null=Send-Str $jA "$up`?id=$h0" @{csrf=$cA;akcia='sekcia';cast='sekcie';nadpis='t_sekcia';uvod='uvod';stlpce='1'}
  $null=Send-Str $jA "$base/stolove_hry/hra.php?id=$h0" @{csrf=$cA;akcia='stav';stav='2'}
  Test-Str 'hra je zverejnena' ((Val "SELECT stav FROM stolove_hry WHERE id=$h0") -eq '2')
  $sub="$b\PHP\data\HRAME_STOLOVE_HRY\subory\stolove_hry"; $fn=('b'*60)+'0003.pdf'; [IO.File]::WriteAllText("$sub\$fn",'%PDF-test')
  $null=Sql "rows(`"INSERT INTO stolove_hry_prilohy (id_stolove_hry,druh,nazov,cesta,ulozisko) VALUES ($h0,'subor','t_priloha','/HRAME_STOLOVE_HRY/stolove_hry/subor.php?s=$fn','server')`");"
  # bezny navrhovatel: kopia
  $hu="$base/stolove_hry/hra.php?id=$h0"
  $pg=Get-Str $jC $hu; $cC=Get-Csrf $pg
  [IO.File]::WriteAllText("$s\ed_dbg.html",$pg,$u8)
  Test-Str 'pouzivatel vidi tlacidlo Upravit' ($pg.Contains('value="navrhnut_upravu"'))
  $r=Send-Str $jC $hu @{csrf=$cC;akcia='navrhnut_upravu'}
  $k=[int][regex]::Match($r,'uprava\.php\?id=(\d+)').Groups[1].Value
  Test-Str "vznikla pracovna kopia ($k)" ($k -gt 0 -and $k -ne $h0 -and (Val "SELECT id_stolove_hry_povodna FROM stolove_hry WHERE id=$k") -eq "$h0")
  Test-Str 'kopia ma komponent aj sekciu' ((Val "SELECT COUNT(*) FROM stolove_hry_komponenty WHERE id_stolove_hry=$k") -eq '1' -and (Val "SELECT COUNT(*) FROM stolove_hry_sekcie WHERE id_stolove_hry=$k") -eq '1')
  Test-Str 'druhe kliknutie vrati tu istu kopiu' ((Send-Str $jC $hu @{csrf=$cC;akcia='navrhnut_upravu'}).Contains("uprava.php?id=$k"))
  $ku="$up`?id=$k"
  $v=Val "SELECT verzia FROM stolove_hry WHERE id=$k"
  $null=Send-Str $jC $ku @{csrf=$cC;akcia='zaklad';auto='1';verzia=$v;nazov='t_edit_hra';typ='1';czsk_stav='neoverene';popis='novy popis'}
  $null=Send-Str $jC $ku @{csrf=$cC;akcia='komponent';cast='komponenty';druh='polozka';nazov='t_figurka';pocet='5'}
  $pk=Val "SELECT id FROM stolove_hry_prilohy WHERE id_stolove_hry=$k"
  $null=Send-Str $jC $ku @{csrf=$cC;akcia='zmazat_riadok';cast='prilohy';id_riadku=$pk}
  Test-Str 'zmazanie prilohy v kopii necha subor, hra ho stale pouziva' ($pk -ne '' -and (Val "SELECT COUNT(*) FROM stolove_hry_prilohy WHERE id=$pk") -eq '0' -and (Test-Path "$sub\$fn"))
  $e=Get-Str $jC $ku
  Test-Str 'editor: rezim uprav a zmenene bloky' ($e.Contains('sh-uprav-hlava') -and $e.Contains('sh-upravene') -and $e.Contains('value="odoslat"'))
  Test-Str 'zverejnena hra ostala povodna' ((Val "SELECT popis FROM stolove_hry WHERE id=$h0") -eq 'povodny popis')
  Test-Str 'kopiu cudzi nevidi v zozname' (-not (Get-Str $jA "$base/stolove_hry/index.php?hladaj=t_edit").Contains("hra.php?id=$k`""))
  [IO.File]::WriteAllText("$s\ed_editor.html",$e,$u8)
  $null=Send-Str $jC $ku @{csrf=$cC;akcia='odoslat';poznamka='prvy navrh'}
  Test-Str 'odoslana na schvalenie' ((Val "SELECT stav FROM stolove_hry WHERE id=$k") -eq '1')
  $zc="$base/stolove_hry/ziadosti.php?cast=cakajuce&id=$k"
  $w=Get-Str $jC $zc
  [IO.File]::WriteAllText("$s\ed_cakaj.html",$w,$u8)
  Test-Str 'autor: cakajuce so stiahnutim' ($w.Contains('value="stiahnut"'))
  $null=Send-Str $jC $zc @{csrf=$cC;akcia='stiahnut'}
  Test-Str 'stiahnutie vrati medzi rozpracovane' ((Val "SELECT stav FROM stolove_hry WHERE id=$k") -eq '0')
  $null=Send-Str $jC $ku @{csrf=$cC;akcia='odoslat';poznamka='druhy pokus'}
  $zs="$base/stolove_hry/ziadosti.php?cast=schvalit&id=$k"
  $q=Get-Str $jA $zs
  Test-Str 'schvalovatel: porovnanie a upozornenie pri mene' ($q.Contains('sh-porovnanie') -and $q.Contains('povodny popis') -and $q.Contains('novy popis') -and $q.Contains('class="odznak"'))
  [IO.File]::WriteAllText("$s\ed_schvalit.html",$q,$u8)
  Test-Str 'bez prava sa schvalenie neotvori' ((Get-Str $jC $zs) -notmatch 'value="schvalit"')
  $v=Val "SELECT verzia FROM stolove_hry WHERE id=$k"
  $null=Send-Str $jA $zs @{csrf=$cA;akcia='vratit';verzia=$v;poznamka=''}
  Test-Str 'vratenie bez dovodu neprejde' ((Val "SELECT stav FROM stolove_hry WHERE id=$k") -eq '1')
  $null=Send-Str $jA $zs @{csrf=$cA;akcia='vratit';verzia=$v;poznamka='dopln zdroj';email='1'}
  Test-Str 'vratenie s dovodom' ((Val "SELECT stav FROM stolove_hry WHERE id=$k") -eq '0')
  Test-Str 'e-mail o vrateni je v logu' ((Read-Log).Contains('dopln zdroj'))
  Test-Str 'autor vidi upozornenie o vrateni' ((Get-Str $jC "$base/stolove_hry/index.php").Contains('u-vratene'))
  $null=Send-Str $jC $ku @{csrf=$cC;akcia='odoslat';poznamka='doplnene'}
  $null=Send-Str $jA $zs @{csrf=$cA;akcia='schvalit';verzia=$v}
  Test-Str 'rozhodnutie o starej verzii sa odmietne' ((Val "SELECT stav FROM stolove_hry WHERE id=$k") -eq '1')
  # sucasna zmena zverejnenej hry
  $vo=Val "SELECT verzia FROM stolove_hry WHERE id=$h0"
  $null=Send-Str $jA "$up`?id=$h0" @{csrf=$cA;akcia='zaklad';auto='1';verzia=$vo;nazov='t_edit_hra';typ='1';czsk_stav='neoverene';popis='povodny popis';minuty_od='30'}
  $v=Val "SELECT verzia FROM stolove_hry WHERE id=$k"
  $o=Send-Str $jA $zs @{csrf=$cA;akcia='schvalit';verzia=$v}
  Test-Str 'subeh: bez suhlasu sa neschvali' ((Val "SELECT stav FROM stolove_hry WHERE id=$k") -eq '1' -and $o.Contains('name="aj_subeh"'))
  $null=Send-Str $jA $zs @{csrf=$cA;akcia='schvalit';verzia=$v;aj_subeh='1'}
  Test-Str 'schvalenie prenieslo zmeny do hry' ((Val "SELECT popis FROM stolove_hry WHERE id=$h0") -eq 'novy popis' -and (Val "SELECT COUNT(*) FROM stolove_hry_komponenty WHERE id_stolove_hry=$h0 AND zmazane IS NULL") -eq '2' -and (Val "SELECT COUNT(*) FROM stolove_hry_sekcie WHERE id_stolove_hry=$h0") -eq '1')
  Test-Str 'schvalenie zmaze subor, ktory uz nic nepouziva' (-not (Test-Path "$sub\$fn"))
  Test-Str 'pracovna kopia zanikla' ((Val "SELECT COUNT(*) FROM stolove_hry WHERE id=$k") -eq '0')
  Test-Str 'historia verzii na stranke hry' ((Get-Str $jA $hu) -match 'novy popis' -and (Val "SELECT COUNT(*) FROM stolove_hry_verzie WHERE id_stolove_hry=$h0") -eq '2')
  [IO.File]::WriteAllText("$s\ed_hra.html",(Get-Str $jA $hu),$u8)
  [IO.File]::WriteAllText("$s\ed_upoz.html",(Get-Str $jC "$base/stolove_hry/index.php"),$u8)
  Test-Str 'autor vidi upozornenie o schvaleni' ((Get-Str $jC "$base/stolove_hry/index.php").Contains('u-schvalene'))
  $null=Get-Str $jC $hu
  Test-Str 'po otvoreni hry upozornenie zmizne' (-not (Get-Str $jC "$base/stolove_hry/index.php").Contains('u-schvalene'))
  # zrusenie vlastnych zmien
  $k2=[int][regex]::Match((Send-Str $jC $hu @{csrf=$cC;akcia='navrhnut_upravu'}),'uprava\.php\?id=(\d+)').Groups[1].Value
  $null=Send-Str $jC "$up`?id=$k2" @{csrf=$cC;akcia='zrusit_zmeny'}
  Test-Str 'zrusenie zmien zahodi len kopiu' ($k2 -gt 0 -and (Val "SELECT COUNT(*) FROM stolove_hry WHERE id=$k2") -eq '0' -and (Val "SELECT COUNT(*) FROM stolove_hry WHERE id=$h0") -eq '1')
  Test-Str 'upravy hier: zoznam s ceruzkou' ((Get-Str $jA "$base/stolove_hry/ziadosti.php?cast=upravy").Contains("uprava.php?id=$h0"))
}
catch { Test-Str "vynimka: $($_.Exception.Message)" $false }
finally {
  $null=Sql "rows('DELETE FROM stolove_hry WHERE id_stolove_hry_povodna=$h0'); rows('DELETE FROM stolove_hry WHERE id=$h0 AND id_pouzivatelia_vytvoril=190'); rows('DELETE FROM pouzivatelia_prava WHERE id_pouzivatelia=$idr');"
  Stop-Str
}