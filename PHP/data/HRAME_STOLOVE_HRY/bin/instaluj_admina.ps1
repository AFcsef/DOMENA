# Jednorazova instalacia prveho spravcu. Spusti ju Martin sam v PowerShelli na PC.
# Heslo sa pise skryte (dvakrat), nikam sa neuklada ani nevypisuje; do PHP ide cez stdin, nie cez prikazovy riadok.
# Pouzije lokalnu konfiguraciu s pripojenim na databazu (konfiguracia.lokalna_db.php).

$ErrorActionPreference = 'Stop'
$koren = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
$env:HRAME_KONFIGURACIA = Join-Path $koren 'conf\HRAME_STOLOVE_HRY\konfiguracia.lokalna_db.php'
$php = 'D:\CLAUDE\NASTROJE\php\php.exe'
$skript = Join-Path $PSScriptRoot 'instalacia_admin.php'

Write-Host 'Instalacia prveho spravcu (HRAME_STOLOVE_HRY)'
Write-Host 'Prihlasovacie meno: 3-50 znakov, pismena bez diakritiky, cislice, bodka, podciarkovnik, pomlcka.'
$meno = Read-Host 'Prihlasovacie meno'
$email = Read-Host 'E-mail'
Write-Host 'Heslo: najmenej 15 znakov (odporucam dlhu vetu). Pise sa skryte.'
$h1 = Read-Host 'Heslo' -AsSecureString
$h2 = Read-Host 'Heslo znova' -AsSecureString

function Z-Textu([System.Security.SecureString]$s) {
    $p = [Runtime.InteropServices.Marshal]::SecureStringToGlobalAllocUnicode($s)
    try { return [Runtime.InteropServices.Marshal]::PtrToStringUni($p) }
    finally { [Runtime.InteropServices.Marshal]::ZeroFreeGlobalAllocUnicode($p) }
}

$t1 = Z-Textu $h1
$t2 = Z-Textu $h2
if ($t1 -ne $t2) { Write-Host 'Hesla sa nezhoduju. Nic sa nevytvorilo.'; exit 1 }

$OutputEncoding = New-Object System.Text.UTF8Encoding($false)
$json = @{ meno = $meno; email = $email; heslo = $t1 } | ConvertTo-Json -Compress
$t1 = $null; $t2 = $null
$json | & $php $skript
$kod = $LASTEXITCODE
$json = $null
exit $kod
