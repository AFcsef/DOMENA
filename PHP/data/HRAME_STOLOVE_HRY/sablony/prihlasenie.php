<?php
declare(strict_types=1);
use Hsh\Jadro\Sablona as S;
use Hsh\Jadro\Texty as T;
/** @var array<string,mixed> $d */
?>
<h1><?= T::t('prihlasenie.nadpis') ?></h1>
<?php if (!empty($d['hlaska'])): ?>
<p class="hlaska" role="status"><?= S::e($d['hlaska']) ?></p>
<?php endif; ?>
<?php if (!empty($d['chyba'])): ?>
<p class="chyba" role="alert"><?= S::e($d['chyba']) ?></p>
<?php endif; ?>
<section class="blok">
<form method="post" action="/HRAME_STOLOVE_HRY/prihlasenie.php" autocomplete="on">
  <?= $d['csrf_pole'] ?>
  <p>
    <label for="meno"><?= T::t('prihlasenie.pole_meno') ?></label>
    <input id="meno" name="meno" type="text" data-bez-pocitadla maxlength="190" required autocomplete="username" autocapitalize="none" spellcheck="false">
  </p>
  <p class="pole-s">
    <label for="heslo"><?= T::t('prihlasenie.pole_heslo') ?></label>
    <?= \Hsh\Jadro\HesloPole::vykresli('id="heslo" name="heslo" maxlength="1024" required autocomplete="current-password"') ?>
  </p>
  <p>
    <label class="prepinac"><input type="checkbox" name="zostat" value="1"> <?= T::t('prihlasenie.zostat') ?></label>
  </p>
  <p><button type="submit"><?= \Hsh\Jadro\Ikona::svg('prihlasit') ?><?= T::t('prihlasenie.tlacidlo') ?></button></p>
</form>
<p><a href="/HRAME_STOLOVE_HRY/zabudnute_heslo.php"><?= T::t('heslo.zabudnute') ?></a></p>
</section>
