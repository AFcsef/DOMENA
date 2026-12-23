<?php
declare(strict_types=1);
// Spoločný formulár: obnova hesla z odkazu (token) aj zmena prihláseným používateľom (súčasné heslo).
use Hsh\Jadro\Sablona as S;
use Hsh\Jadro\Texty as T;
/** @var array<string,mixed> $d */
$obnova = $d['token'] !== null;
$nadpis = $obnova ? T::t('heslo.nove_nastavit') : T::t('heslo.zmenit');
?>
<h1><?= $nadpis ?></h1>
<?php if (!empty($d['hlaska'])): ?>
<p class="hlaska" role="status"><?= S::e($d['hlaska']) ?></p>
<?php endif; ?>
<?php if (!empty($d['chyba'])): ?>
<p class="chyba" role="alert"><?= S::e($d['chyba']) ?></p>
<?php endif; ?>
<section class="blok">
<form method="post" action="/HRAME_STOLOVE_HRY/<?= $obnova ? 'reset_hesla' : 'zmena_hesla' ?>.php">
  <?= $d['csrf_pole'] ?>
<?php if ($obnova): ?>
  <input type="hidden" name="t" value="<?= S::e($d['token']) ?>">
<?php else: ?>
  <p>
    <label for="sucasne"><?= T::t('heslo.pole_sucasne') ?></label>
    <input id="sucasne" name="sucasne" type="password" maxlength="1024" required autocomplete="current-password">
  </p>
<?php endif; ?>
<?php require __DIR__ . '/polia_hesla.php'; ?>
  <p><button type="submit"><?= $nadpis ?></button></p>
</form>
</section>
