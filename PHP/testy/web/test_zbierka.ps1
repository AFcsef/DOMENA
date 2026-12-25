. "$PSScriptRoot\web_spolocne.ps1"
Start-Str | Out-Null
function Sql($code){ [IO.File]::WriteAllText("$s\sqlp.php","<?php require '$($b.Replace('\','/'))/SQL/testy/spolocne.php'; $code",$u8); (& $php "$s\sqlp.php") -join "`n" }
$idh=0; $idr=0
try {
  & $php "$s\uklid018.php" spravca | Out-Null; Enter-Spravca
  $hb=New-Heslo; New-Ucet $hb; $null=Confirm-Ucet
  $idr=[int](Sql "echo rows(`"SELECT id FROM pouzivatelia WHERE prihlasovacie_meno='t_test_reg'`")[0]['id'];")
  Test-Str "druhy skusobny ucet ($idr)" ($idr -gt 0)
  $g=Get-Str $jA "$base/stolove_hry/uprava.php"; $csrf=Get-Csrf $g
  $r=Send-Str $jA "$base/stolove_hry/uprava.php" @{csrf=$csrf;akcia='zaklad';auto='1';nazov='t_zbierka_skuska';typ='1';czsk_stav='neoverene'}
  $idh=[int][regex]::Match($r,'"id":(\d+)').Groups[1].Value
  Test-Str "skusobna hra ($idh)" ($idh -gt 0)
  $hra="$base/stolove_hry/hra.php?id=$idh"; $zoz="$base/stolove_hry/index.php"
  $null=Send-Str $jA $hra @{csrf=$csrf;akcia='mam_chcem';mam='1';chcem='0'}
  $null=Sql "rows('INSERT INTO stolove_hry_pouzivatelia (id_stolove_hry,id_pouzivatelia,mam,chcem) VALUES ($idh,$idr,0,1)');"
  $h=Get-Str $jA $hra
  Test-Str 'detail: blok zbierky s Maju aj Chcu' ($h.Contains('sh-zbierka') -and $h.Contains('t_test_reg') -and $h -match 'Maj.{1,2} \(1\)' -and $h -match 'Chc.{1,2} \(1\)')
  $l=Get-Str $jA $zoz
  Test-Str 'filter: obaja ludia, hviezdicka, rezim' ($l.Contains("data-hviezda=`"$idr`"") -and $l.Contains('sh-rezim') -and $l.Contains('data-oblubeny-form'))
  $f=Get-Str $jA "$zoz`?vlastnik[]=$idr&chcem=1"
  Test-Str 'filter: co chce druhy' ($f.Contains('t_zbierka_skuska'))
  $f=Get-Str $jA "$zoz`?vlastnik[]=$idr&mam=1"
  Test-Str 'filter: druhy ju nema' (-not ($f -match "hra\.php\?id=$idh\b"))
  $f=Get-Str $jA "$zoz`?vlastnik[]=$idr&vlastnik[]=190&mam=1&vsetci=0"
  Test-Str 'filter: aspon jeden' ($f -match "hra\.php\?id=$idh\b")
  $f=Get-Str $jA "$zoz`?vlastnik[]=$idr&vlastnik[]=190&mam=1"
  Test-Str 'filter: vsetci (predvolene)' (-not ($f -match "hra\.php\?id=$idh\b"))
  $r=Send-Str $jA $zoz @{csrf=$csrf;akcia='oblubeny';id="$idr";zapnute='1'}
  Test-Str 'pridanie k oblubenym' ($r.Contains('"ok":true'))
  Test-Str 'oblubeny je oznaceny' ((Get-Str $jA $zoz) -match "value=`"$idr`"[^>]*data-oblubeny")
  $r=Send-Str $jA $zoz @{akcia='oblubeny';id="$idr";zapnute='0'}
  Test-Str 'bez CSRF sa nezmeni' ($r.Contains('"ok":false'))
  $r=Send-Str $jA $zoz @{csrf=$csrf;akcia='skupina';nazov='t_partia';clenovia="190,$idr"}
  Test-Str 'ulozenie vyberu ako skupiny' ($r.Contains('"ok":true'))
  $r=Send-Str $jA $zoz @{csrf=$csrf;akcia='skupina';nazov='t_partia';clenovia="190"}
  Test-Str 'rovnaky nazov sa odmietne' ($r.Contains('"ok":false'))
  $ls="$base/stolove_hry/ludia.php"
  $p=Get-Str $jA $ls
  $sk=[int][regex]::Match($p,'data-skupina="(\d+)"').Groups[1].Value
  Test-Str 'stranka Moji ludia: skupina aj oblubeni' ($sk -gt 0 -and $p.Contains('t_partia') -and $p.Contains('t_test_reg'))
  [IO.File]::WriteAllText("$s\zb_det.html",$h,$u8); [IO.File]::WriteAllText("$s\zb_zoz.html",(Get-Str $jA "$zoz`?vlastnik[]=$idr&chcem=1"),$u8)
  [IO.File]::WriteAllText("$s\zb_lud.html",$p,$u8)
  $null=Send-Str $jA $ls @{csrf=$csrf;akcia='uloz';id="$sk";nazov='t_partia2';'clenovia[]'="$idr"}
  Test-Str 'uprava skupiny' ((Sql "echo rows('SELECT CONCAT(nazov,CHAR(58),(SELECT COUNT(*) FROM stolove_hry_skupiny_clenovia c WHERE c.id_stolove_hry_skupiny=s.id)) x FROM stolove_hry_skupiny s WHERE id=$sk')[0]['x'];") -eq 't_partia2:1')
  $pr=Get-Str $jA "$base/profil.php"
  Test-Str 'profil: moje sukromie a odkaz na skupiny' ($pr.Contains('name="akcia" value="sukromie"') -and $pr.Contains('stolove_hry/ludia.php'))
  [IO.File]::WriteAllText("$s\zb_prof.html",$pr,$u8)
  $null=Send-Str $jA "$base/profil.php" @{csrf=$csrf;akcia='sukromie';modul='stolove_hry';zapnute='0'}
  Test-Str 'profil: prepnutie ulozene' ((Sql "echo rows('SELECT zbierka_verejna z FROM stolove_hry_sukromie WHERE id_pouzivatelia=190')[0]['z'];") -eq '0')
  $null=Sql "rows('INSERT INTO stolove_hry_sukromie (id_pouzivatelia,zbierka_verejna) VALUES ($idr,0)');"
  $h=Get-Str $jA $hra
  Test-Str 'skryta zbierka nie je na detaile' (-not $h.Contains('t_test_reg'))
  Test-Str 'skryta zbierka nie je vo filtri' (-not ((Get-Str $jA $zoz).Contains("data-hviezda=`"$idr`"")))
  Test-Str 'skryta zbierka sa neda filtrovat adresou' (-not ((Get-Str $jA "$zoz`?vlastnik[]=$idr&chcem=1") -match "hra\.php\?id=$idh\b"))
  $null=Send-Str $jA $ls @{csrf=$csrf;akcia='zmaz';id="$sk"}
  Test-Str 'zmazanie skupiny' ((Sql "echo count(rows('SELECT id FROM stolove_hry_skupiny WHERE id_pouzivatelia=190'));") -eq '0')
  $v=Get-Str $jC $zoz
  Test-Str 'neprihlaseny nevidi filter vlastnikov' (-not $v.Contains('sh-ludia') -and -not $v.Contains('data-oblubeny-form'))
}
finally {
  $null=Sql "foreach(['DELETE FROM stolove_hry_skupiny WHERE id_pouzivatelia=190','DELETE FROM stolove_hry_oblubeni WHERE id_pouzivatelia=190','DELETE FROM stolove_hry_sukromie WHERE id_pouzivatelia IN (190,$idr)','DELETE FROM stolove_hry_pouzivatelia WHERE id_stolove_hry=$idh','DELETE FROM stolove_hry WHERE id=$idh AND id_pouzivatelia_vytvoril=190'] as `$q) rows(`$q);"
  Stop-Str
}
