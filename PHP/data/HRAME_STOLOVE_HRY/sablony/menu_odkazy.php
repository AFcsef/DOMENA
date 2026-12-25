<?php
declare(strict_types=1);
use Hsh\Jadro\Texty as T;
/** @var array<string,mixed> $d */
// jeden zoznam odkazov správy pre rozbaľovacie menu aj bočný panel
$odkazy = [];
if (!empty($d['moze_zobrazit'])) {
    $odkazy['zoznam'] = ['pouzivatelia/zoznam.php', 'jadro.menu.pouzivatelia'];
}
if (!empty($d['moze_pozyvat'])) {
    $odkazy['pozvanky'] = ['pouzivatelia/pozvanky.php', 'jadro.menu.pozvanky'];
}
if (!empty($d['moze_zobrazit'])) {
    $odkazy['role_zoznam'] = ['pouzivatelia/role.php', 'jadro.menu.roly'];
}
if (!empty($d['moze_nastavenia'])) {
    $odkazy['moduly'] = ['moduly/index.php', 'jadro.menu.moduly'];
}
if (!empty($d['moze_rozlozenie'])) {
    $odkazy['rozlozenie'] = ['moduly/rozlozenie.php', 'jadro.menu.rozlozenie'];
}
if (!empty($d['moze_texty'])) {
    $odkazy['texty'] = ['texty/index.php', 'jadro.menu.texty'];
}
if (!empty($d['moze_vzhlad'])) {
    $odkazy['vzhlad'] = ['vzhlad/index.php', 'jadro.menu.vzhlad'];
}
// nastavenia odoberateľných modulov
$ikonyModulov = [];
foreach ($d['moduly_sprava'] ?? [] as $s) {
    if (isset($s['karta'])) {
        continue; // nastavenia sú priamo v karte modulu
    }
    $ikonyModulov[$s['sablona']] = $s['ikona'] ?? 'moduly';
    $odkazy[$s['sablona']] = [$s['cesta'], $s['text']];
}
// podstránky zvýraznia svoju sekciu
$aktivna = ['detail' => 'zoznam', 'role_formular' => 'role_zoznam', 'matica' => 'role_zoznam', 'nastavenie' => 'moduly'][$d['sablona']] ?? $d['sablona'];
?>
<?php foreach ($d['moduly_menu'] ?? [] as $m): ?>
<?php if (!empty($m['domov'])) { continue; } // hlavná stránka je cez názov webu ?>
<ul>
  <li><a href="/HRAME_STOLOVE_HRY/<?= $m['cesta'] ?>"<?= \str_starts_with((string)$d['sablona'], $m['kod'] . '_') && !\in_array($d['sablona'], [$m['sprava']['sablona'] ?? '', $m['profil']['kod'] ?? ''], true) ? ' aria-current="page"' : '' ?>><?php $ikona = $m['ikona'] ?? 'moduly'; require __DIR__ . '/ikona_lista.php'; ?><span class="lista-text"><?= T::t($m['text']) ?></span></a></li>
</ul>
<?php endforeach; ?>
<?php if ($odkazy !== []): ?>
<p class="skupina"><?= T::t('jadro.menu.sprava') ?></p>
<ul>
<?php foreach ($odkazy as $kod => [$cesta, $kluc]): ?>
  <li><a href="/HRAME_STOLOVE_HRY/<?= $cesta ?>"<?= $kod === $aktivna ? ' aria-current="page"' : '' ?><?= $kod === 'rozlozenie' ? ' class="podpolozka" title="' . T::t($kluc) . '"' : '' ?>><?php $ikona = $ikonyModulov[$kod] ?? ["zoznam" => "pouzivatelia", "role_zoznam" => "roly"][$kod] ?? $kod; require __DIR__ . '/ikona_lista.php'; ?><span class="lista-text"><?= T::t($kluc) ?></span></a></li>
<?php endforeach; ?>
</ul>
<?php endif; ?><?php // editačné položky modulov (kľúč 'blok' v menu.php): vlastný jemne oddelený blok ?>
<?php foreach ($d['moduly_bloky'] ?? [] as $blok): ?>
<div class="modul-blok">
<p class="skupina"><?= T::t($blok['nadpis']) ?></p>
<ul>
<?php foreach ($blok['polozky'] as $r): ?>
  <li><a href="/HRAME_STOLOVE_HRY/<?= $r['cesta'] ?>" title="<?= T::t($r['text']) ?>"<?= \str_ends_with((string)($_SERVER['REQUEST_URI'] ?? ''), '/' . $r['cesta']) ? ' aria-current="page"' : '' ?>><?php $ikona = $r['ikona']; require __DIR__ . '/ikona_lista.php'; ?><span class="lista-text"><?= T::t($r['text']) ?></span><?php if ($r['pocet'] > 0): ?><span class="pocet"><?= (int)$r['pocet'] ?></span><?php endif; ?></a></li>
<?php endforeach; ?>
</ul>
</div>
<?php endforeach; ?>
