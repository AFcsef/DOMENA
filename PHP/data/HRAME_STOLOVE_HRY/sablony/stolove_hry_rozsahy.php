<?php
declare(strict_types=1);
use Hsh\Jadro\Riadok as R;
use Hsh\Jadro\Sablona as S;
use Hsh\Jadro\Texty as T;
/** @var array<string,mixed> $d */
/** @var array<int,array<string,mixed>> $rozsahy */
/** @var bool $zModulov */
// rozsahy hier: rovnaká tabuľka na stránke nastavení aj v karte modulu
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
$spat = $zModulov ? '/HRAME_STOLOVE_HRY/moduly/index.php?modul=stolove_hry' : $adresa;
?>
<div class="tabulka karty">
<table>
  <caption class="skryte"><?= T::t('stolove_hry.nastavenia') ?></caption>
  <thead><tr>
    <th scope="col"><?= T::t('nastavenia.stlpec_nazov') ?></th>
    <th scope="col"><?= T::t('nastavenia.stlpec_hodnota') ?></th>
    <th scope="col"><?= T::t('role.popis') ?></th>
    <th scope="col"></th>
  </tr></thead>
  <tbody>
<?php foreach ($rozsahy as $r): ?>
<?php if (!isset($nazvy[$r['kluc']])) { continue; } $nazov = T::t($nazvy[$r['kluc']]); ?>
    <tr>
      <td data-label="<?= T::t('nastavenia.stlpec_nazov') ?>"><?= $nazov ?></td>
      <td data-label="<?= T::t('nastavenia.stlpec_hodnota') ?>"><?= S::e(\str_replace(',', ', ', (string)$r['hodnota'])) ?></td>
      <td data-label="<?= T::t('role.popis') ?>"><?= T::t('stolove_hry.rozsah_povodne', ['hodnota' => \str_replace(',', ', ', (string)$r['predvolena'])]) ?></td>
      <td class="bez-popisu">
        <?= R::ceruzka($nazov, true, $d['otvorene'] === $r['kluc']) ?>
          <form method="post" action="<?= $adresa ?>" autocomplete="off">
            <?= $d['csrf_pole'] ?>
<?php if ($zModulov): ?>
            <input type="hidden" name="zmoduly" value="1">
<?php endif; ?>
            <input type="hidden" name="kluc" value="<?= S::e($r['kluc']) ?>">
            <input type="hidden" name="verzia" value="<?= (int)$r['verzia'] ?>">
            <input name="hodnota" type="text" inputmode="numeric" required maxlength="400" value="<?= S::e($r['hodnota']) ?>" aria-label="<?= $nazov ?>">
            <?= R::tlacidla($spat) ?>
          </form>
        <?= R::koniec() ?>
      </td>
    </tr>
<?php endforeach; ?>
  </tbody>
</table>
</div>
