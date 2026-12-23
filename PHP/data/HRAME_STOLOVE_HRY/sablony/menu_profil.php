<?php
declare(strict_types=1);
use Hsh\Jadro\Texty as T;
/** @var array<string,mixed> $d */
// ľavá lišta na stránkach profilu
$adresaProfilu = '/HRAME_STOLOVE_HRY/profil.php';
$naProfile = $d['sablona'] === 'profil';
$polozky = [
    [$adresaProfilu . '#udaje', 'profil.menu_udaje', $naProfile],
    [$adresaProfilu . '#zabezpecenie', 'profil.menu_zabezpecenie', false],
    ['/HRAME_STOLOVE_HRY/vzhlad/moj.php', 'jadro.menu.vzhlad', !$naProfile],
];
if (!$naProfile || !empty($d['prava_rady'])) {
    $polozky[] = [$adresaProfilu . '#opravnenia', 'uvod.prava_nadpis', false];
}
?>
<p class="skupina"><?= T::t('profil.nadpis') ?></p>
<ul>
<?php foreach ($polozky as [$cesta, $kluc, $aktivna]): ?>
  <li><a href="<?= $cesta ?>"<?= $aktivna ? ' aria-current="page"' : '' ?>><?= T::t($kluc) ?></a></li>
<?php endforeach; ?>
</ul>
