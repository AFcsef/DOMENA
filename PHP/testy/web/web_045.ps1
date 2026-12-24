. 'C:\Users\AFcse\AppData\Local\Temp\claude\s\444798418061\scratchpad\web_spolocne.ps1'
$pub="$b\PHP\public_html\HRAME_STOLOVE_HRY"
$tx="$base/texty/index.php"; $zz="$base/pouzivatelia/zoznam.php"; $pz="$base/pouzivatelia/pozvanky.php"; $rl="$base/pouzivatelia/role.php"
function Save-Str($n,$pg){ $css=[IO.File]::ReadAllText("$pub\assets\css\styl.css",$u8); $h=$pg.Substring($pg.IndexOf('<!DOCTYPE')) -replace '<link rel="stylesheet"[^>]*>',"<style>$($css.Replace('$','$$'))</style>" -replace '<script[^>]*></script>',''; [IO.File]::WriteAllText("$s\d_$n.html",$h,$u8) }
function Get-Rozsah($g){ [regex]::Match($g,'class="str-rozsah">([^<]+)<').Groups[1].Value }
function Set-Pocet($url,$csrf,$p){ Send-Str $jA $url @{csrf=$csrf;akcia='na_stranu';pocet=$p} }
try { Start-Str; & $php "$s\uklid018.php" spravca; Enter-Spravca
$g=Get-Str $jA $tx; $c=Get-Csrf $g
$null=Set-Pocet $tx $c 20
$g=Get-Str $jA $tx; Save-Str 'str_texty' $g
$vsetkych=[int][regex]::Match((Get-Rozsah $g),'z (\d+)').Groups[1].Value; $posl=[math]::Floor(($vsetkych-1)/20)+1; $od=($posl-1)*20+1
Test-Str 'texty: 20 na stranu, rozsah 1-20 zo vsetkych' ((Get-Rozsah $g) -match '1.20 z ' -and $vsetkych -gt 400 -and ([regex]::Matches($g,'class="riadok text-riadok')).Count -eq 20)
Test-Str 'texty: cisla stran, ponuka 10/20/50/100 a vlastny pocet' ($g -match 'str-cisla' -and $g -match 'value="10"' -and $g -match 'value="100"' -and $g -match 'type="number" name="pocet" min="1" max="200"')
Test-Str 'texty: viacriadkove pole namiesto jednoriadkoveho' ($g -match '<textarea name="hodnota"' -and $g -notmatch '<input type="text" name="hodnota"')
Test-Str 'texty: nazov modulu bez slova Modul, kym je len zaklad' ($g -notmatch 'Modul: ')
$g=Get-Str $jA "$tx`?s=$posl"; Test-Str 'texty: posledna strana, Dalsia neaktivna' ((Get-Rozsah $g) -match "$od.$vsetkych z $vsetkych" -and $g -match 'str-krok neaktivna')
$r=Get-Str $jA "$tx`?s=999"; Test-Str 'texty: strana za koncom vedie na prvu' ($r -match ' 303 ' -and $r -match 'Location: /HRAME_STOLOVE_HRY/texty/index.php\s')
$r=Set-Pocet "$tx`?k=vzhlad" $c 10; Test-Str 'zmena poctu zachova filter' ($r -match ' 303 ' -and $r -match 'Location: /HRAME_STOLOVE_HRY/texty/index.php\?k=vzhlad')
$g=Get-Str $jA "$tx`?k=vzhlad&s=2"; Test-Str 'filter a 10 na stranu: 11-20 z 47' ((Get-Rozsah $g) -match '11.20 z \d+')
$null=Set-Pocet $tx $c 75; $g=Get-Str $jA $tx; Test-Str 'vlastny pocet 75' ((Get-Rozsah $g) -match "1.75 z $vsetkych")
$null=Set-Pocet $tx $c 200; $g=Get-Str $jA $tx; Test-Str 'najviac 200' ((Get-Rozsah $g) -match "1.200 z $vsetkych")
foreach($zle in '201','0','-5','abc','1e2','99999','20;DROP'){ $null=Set-Pocet $tx $c $zle; $g=Get-Str $jA $tx; Test-Str "neplatny pocet '$zle' sa neulozi a ukaze hlasku" ((Get-Rozsah $g) -match "1.200 z $vsetkych" -and $g -match 'Zadajte po') }
$null=Set-Pocet $tx 'zly-token' 10; $g=Get-Str $jA $tx; Test-Str 'bez platneho CSRF sa pocet nezmeni' ((Get-Rozsah $g) -match "1.200 z $vsetkych")
$g=Get-Str $jA $zz; Test-Str 'volba plati aj v zozname pouzivatelov (kratky zoznam: bez listy)' ($g -match ' 200 OK' -and $g -notmatch 'class="str-strany"')
$null=Set-Pocet $tx $c 20

# zoznam roli
$g=Get-Str $jA $rl; Save-Str 'str_role' $g
Test-Str 'roly: ikonka stitu s bublinou, maska a ceruzka v jednom riadku' ($g -match 'class="ikonka stit"[^>]*data-vysvetlenie' -and $g -match 'class="maska"' -and $g -match 'class="ceruzka')
Test-Str 'roly: stitky namiesto ano/nie, kod roly skryty' ($g -match 'class="stitok zeleny"' -and $g -match 'class="stitok caka"' -and $g -notmatch '<code>')
Test-Str 'roly: popis je viacriadkove pole' ($g -match '<textarea name="popis"')
$g=Get-Str $jA "$rl`?strana=-3"; Test-Str 'roly: nezmyselna strana neskodi' ($g -match ' 200 OK' -and $g -match 'class="ikonka stit"')

# pozvanky: dvojite odoslanie toho isteho formulara
$g=Get-Str $jA $pz; $c=Get-Csrf $g; $mail='t_test_reg@test.invalid'
$r1=Send-Str $jA $pz @{csrf=$c;akcia='vytvor';email=$mail;meno='';uvod='Test'}; $r2=Send-Str $jA $pz @{csrf=$c;akcia='vytvor';email=$mail;meno='';uvod='Test'}
Test-Str 'dvojite odoslanie pozvanky neskonci chybou servera' ($r1 -match ' 303 ' -and $r2 -notmatch ' 500 ')

# nahodne preklikavanie a nestandardne vstupy: ziadna chyba servera, rovnaky vzhlad vsade
$stranky='index.php','nastavenie.php','profil.php','profil.php?cast=zabezpecenie','profil.php?cast=vzhlad','profil.php?cast=opravnenia','pouzivatelia/zoznam.php','pouzivatelia/pozvanky.php','pouzivatelia/role.php','pouzivatelia/detail.php?id=190','pouzivatelia/rola.php','pouzivatelia/rola.php?id=6','pouzivatelia/rola_prava.php?id=6','texty/index.php','texty/index.php?t=email','vzhlad.php','nastavenia.php'
$odkazy=@(); foreach($p in $stranky){ $g=Get-Str $jA "$base/$p"; if($g -match ' 200 OK'){ $odkazy+=$p } }
$vzory='strana=-1','strana=abc','strana=999999999999','strana[]=1','s[]=1','hladaj[]=x','hladaj=%27%22%3Cscript%3E','aktivny=7','id=abc','id=-1','id=99999999','id[]=1','cast=../..','k=%00','t=zly','q=%F0%28','z[]=1','akcia=na_stranu&pocet=5'
$rnd=New-Object Random 41; $chyby=@(); $vzhlady=@{}; $pocet=0
for($i=0;$i -lt 150;$i++){
  $p=$odkazy[$rnd.Next($odkazy.Count)]; if($rnd.Next(2)){ $p += $(if($p.Contains('?')){'&'}else{'?'}) + $vzory[$rnd.Next($vzory.Count)] }
  $g=& curl.exe -s -g -i -c $jA -b $jA "$base/$p" | Out-String; $pocet++
  if($g -match '^HTTP/1\.1 5' -or $g -match '(Fatal error|Warning|Notice|Deprecated)</b>|Stack trace|<script>[^<]*%|<script>"' -or $g.Contains('''"<script>')){ $chyby+=$p }
  if($g -match '<html[^>]*>'){ $h=$Matches[0]; if($g -match '^HTTP/1\.1 200'){ $vzhlady[$h]=1 } }
}
Test-Str "nahodne preklikavanie ($pocet poziadaviek): ziadna chyba servera ani neosetreny vstup" ($chyby.Count -eq 0)
if($chyby.Count){ $chyby | Select-Object -Unique -First 8 }
Test-Str 'vzhlad (tema) je na vsetkych strankach rovnaky' ($vzhlady.Count -eq 1)
if($vzhlady.Count -ne 1){ $vzhlady.Keys }
$o=Get-Str $jA "$base/index.php"; Test-Str 'po preklikavani ostava prihlaseny' ($o -match ' 200 OK' -and $o -match 'odhlasenie')
} catch { "VYNIMKA: $($_.Exception.Message)" } finally { Stop-Str }
