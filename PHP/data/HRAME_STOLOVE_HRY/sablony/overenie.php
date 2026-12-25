<?php
declare(strict_types=1);
use Hsh\Jadro\Sablona as S;
use Hsh\Jadro\Texty as T;
/** @var array<string,mixed> $d */
?>
<h1><?= T::t('overenie.nadpis') ?></h1>
<?php if (!empty($d['hlaska'])): ?>
<p class="hlaska" role="status"><?= S::e($d['hlaska']) ?></p>
<?php endif; ?>
<?php if (!empty($d['chyba'])): ?>
<p class="chyba" role="alert"><?= S::e($d['chyba']) ?></p>
<?php endif; ?>
<section class="blok">
<?php if ($d['token'] !== ''): ?>
<form method="post" action="/HRAME_STOLOVE_HRY/overenie.php">
  <?= $d['csrf_pole'] ?>
  <input type="hidden" name="akcia" value="potvrd">
  <input type="hidden" name="t" value="<?= S::e($d['token']) ?>">
  <p><button type="submit"><?= \Hsh\Jadro\Ikona::svg('aktivna') ?><?= T::t('overenie.tlacidlo') ?></button></p>
</form>
<?php else: ?>
<form method="post" action="/HRAME_STOLOVE_HRY/overenie.php">
  <?= $d['csrf_pole'] ?>
  <input type="hidden" name="akcia" value="novy">
  <p>
    <label for="email"><?= T::t('zoznam.stlpec_email') ?></label>
    <input id="email" name="email" type="email" maxlength="190" required autocomplete="email">
  </p>
  <p><button type="submit"><?= \Hsh\Jadro\Ikona::svg('email') ?><?= T::t('overenie.novy_odkaz') ?></button></p>
</form>
<?php endif; ?>
<?= \Hsh\Jadro\Sablona::spat('/HRAME_STOLOVE_HRY/prihlasenie.php', 'jadro.spat.prihlasenie') ?>
</section>
