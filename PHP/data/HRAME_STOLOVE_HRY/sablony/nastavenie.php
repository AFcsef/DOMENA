<?php
declare(strict_types=1);
use Hsh\Jadro\Jednotka as J;
use Hsh\Jadro\Sablona as S;
use Hsh\Jadro\Texty as T;
/** @var array<string,mixed> $d */
$r = $d['nastavenie'];
$ano_nie = $r['jednotka'] === 'áno/nie';
?>
<h1><?= S::e($r['nazov']) ?></h1>
<?= \Hsh\Jadro\Sablona::spat('/HRAME_STOLOVE_HRY/moduly/index.php', 'jadro.spat.moduly') ?>
<?php if (!empty($d['chyba'])): ?>
<p class="chyba" role="alert"><?= S::e($d['chyba']) ?></p>
<?php endif; ?>
<section class="blok">
<?php if ($r['popis'] !== null): ?>
<p><?= S::e($r['popis']) ?></p>
<?php endif; ?>
<form method="post" action="/HRAME_STOLOVE_HRY/moduly/nastavenie.php?id=<?= (int)$r['id'] ?>" autocomplete="off">
  <?= $d['csrf_pole'] ?>
  <input type="hidden" name="verzia" value="<?= S::e($r['verzia']) ?>">
  <p>
    <label for="hodnota"><?= T::t('nastavenia.nova_hodnota') ?></label>
<?php if ($ano_nie): ?>
    <select id="hodnota" name="hodnota">
<?php foreach ([1 => 'jadro.hodnota.ano', 0 => 'jadro.hodnota.nie'] as $h => $kluc): ?>
      <option value="<?= $h ?>"<?= (int)$r['hodnota'] === $h ? ' selected' : '' ?>><?= T::t($kluc) ?></option>
<?php endforeach; ?>
    </select>
<?php else: ?>
    <input id="hodnota" name="hodnota" type="number" required min="<?= (int)$r['min_hodnota'] ?>" max="<?= (int)$r['max_hodnota'] ?>" value="<?= (int)$r['hodnota'] ?>">
    <?= S::e(J::tvar((int)$r['hodnota'], (string)$r['jednotka'])) ?>
<?php endif; ?>
  </p>
<?php if (!$ano_nie): ?>
  <p class="drobne"><?= T::t('nastavenia.rozsah', ['min' => $r['min_hodnota'], 'max' => $r['max_hodnota'], 'predvolena' => $r['predvolena']]) ?></p>
<?php endif; ?>
<?php if ((int)$r['citlive'] === 1): ?>
  <div class="pole">
    <label for="kod2fa"><?= T::t('nastavenie_2fa.pole_kod') ?></label>
    <input id="kod2fa" name="kod2fa" type="text" inputmode="numeric" maxlength="7" autocomplete="one-time-code">
    <details class="bublina"><summary data-vysvetlenie="<?= T::t('jadro.bublina.napoveda') ?>" title="<?= T::t('jadro.napoveda') ?>" aria-label="<?= T::t('jadro.napoveda') ?>">?</summary><p><?= T::t('nastavenia.2fa_napoveda') ?></p></details>
  </div>
<?php endif; ?>
  <p>
    <button type="submit"><?= \Hsh\Jadro\Ikona::svg('ulozit') ?><?= T::t('jadro.tlacidlo.ulozit') ?></button>
    <a href="/HRAME_STOLOVE_HRY/moduly/index.php"><?= \Hsh\Jadro\Ikona::svg('zrusit') ?><?= T::t('jadro.tlacidlo.zrusit') ?></a>
  </p>
</form>
</section>
