<?php
declare(strict_types=1);
use Hsh\Jadro\Sablona as S;
use Hsh\Jadro\Texty as T;
/** @var array<string,mixed> $d */
?>
<h1><?= T::t('heslo.zabudnute') ?></h1>
<?php if (!empty($d['hlaska'])): ?>
<p class="hlaska" role="status"><?= S::e($d['hlaska']) ?></p>
<?php endif; ?>
<?php if (!empty($d['chyba'])): ?>
<p class="chyba" role="alert"><?= S::e($d['chyba']) ?></p>
<?php endif; ?>
<section class="blok">
<form method="post" action="/HRAME_STOLOVE_HRY/zabudnute_heslo.php">
  <?= $d['csrf_pole'] ?>
  <p>
    <label for="email"><?= T::t('zoznam.stlpec_email') ?></label>
    <input id="email" name="email" type="email" data-bez-pocitadla maxlength="190" required autocomplete="email">
  </p>
  <p><button type="submit"><?= \Hsh\Jadro\Ikona::svg('email') ?><?= T::t('heslo.zabudnute_poslat') ?></button></p>
</form>
<?= \Hsh\Jadro\Sablona::spat('/HRAME_STOLOVE_HRY/prihlasenie.php', 'jadro.spat.prihlasenie') ?>
</section>
