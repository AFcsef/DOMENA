<?php
declare(strict_types=1);
use Hsh\Jadro\Sablona as S;
use Hsh\Jadro\Texty as T;
/** @var array<string,mixed> $d */
?>
<h1><?= T::t('dvojfaktor.nadpis') ?></h1>
<section class="blok">
<p><?= T::t('dvojfaktor.popis') ?></p>
<p class="drobne"><?= T::t('dvojfaktor.strata') ?></p>
<?php if (!empty($d['chyba'])): ?>
<p class="chyba" role="alert"><?= S::e($d['chyba']) ?></p>
<?php endif; ?>
<form method="post" action="/HRAME_STOLOVE_HRY/dvojfaktor.php">
  <?= $d['csrf_pole'] ?>
  <p>
    <label for="kod"><?= T::t('dvojfaktor.pole_kod') ?></label>
    <input id="kod" name="kod" type="text" maxlength="16" required autocomplete="one-time-code" autocapitalize="none" spellcheck="false">
  </p>
  <p>
    <label class="prepinac"><input type="checkbox" name="zapamataj" value="1"> <?= T::t('dvojfaktor.zapamataj') ?></label>
  </p>
  <p><button type="submit"><?= \Hsh\Jadro\Ikona::svg('prihlasit') ?><?= T::t('dvojfaktor.tlacidlo') ?></button></p>
</form>
</section>
