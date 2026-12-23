<?php
declare(strict_types=1);
use Hsh\Jadro\Sablona as S;
use Hsh\Jadro\Texty as T;
/** @var array<string,mixed> $d */
?>
<h1><?= T::t('jadro.menu.vzhlad') ?></h1>
<?php if (!empty($d['hlaska'])): ?>
<p class="hlaska" role="status"><?= S::e($d['hlaska']) ?></p>
<?php endif; ?>
<?php if (!empty($d['chyba'])): ?>
<p class="chyba" role="alert"><?= S::e($d['chyba']) ?></p>
<?php endif; ?>
<section class="blok">
<p><?= T::t('vzhlad.popis') ?></p>
<form method="post" action="/HRAME_STOLOVE_HRY/vzhlad/index.php" autocomplete="off">
  <?= $d['csrf_pole'] ?>
  <input type="hidden" name="verzia" value="<?= S::e($d['vzhlad']['verzia']) ?>">
  <p>
    <label for="farba"><?= T::t('vzhlad.pole_farba') ?></label>
    <input id="farba" name="farba" type="color" value="<?= S::e($d['vzhlad']['farba']) ?>">
  </p>
  <p class="akcie-formulara">
    <button type="submit"><?= T::t('jadro.tlacidlo.ulozit') ?></button>
    <button type="submit" name="povodna" value="1" class="druhe"><?= T::t('vzhlad.povodna') ?></button>
  </p>
</form>
</section>
