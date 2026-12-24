. "$PSScriptRoot\web_spolocne.ps1"
$script:pouzite=@{}
$b='D:\CLAUDE\DOMENA\HRAME_STOLOVE_HRY'
function Get-Kod($t){ while($true){ $k=[int][Math]::Floor(([DateTimeOffset]::UtcNow.ToUnixTimeSeconds())/30); foreach($o in 0,1){ if(($k+$o) -gt [int]$script:pouzite[$t]){ $script:pouzite[$t]=$k+$o; return (& $php "$s\totp_kod.php" $t $o).Trim() } }; Start-Sleep 2 } }
function Get-Sprava($pg){ [regex]::Match($pg,'(?s)class="(?:hlaska|chyba)"[^>]*>(.*?)</p>').Groups[1].Value }
try { Start-Str; & $php "$s\uklid018.php" spravca
$h=(Get-Content "$s\test_heslo.txt" -Raw).Trim(); $taj=(Get-Content "$s\test_2fa_tajomstvo.txt" -Raw).Trim()
$null=Enter-Str $jA 't_test_2fa' $h; $df=Get-Str $jA "$base/dvojfaktor.php"; $null=Send-Str $jA "$base/dvojfaktor.php" @{csrf=(Get-Csrf $df);kod=(Get-Kod $taj)}
$h1=New-Heslo; New-Ucet $h1; $null=Confirm-Ucet
# rola vyzadujuca aplikaciu
$ru="$base/pouzivatelia/rola.php"; $g=Get-Str $jA $ru; $r=Send-Str $jA $ru @{csrf=(Get-Csrf $g);akcia='uloz';kod='t_test_rola3';nazov='Skusobna rola';popis=''}
$idR=[regex]::Match($r,'rola\.php\?id=(\d+)').Groups[1].Value; $g=Get-Str $jA "${ru}?id=$idR"; $ver=[regex]::Match($g,'name="verzia" value="(\d+)"').Groups[1].Value
Test-Str 'rola: vyber druheho overenia' ($g -match 'Povinné overenie' -and $g -match 'Nevyžaduje sa' -and $g -match 'Kód z overovacej aplikácie')
$null=Send-Str $jA "${ru}?id=$idR" @{csrf=(Get-Csrf $g);akcia='overenie';overenie='aplikacia';verzia=$ver;kod2fa=(Get-Kod $taj)}; $g=Get-Str $jA "${ru}?id=$idR"; Test-Str 'rola: ulozene' ($g -match 'Zmeny boli uložené' -and $g -match 'value="aplikacia" selected')
Test-Str 'zoznam roli ukazuje overenie' ((Get-Str $jA "$base/pouzivatelia/role.php") -match 'class="stitok caka">Aplikácia')
$zo=Get-Str $jA "$base/pouzivatelia/zoznam.php"; $idU=[regex]::Match($zo,'(?s)detail\.php\?id=(\d+)"[^>]*>t_test_reg<').Groups[1].Value; $du="$base/pouzivatelia/detail.php?id=$idU"
$g=Get-Str $jA $du; $idP=[regex]::Match($g,'<option value="(\d+)">Používateľ</option>').Groups[1].Value; $idAd=[regex]::Match($g,'<option value="(\d+)">Správca</option>').Groups[1].Value
function Switch-Rola($z,$na,$oz){ $g=Get-Str $jA $du; $k=Get-Kod $taj; $null=Send-Str $jA $du @{csrf=(Get-Csrf $g);akcia='vyber';stara=$z;nova=$na;kod2fa=$k}; $null=Send-Str $jA $du @{csrf=(Get-Csrf $g);akcia='vymen';stara=$z;nova=$na;kod2fa=$k;oznamit=$oz}; Get-Str $jA $du }
$g=Switch-Rola $idP $idR 'ano'; Test-Str 'zvysenie: rola caka, povodna ostava' ($g -match 'Nová rola začne platiť' -and $g -match 'Používateľ <code>' -and $g -match 'Skusobna rola <code>t_test_rola3</code> <span class="drobne">\(Čaká')
Test-Str 'oznamenie hovori o cakani' ((Read-Log) -match 'Oprávnenia roly Skusobna rola začnú platiť')
$g=Switch-Rola $idR $idP 'nie'; Test-Str 'zrusenie cakajucej zmeny' ($g -match 'Rola bola zmenená' -and $g -notmatch '<span class="drobne">\(Čaká')
$null=Switch-Rola $idP $idR 'nie'
# pouzivatel: vyzva a odlozenie
$r=Enter-Str $jB 't_test_reg' $h1; $n="$base/nastavenie_2fa.php"; $g=Get-Str $jB $n
Test-Str 'po prihlaseni vyzva na 2FA s odlozenim' ($r -match 'Location: .*nastavenie_2fa.php' -and $g -match 'Oprávnenia roly Skusobna rola' -and $g -match 'Teraz nie')
$i=Get-Str $jB "$base/index.php"; Test-Str 'odlozenie pusti na uvod' ($i -match 'HTTP/1.1 200' -and $i -match 'profil.php">Moje údaje' -and $i -match 'Oprávnenia roly')
# profil
$pu="$base/profil.php"; $g=(Get-Str $jB $pu)+(Get-Str $jB "$pu`?cast=zabezpecenie"); $c=Get-Csrf (Get-Str $jB $pu); Test-Str 'profil' ($g -match 'HTTP/1.1 200' -and $g -match 'Zapnúť dvojfaktorové' -and $g -match 'value="email"' -and $g -match 'value="heslo"')
$null=Send-Str $jB $pu @{csrf=$c;akcia='meno';zobrazene_meno='Janka <b>Ž</b>'}; $g=Get-Str $jB $pu; Test-Str 'meno ulozene a escapovane' ($g -match 'Zmeny boli uložené' -and $g -match 'Janka &lt;b&gt;Ž')
Test-Str 'dlhe meno' ((Send-Str $jB $pu @{csrf=$c;akcia='meno';zobrazene_meno=('x'*81)}) -match 'najviac 80 znakov')
Test-Str 'bez CSRF 400' ((Send-Str $jB $pu @{csrf='x';akcia='meno';zobrazene_meno='y'}) -match 'HTTP/1.1 400')
Test-Str 'e-mail: zle heslo' ((Send-Str $jB $pu @{csrf=$c;akcia='email';email='t_test_reg2@test.invalid';sucasne='zle'}) -match 'Súčasné heslo nie je správne')
$n0=(Read-Log).Length; $null=Send-Str $jB $pu @{csrf=$c;akcia='email';email='t_test_reg2@test.invalid';sucasne=$h1}; $g=Get-Str $jB $pu; $nove=(Read-Log).Substring($n0)
Test-Str 'e-mail: odkaz na novu, upozornenie na staru' ($g -match 'Poslali sme e-mail na zadanú adresu' -and $nove -match 't_test_reg2@test.invalid' -and $nove -match 'Žiadosť o zmenu e-mailu')
$v=Get-Tok 'overenie.php'; $o=Get-Str $jB "$base/overenie.php?t=$v"; $r=Send-Str $jB "$base/overenie.php" @{csrf=(Get-Csrf $o);akcia='potvrd';t=$v}; $g=Get-Str $jB $pu; Test-Str 'e-mail zmeneny' ($r -match 'Location: .*profil.php' -and $g -match 'riadok-hodnota">t_test_reg2@test.invalid<')
# sprievodca
$k1=Get-Str $jB $n; $k2=Get-Str $jB "${n}?krok=2"; $k3=Get-Str $jB "${n}?krok=3"; $zl=Get-Str $jB "${n}?krok=9"
Test-Str 'sprievodca 1: instalacia a 4 odkazy' ($k1 -match 'Krok 1 z 4' -and $k1 -match 'Google Authenticator \(vydavateľ Google LLC' -and ([regex]::Matches($k1,'href="https://(play\.google\.com|apps\.apple\.com)/[^"]+" target="_blank" rel="noopener noreferrer"').Count -eq 4) -and $k1 -notmatch 'class="kluc"' -and $k1 -notmatch 'name="kod"')
Test-Str 'sprievodca 2: kluc, spat aj dalej' ($k2 -match 'Krok 2 z 4' -and $k2 -match 'class="kluc"' -and $k2 -match 'krok=1">Späť' -and $k2 -match 'krok=3">Ďalej')
$uri=[Net.WebUtility]::HtmlDecode([regex]::Match($k2,'<code>(otpauth://[^<]+)</code>').Groups[1].Value)
$svg=[regex]::Match($k2,'<svg[^>]*>.*?</svg>').Value
$env:QR_URI=$uri; [IO.File]::WriteAllText("$s\qr_svg.php", "<?php require '$($b.Replace('\','/'))/PHP/data/HRAME_STOLOVE_HRY/src/jadro/Sablona.php'; require '$($b.Replace('\','/'))/PHP/data/HRAME_STOLOVE_HRY/src/jadro/QrKod.php'; preg_match('/ d=`"([^`"]+)`"/', Hsh\Jadro\QrKod::svg(getenv('QR_URI'),'x'), `$m); echo `$m[1];")
Test-Str 'sprievodca 2: QR kod zodpoveda adrese uctu' ($uri.StartsWith('otpauth://totp/') -and $svg.Contains(' d="' + (& $php "$s\qr_svg.php") + '"') -and $svg -match 'aria-label="QR kód na pridanie')
Test-Str 'sprievodca 3: kod' ($k3 -match 'Krok 3 z 4' -and $k3 -match 'name="kod"' -and $k3 -notmatch '>Ďalej<')
Test-Str 'sprievodca: neznamy krok = 1' ($zl -match 'Krok 1 z 4')
# zapnutie 2FA dokonci rolu
function Enable-2fa($j){ $g=Get-Str $j "${n}?krok=2"; $script:t2=([regex]::Match($g,'(?s)class="kluc"><code>(.*?)</code>').Groups[1].Value -replace '\s',''); Send-Str $j $n @{csrf=(Get-Csrf $g);kod=(Get-Kod $script:t2)} }
$z=Enable-2fa $jB; Test-Str 'sprievodca 4: kody a potvrdenie' ($z -match 'Krok 4 z 4' -and $z -match 'type="checkbox" required'); $zk=[regex]::Matches($z,'<li><code>([a-z2-7]{5}-[a-z2-7]{5})</code>') | % { $_.Groups[1].Value }; $g=Get-Str $jA $du
Test-Str 'zapnutie 2FA: zalozne kody a dokoncena vymena' ($zk.Count -eq 10 -and $g -notmatch 'Používateľ <code>' -and $g -match 'Skusobna rola <code>' -and $g -notmatch '\(Čaká')
$g=Get-Str $jB "$pu`?cast=zabezpecenie"; Test-Str 'povinne: vypnutie sa neponuka' ($g -match 'Pre vašu rolu je' -and $g -notmatch 'value="vypni2fa"')
Test-Str 'povinne: ani podvrhnute vypnutie neprejde' ((Send-Str $jB $pu @{csrf=(Get-Csrf $g);akcia='vypni2fa';sucasne=$h1;kod=$zk[0]}) -match 'preto sa nedá vypnúť')
$null=Switch-Rola $idR $idP 'nie'; $g=Get-Str $jB "$pu`?cast=zabezpecenie"; $c=Get-Csrf $g; Test-Str 'znizenie: 2FA ostava, da sa vypnut' ($g -match 'value="vypni2fa"')
Test-Str 'vypnutie: zly kod' ((Send-Str $jB $pu @{csrf=$c;akcia='vypni2fa';sucasne=$h1;kod='aaaaa-bbbbb'}) -match 'Kód nie je správny')
$null=Send-Str $jB $pu @{csrf=$c;akcia='vypni2fa';sucasne=$h1;kod=$zk[1]}; $g=Get-Str $jB $pu; Test-Str 'vypnutie zaloznym kodom + e-mail' ($g -match 'overenie je vypnuté' -and (Read-Log) -match 'Dvojfaktorové overenie bolo vypnuté')
# spravca bez 2FA
$null=Switch-Rola $idP $idAd 'nie'; $r=Enter-Str $jC 't_test_reg' $h1; $g=Get-Str $jC $n
Test-Str 'spravca: povinna vyzva bez odlozenia' ($r -match 'Location: .*nastavenie_2fa.php' -and $g -match 'Správca musí mať' -and $g -notmatch 'Teraz nie' -and $g -notmatch 'profil.php"' -and $g -match 'Odhlásiť')
$vs=$true; foreach($x in 'index.php','profil.php','zmena_hesla.php','pouzivatelia/zoznam.php','pouzivatelia/role.php','pouzivatelia/pozvanky.php'){ if((Get-Str $jC "$base/$x") -notmatch 'Location: .*nastavenie_2fa.php'){ $vs=$false; "neblokuje $x" } }; Test-Str 'spravca bez 2FA: ostatne stranky presmeruju' $vs
Test-Str 'spravca: zly kod nepusti' ((Send-Str $jC $n @{csrf=(Get-Csrf $g);kod='000000'}) -match 'Kód nie je správny' -and (Get-Str $jC "$base/index.php") -match 'Location')
$z=Enable-2fa $jC; $i=Get-Str $jC "$base/index.php"; Test-Str 'spravca po zapnuti: prava hned platia' ($z -match 'Záložné kódy|záložné kódy' -and $i -match 'HTTP/1.1 200' -and $i -match 'pouzivatelia/role.php')
$null=Send-Str $jC "$base/odhlasenie.php" @{csrf=(Get-Csrf $i)}; $r=Enter-Str $jC 't_test_reg' $h1; $df=Get-Str $jC "$base/dvojfaktor.php"; $r2=Send-Str $jC "$base/dvojfaktor.php" @{csrf=(Get-Csrf $df);kod=(Get-Kod $script:t2)}; Test-Str 'spravca: dalsie prihlasenie kodom' ($r -match 'Location: .*dvojfaktor.php' -and $r2 -match 'Location: .*index.php')
} catch { "VYNIMKA: $_ $($_.InvocationInfo.ScriptLineNumber)" } finally { Stop-Str }