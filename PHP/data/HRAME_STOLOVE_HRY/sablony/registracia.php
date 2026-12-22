<?php
declare(strict_types=1);
use Hsh\Jadro\Sablona as S;
use Hsh\Jadro\Texty as T;
/** @var array<string,mixed> $d */
?>
<h1><?= T::t('registracia.nadpis') ?></h1>
<?php if (!empty($d['chyba'])): ?>
<p class="chyba" role="alert"><?= S::e($d['chyba']) ?></p>
<?php endif; ?>
<form method="post" action="/HRAME_STOLOVE_HRY/registracia.php">
  <?= $d['csrf_pole'] ?>
  <input type="hidden" name="t" value="<?= S::e($d['token']) ?>">
  <p>
    <label for="meno"><?= T::t('registracia.pole_meno') ?></label>
    <input id="meno" name="meno" type="text" maxlength="50" required autocomplete="username" autocapitalize="none" spellcheck="false" value="<?= S::e($d['meno']) ?>">
    <details class="bublina"><summary aria-label="?">?</summary><p><?= T::t('registracia.chyba_meno_format') ?></p></details>
  </p>
<?php require __DIR__ . '/polia_hesla.php'; ?>
  <p>
    <label class="volba"><input type="checkbox" name="chce_2fa" value="1"<?= $d['chce_2fa'] ? ' checked' : '' ?>> <?= T::t('registracia.chce_2fa') ?></label>
    <details class="bublina"><summary aria-label="?">?</summary><p><?= T::t('registracia.napoveda_2fa') ?></p></details>
  </p>
  <p><button type="submit"><?= T::t('registracia.tlacidlo') ?></button></p>
</form>
