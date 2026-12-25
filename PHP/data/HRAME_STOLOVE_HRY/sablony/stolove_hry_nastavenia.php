<?php
declare(strict_types=1);
use Hsh\Jadro\Riadok as R;
use Hsh\Jadro\Sablona as S;
use Hsh\Jadro\Texty as T;
/** @var array<string,mixed> $d */
$nazvy = [
    'filter_hraci_max' => 'stolove_hry.rozsah.filter_hraci_max',
    'filter_minuty' => 'stolove_hry.rozsah.filter_minuty',
    'filter_vek' => 'stolove_hry.rozsah.filter_vek',
    'editor_hraci' => 'stolove_hry.rozsah.editor_hraci',
    'editor_minuty' => 'stolove_hry.rozsah.editor_minuty',
    'editor_vek' => 'stolove_hry.rozsah.editor_vek',
    'rok_od' => 'stolove_hry.rozsah.rok_od',
    'nahlady_velkost' => 'stolove_hry.rozsah.nahlady_velkost',
    'nahlady_stlpce' => 'stolove_hry.rozsah.nahlady_stlpce',
];
$adresa = '/HRAME_STOLOVE_HRY/stolove_hry/nastavenia.php';
?>
<h1><?= T::t('stolove_hry.nastavenia') ?></h1>
<p class="drobne"><?= T::t('stolove_hry.nastavenia_popis') ?></p>
<?php if (!empty($d['hlaska'])): ?>
<p class="hlaska" role="status"><?= S::e($d['hlaska']) ?></p>
<?php endif; ?>
<?php if (!empty($d['chyba'])): ?>
<p class="chyba" role="alert"><?= S::e($d['chyba']) ?></p>
<?php endif; ?>
<div class="blok">
<?php foreach ($d['rozsahy'] as $r): ?>
<?php if (!isset($nazvy[$r['kluc']])) { continue; } $nazov = T::t($nazvy[$r['kluc']]); ?>
  <div class="riadok">
    <span class="riadok-nazov"><?= $nazov ?></span>
    <span class="riadok-hodnota"><?= S::e(\str_replace(',', ', ', (string)$r['hodnota'])) ?></span>
    <?= R::ceruzka($nazov, true, $d['otvorene'] === $r['kluc']) ?>
      <form method="post" action="<?= $adresa ?>" autocomplete="off">
        <?= $d['csrf_pole'] ?>
        <input type="hidden" name="kluc" value="<?= S::e($r['kluc']) ?>">
        <input type="hidden" name="verzia" value="<?= (int)$r['verzia'] ?>">
        <input name="hodnota" type="text" inputmode="numeric" required maxlength="400" value="<?= S::e($r['hodnota']) ?>" aria-label="<?= $nazov ?>">
        <p class="drobne"><?= T::t('stolove_hry.rozsah_povodne', ['hodnota' => \str_replace(',', ', ', (string)$r['predvolena'])]) ?></p>
        <?= R::tlacidla($adresa) ?>
      </form>
    <?= R::koniec() ?>
  </div>
<?php endforeach; ?>
</div>
