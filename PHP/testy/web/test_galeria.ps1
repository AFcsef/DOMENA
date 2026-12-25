. "$PSScriptRoot\web_spolocne.ps1"
Start-Str | Out-Null
function Sql($code){ [IO.File]::WriteAllText("$s\sqlp.php","<?php require '$($b.Replace('\','/'))/SQL/testy/spolocne.php'; $code",$u8); (& $php "$s\sqlp.php") -join "`n" }
try {
  & $php "$s\uklid018.php" spravca | Out-Null; Enter-Spravca
  $g=Get-Str $jA "$base/stolove_hry/uprava.php"; $csrf=Get-Csrf $g
  $r=Send-Str $jA "$base/stolove_hry/uprava.php" @{csrf=$csrf;akcia='zaklad';auto='1';nazov='t_galeria_skuska';typ='1';czsk_stav='neoverene'}
  $idh=[int][regex]::Match($r,'"id":(\d+)').Groups[1].Value
  Test-Str "skusobna hra vytvorena ($idh)" ($idh -gt 0)
  $u="$base/stolove_hry/uprava.php?id=$idh"
  foreach($i in 1..5){ $o=& curl.exe -s -c $jA -b $jA -F "csrf=$csrf" -F akcia=obrazky_pridat -F cast=obrazky -F auto=1 -F "subory[]=@$s\obr$i.png" $u | Out-String }
  Test-Str 'nahratie obrazkov po jednom' ($o -match '"ok":true')
  $ids=Sql "echo implode(',', array_column(rows('SELECT id FROM stolove_hry_prilohy WHERE id_stolove_hry=$idh ORDER BY poradie'),'id'));"
  Test-Str 'ulozenych 5' (@($ids -split ',').Count -eq 5)
  $o=& curl.exe -s -i -c $jA -b $jA -F "csrf=$csrf" -F akcia=obrazky_pridat -F cast=obrazky -F "subory[]=@$s\obr1.png" -F "subory[]=@$s\mk_obr.php" $u | Out-String
  Test-Str 'subor, ktory nie je obrazok, sa odmietne' ($o -match 'sh-chyba|class="chyba"')
  $ids=Sql "echo implode(',', array_column(rows('SELECT id FROM stolove_hry_prilohy WHERE id_stolove_hry=$idh ORDER BY poradie'),'id'));"
  $a=$ids -split ','; $novy=(@($a[2])+@($a | ? { $_ -ne $a[2] })) -join ','
  $r=Send-Str $jA $u @{csrf=$csrf;akcia='obrazky_poradie';cast='obrazky';poradie=$novy}
  $po=Sql "echo implode(',', array_column(rows('SELECT CONCAT(id,CHAR(58),hlavny) x FROM stolove_hry_prilohy WHERE id_stolove_hry=$idh ORDER BY poradie'),'x'));"
  Test-Str 'nove poradie a titulny' ($po.StartsWith("$($a[2]):1,") -and ($po -replace ':\d','') -eq $novy)
  $r=Send-Str $jA $u @{csrf=$csrf;akcia='zmazat_riadok';cast='prilohy';spat='obrazky';id_riadku=$a[0]}
  Test-Str 'zmazanie vrati do spravy obrazkov' ($r -match 'cast=obrazky')
  $c=Sql "echo rows('SELECT cesta FROM stolove_hry_prilohy WHERE id=$($a[1])')[0]['cesta'];"; $nz=$c -replace '^.*s=',''; $sub="$b\PHP\data\HRAME_STOLOVE_HRY\subory\stolove_hry"; $bol=Test-Path "$sub\$nz"
  $null=Send-Str $jA $u @{csrf=$csrf;akcia='zmazat_riadok';cast='prilohy';id_riadku=$a[1]}
  Test-Str 'jednotlivo zmazany obrazok zmizne aj z disku' ($bol -and -not (Test-Path "$sub\$nz"))
  $e=Get-Str $jA $u
  Test-Str 'editor ma spravu obrazkov' ($e.Contains('data-poradie-obrazkov') -and $e.Contains('data-pridat-obrazky'))
  $h=Get-Str $jA "$base/stolove_hry/hra.php?id=$idh"
  Test-Str 'detail ma galeriu bez nadpisu a ceruzky' ($h.Contains('data-galeria') -and -not $h.Contains('cast=obrazky'))
  $v=[regex]::Match($h,'href="(/HRAME_STOLOVE_HRY/stolove_hry/subor\.php\?s=[^"]+v=1)"').Groups[1].Value -replace '&amp;','&'
  Test-Str 'obrazok v plnej velkosti' ((Get-Str $jA "http://127.0.0.1:8082$v") -match 'HTTP/\S+ 200')
  [IO.File]::WriteAllText("$s\gal_det.html",$h,$u8); [IO.File]::WriteAllText("$s\gal_ed.html",$e,$u8)
  $h=Get-Str $jA "$base/stolove_hry/hra.php?id=$idh"; $c2=Get-Csrf $h
  $null=Send-Str $jA "$base/stolove_hry/hra.php?id=$idh" @{csrf=$c2;akcia='mam_chcem';mam='1';chcem='0'}
  $r=Send-Str $jA "$base/stolove_hry/hra.php?id=$idh" @{csrf=$c2;akcia='mam_chcem';mam='1';chcem='1'}
  Test-Str 'obe volby naraz sa neulozia' ((Sql "echo z('SELECT CONCAT(mam,chcem) FROM stolove_hry_pouzivatelia WHERE id_stolove_hry=$idh');") -eq '10')
  $h=Get-Str $jA "$base/stolove_hry/hra.php?id=$idh"
  Test-Str 'prepnutie na Chcem vypne Mam' ($h -match 'name="mam" value="0">\s*<input type="hidden" name="chcem" value="1"')
  # obrazky stranok pre kontrolu vzhladu
  $n=Sql "echo implode(' ', array_column(rows('SELECT cesta FROM stolove_hry_prilohy WHERE id_stolove_hry=$idh'),'cesta'));"
  $n | Set-Content "$s\gal_cesty.txt"
  foreach($x in [regex]::Matches("$n",'s=([0-9a-f]{64})\.png')){ $k=$x.Groups[1].Value; Copy-Item "$d\subory\stolove_hry\nahlady\$k.webp" "$s\$k.webp" -Force }
} finally {
  if($idh){ Sql "rows('DELETE FROM stolove_hry WHERE id=$idh AND id_pouzivatelia_vytvoril=190');" | Out-Null }
  # subory, ktore vznikli len pre tuto skusku
  foreach($i in 1..5){ $k=(Get-FileHash "$s\obr$i.png" -Algorithm SHA256).Hash.ToLower(); Remove-Item "$d\subory\stolove_hry\$k.png","$d\subory\stolove_hry\nahlady\$k.webp" -ErrorAction SilentlyContinue }
  Stop-Str
}
