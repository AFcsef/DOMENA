# Vizualna kontrola: zmeria ulozene stranky (d_*.html z web_dizajn.ps1) v headless Edge na viacerych sirkach,
# s otvorenym menu a s dlhymi textami. Hlasi vodorovne posuvanie stranky, presah mimo bloku a orezany obsah.
# Pouzitie: meranie_vzhladu.ps1 -Priecinok <kde su d_*.html>
param([string]$Priecinok = $PSScriptRoot, [int[]]$Sirky = @(320, 390, 768, 1024, 1366))
$u8 = New-Object Text.UTF8Encoding $false
$edge = 'C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe'
$css = [IO.File]::ReadAllText('D:\CLAUDE\DOMENA\HRAME_STOLOVE_HRY\PHP\public_html\HRAME_STOLOVE_HRY\assets\css\styl.css', $u8)
$js = @'
<script>
window.addEventListener('load', function () {
  var h = location.hash, nalez = [];
  if (h.indexOf('dlhe') > -1) {
    var dlhe = 'Velmidlhemenobezjedinejmedzery_abcdefghijklmnopqrstuvwxyz_0123456789', veta = 'Veľmi dlhý popis s viacerými slovami, ktorý sa musí zalomiť do viacerých riadkov bez orezania a bez presahu mimo bloku';
    document.querySelectorAll('td, dd, .meno, .kto strong, .kto span, h1, li code, .blok > p, th[scope=row]').forEach(function (e, i) {
      for (var n = e.firstChild; n; n = n.nextSibling) {
        if (n.nodeType === 3 && n.textContent.trim()) { n.textContent = i % 2 ? veta : dlhe; break; }
        if (n.nodeType === 1 && (n.tagName === 'A' || n.tagName === 'CODE')) { n.textContent = dlhe; break; }
      }
    });
  }
  var menu = document.querySelector('details.ponuka');
  if (menu && h.indexOf('menu') > -1) { menu.open = true; }
  function popis(e) { return e.tagName.toLowerCase() + (e.className && typeof e.className === 'string' ? '.' + e.className.trim().replace(/\s+/g, '.') : '') + ' "' + (e.textContent || e.value || '').trim().slice(0, 30) + '"'; }
  var sirka = document.documentElement.clientWidth;
  if (document.documentElement.scrollWidth > sirka + 1) { nalez.push('stranka sa posuva do strany o ' + (document.documentElement.scrollWidth - sirka) + ' px'); }
  document.querySelectorAll('body *').forEach(function (e) {
    if (e.closest('.skryte, .preskocit, thead, script, style, svg, option') || e.classList.contains('meno') || !e.getClientRects().length || !e.checkVisibility()) { return; }  // bez obsahu zavretych <details>
    var r = e.getBoundingClientRect(), s = getComputedStyle(e);
    if (r.width <= 1) { return; }  // aj texty len pre citacku obrazovky
    var blok = e.parentElement.closest('.blok, .tabulka, .ponuka > nav');
    if (blok) {
      var b = blok.getBoundingClientRect();
      if (r.right > b.right + 1 || r.left < b.left - 1) { nalez.push('mimo bloku o ' + Math.round(Math.max(r.right - b.right, b.left - r.left)) + ' px: ' + popis(e)); }
    }
    if (r.right > sirka + 1 || r.left < -1) { nalez.push('mimo obrazovky: ' + popis(e)); }
    if (!/^(INPUT|SELECT)$/.test(e.tagName) && e.scrollWidth > e.clientWidth + 1 && /(hidden|auto|scroll|clip)/.test(s.overflowX) && s.textOverflow !== 'ellipsis' && e.clientWidth > 0) { nalez.push('orezane/posuvne o ' + (e.scrollWidth - e.clientWidth) + ' px: ' + popis(e)); }
    if ((e.tagName === 'SELECT' || e.tagName === 'BUTTON' || e.classList.contains('tlacidlo')) && e.scrollWidth > e.clientWidth + 1 && e.clientWidth > 0) { nalez.push('text sa nezmesti: ' + popis(e)); }
  });
  parent.postMessage({ kto: window.name, nalez: nalez.slice(0, 4), pocet: nalez.length }, '*');
});
</script>
'@
$tmp = Join-Path $Priecinok 'meranie'; New-Item -ItemType Directory -Force $tmp | Out-Null
$mena = Get-Content (Join-Path $Priecinok 'd_mena.txt')
foreach ($m in $mena) {
  $h = [IO.File]::ReadAllText((Join-Path $Priecinok "d_$m.html"), $u8)
  $h = [regex]::Replace($h, '(?s)<style>.*?</style>', { "<style>$css</style>" })
  [IO.File]::WriteAllText("$tmp\$m.html", $h.Replace('</body>', "$js</body>"), $u8)
}
$zle = 0; $spolu = 0
foreach ($variant in '', 'menu', 'dlhe') {
  foreach ($w in $Sirky) {
    $ram = ($mena | ForEach-Object { "<iframe name=`"$_`" src=`"$_.html#$variant`" style=`"width:${w}px;height:900px;border:0`"></iframe>" }) -join ''
    $zber = "<pre id=v></pre><script>var n={};addEventListener('message',function(e){n[e.data.kto]=e.data;document.getElementById('v').textContent='##'+JSON.stringify(n)+'##';});</script>"
    [IO.File]::WriteAllText("$tmp\_ram.html", "<!DOCTYPE html><html><head><meta charset=utf-8></head><body>$zber$ram</body></html>", $u8)
    $dom = "$tmp\_dom.txt"
    Start-Process $edge -ArgumentList '--headless=new', '--disable-gpu', '--virtual-time-budget=8000', '--dump-dom', "file:///$($tmp -replace '\\','/')/_ram.html" -RedirectStandardOutput $dom -Wait
    $m2 = [regex]::Match([IO.File]::ReadAllText($dom, $u8), '(?s)##(\{.*\})##')
    if (-not $m2.Success) { "BEZ VYSLEDKU: sirka $w $variant"; $zle++; continue }
    $o = [Net.WebUtility]::HtmlDecode($m2.Groups[1].Value) | ConvertFrom-Json
    foreach ($m in $mena) {
      $spolu++; $x = $o.$m
      if ($null -eq $x) { "BEZ VYSLEDKU: $m $w $variant"; $zle++ }
      elseif ($x.pocet -gt 0) { $zle++; "PRESAH $m ${w}px $variant ($($x.pocet)): $($x.nalez -join ' | ')" }
    }
  }
}
"Vysledok merania: $spolu merani, s nalezom $zle"
