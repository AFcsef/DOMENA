<?php
declare(strict_types=1);
use Hsh\Jadro\Texty as T;
/** @var array<string,mixed> $d */
// sekcia „Môj profil“ spoločnej ponuky (ľavá lišta aj rozbaľovacie menu)
$adresaProfilu = '/HRAME_STOLOVE_HRY/profil.php';
$tu = $d['sablona'] === 'profil' ? $d['cast'] : $d['sablona'];
$polozky = [
    'udaje' => [$adresaProfilu, 'profil.menu_udaje'],
    'zabezpecenie' => [$adresaProfilu . '?cast=zabezpecenie', 'profil.menu_zabezpecenie'],
    'vzhlad_moj' => ['/HRAME_STOLOVE_HRY/vzhlad/moj.php', 'profil.menu_vzhlad'],
    'opravnenia' => [$adresaProfilu . '?cast=opravnenia', 'uvod.prava_nadpis'],
];
// položky odoberateľných modulov (kľúč 'profil' v menu.php)
$ikony = [];
foreach ($d['moduly_profil'] ?? [] as $m) {
    $polozky[$m['kod']] = ['/HRAME_STOLOVE_HRY/' . $m['cesta'], $m['text']];
    $ikony[$m['kod']] = $m['ikona'];
}
?>
<div class="modul-blok">
<p class="skupina"><?= T::t('profil.nadpis') ?></p>
<ul>
<?php foreach ($polozky as $kod => [$cesta, $kluc]): ?>
  <li><a href="<?= $cesta ?>"<?= $kod === $tu ? ' aria-current="page"' : '' ?>><?php $ikona = $ikony[$kod] ?? $kod; require __DIR__ . '/ikona_lista.php'; ?><span class="lista-text"><?= T::t($kluc) ?></span></a></li>
<?php endforeach; ?>
</ul>
</div>
