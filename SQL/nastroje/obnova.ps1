$s=$PSScriptRoot; $b='D:\CLAUDE\DOMENA\HRAME_STOLOVE_HRY'; $php='D:\CLAUDE\NASTROJE\php\php.exe'; $bin='D:\CLAUDE\NASTROJE\mariadb\mariadb-11.4.13-winx64\bin'
$ts=Get-Date -Format 'yyyy-MM-dd_HHmm'; $z="$b\SQL\zalohy\zaloha_${ts}_uplna_skuska_obnovy.sql"
& $php "$s\db.php" zaloha $z
if($LASTEXITCODE -ne 0){ 'ZALOHA ZLYHALA'; exit 1 }
$dir=Get-ChildItem 'Z:\' -Directory -Filter 'Z*lohy' | Select-Object -First 1
$projekt=Join-Path $dir.FullName "DOMENA\Zaloha_KOD_AI\HRAME_STOLOVE_HRY_$ts"
robocopy $b $projekt /E /XD .git zalohy /XF konfiguracia.php /NFL /NDL /NJH /NJS | Out-Null
New-Item -ItemType Directory -Force (Join-Path $projekt 'SQL_DB') | Out-Null
$kopia=Join-Path $projekt "SQL_DB\$(Split-Path $z -Leaf)"
Copy-Item $z (Join-Path $dir.FullName 'DOMENA\SQL_DB\')
"priecinok zalohy: $projekt"
Copy-Item $z $kopia; "kopia v zalohach: " + (Test-Path -LiteralPath $kopia)
$port=33307
if(Get-NetTCPConnection -LocalPort $port -State Listen -ErrorAction SilentlyContinue){ 'port obsadeny'; exit 1 }
$data="$s\obnova_data"
$bajty=New-Object byte[] 24; [Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($bajty); $heslo=[Convert]::ToBase64String($bajty) -replace '[^A-Za-z0-9]','x'
& "$bin\mariadb-install-db.exe" "--datadir=$data" "--password=$heslo" | Select-Object -Last 1
$srv=Start-Process "$bin\mariadbd.exe" -ArgumentList "--datadir=`"$data`"","--port=$port",'--bind-address=127.0.0.1','--console' -PassThru -WindowStyle Hidden -RedirectStandardError "$s\obnova_server.log"
$env:MYSQL_PWD=$heslo; $env:TEST_PORT="$port"
try {
    $ok=$false
    foreach($i in 1..30){ Start-Sleep 1; & "$bin\mariadb-admin.exe" -h 127.0.0.1 -P $port -u root ping 2>$null | Out-Null; if($LASTEXITCODE -eq 0){ $ok=$true; break } }
    if(-not $ok){ 'server nenabehol'; Get-Content "$s\obnova_server.log" -Tail 8; exit 1 }
    "server bezi, verzia: " + (& "$bin\mariadb.exe" -h 127.0.0.1 -P $port -u root -N -e 'SELECT VERSION()')
    & "$bin\mariadb.exe" -h 127.0.0.1 -P $port -u root -e 'CREATE DATABASE obnova CHARACTER SET utf8mb4'
    # obnova z kopie v priecinku zaloh
    $cmd="`"$bin\mariadb.exe`" -h 127.0.0.1 -P $port -u root --default-character-set=utf8mb4 --binary-mode --comments obnova < `"$kopia`""
    $t=Measure-Command { $script:vystup = cmd /c "$cmd 2>&1"; $script:kod=$LASTEXITCODE }
    "obnova: navratovy kod $kod, sekundy " + [math]::Round($t.TotalSeconds,1); $vystup | Select-Object -First 5
    if($kod -ne 0){ exit 1 }
    # vlastnik procedur (DEFINER) z hostingu na skusobnom serveri neexistuje, vytvori sa docasne
    $def=& "$bin\mariadb.exe" -h 127.0.0.1 -P $port -u root -N -e "SELECT DISTINCT DEFINER FROM information_schema.ROUTINES WHERE ROUTINE_SCHEMA='obnova' UNION SELECT DISTINCT DEFINER FROM information_schema.TRIGGERS WHERE TRIGGER_SCHEMA='obnova'"
    foreach($d in $def){ $i=$d.LastIndexOf('@'); $u=$d.Substring(0,$i); $h=$d.Substring($i+1); & "$bin\mariadb.exe" -h 127.0.0.1 -P $port -u root -e "CREATE USER IF NOT EXISTS '$u'@'$h'; GRANT ALL ON obnova.* TO '$u'@'$h'" }
    "vlastnikov procedur doplnenych: " + @($def).Count
    & $php "$s\obnova_porovnaj.php"
    "porovnanie: navratovy kod $LASTEXITCODE"
    # skusky webu nad obnovenou kopiou: docasna kopia kodu, ktora cita docasny .env smerujuci na skusobny server
    $tmp="$env:TEMP\hsh_obnova_testy"
    if(Test-Path $tmp){ Remove-Item -LiteralPath $tmp -Recurse -Force }
    robocopy "$b\PHP" "$tmp\PHP" /E /NFL /NDL /NJH /NJS | Out-Null; robocopy "$b\SQL" "$tmp\SQL" /E /XD zalohy /NFL /NDL /NJH /NJS | Out-Null; robocopy "$b\MD" "$tmp\MD" /E /NFL /NDL /NJH /NJS | Out-Null
    $envT="$tmp\skusobny.env"; [IO.File]::WriteAllText($envT,"DB_HOST=127.0.0.1`nDB_PORT=$port`nDB_NAME=obnova`nDB_USER=root`nDB_PASSWORD=$heslo`n")
    $cesta=$envT -replace '\\','/'
    $vzor='D:[\\/]+\.env[\\/]+\.env'
    foreach($p in Get-ChildItem $tmp -Recurse -Filter *.php){ $k=[IO.File]::ReadAllText($p.FullName); if($k -match $vzor){ [IO.File]::WriteAllText($p.FullName,($k -replace $vzor,$cesta)) } }
    $zvysok=@(Get-ChildItem $tmp -Recurse -Filter *.php | Select-String -Pattern $vzor).Count
    if($zvysok -gt 0){ "skusky NESPUSTENE: $zvysok odkazov na ostre pripojenie ostalo" }
    else {
        $env:HRAME_KONFIGURACIA="$tmp\PHP\conf\HRAME_STOLOVE_HRY\konfiguracia.lokalna_db.php"
        $zlyhali=0; $spolu=0
        foreach($x in (Get-ChildItem "$tmp\SQL\testy","$tmp\PHP\testy" -Filter 'test_*.php')){ $r=(& $php $x.FullName | Out-String).Trim() -split "`n"; $kod=$LASTEXITCODE; $spolu++; if($kod -ne 0 -or ($r -cmatch '^\s*(CHYBA|VYNIMKA)')){ $zlyhali++; $r -cmatch '^\s*(CHYBA|VYNIMKA)|Fatal' | Select-Object -First 4 }; "$($x.Name): $($r[-1].Trim())" }
        "skusky nad obnovenou kopiou: suborov $spolu, s chybou $zlyhali"
    }
    Remove-Item -LiteralPath $tmp -Recurse -Force
    "docasna kopia kodu zmazana: " + (-not (Test-Path $tmp))
}
finally {
    & "$bin\mariadb-admin.exe" -h 127.0.0.1 -P $port -u root shutdown 2>$null
    if(-not $srv.WaitForExit(30000)){ Stop-Process -Id $srv.Id -Force }
    $env:MYSQL_PWD=$null
    Start-Sleep 1
    Remove-Item -LiteralPath $data -Recurse -Force
    "skusobny server vypnuty, kopia dat zmazana: " + (-not (Test-Path $data))
}
