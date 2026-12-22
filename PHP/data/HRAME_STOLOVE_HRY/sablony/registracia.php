<?php
declare(strict_types=1);
use Hsh\Jadro\Sablona as S;
use Hsh\Jadro\Texty as T;
use Hsh\Pouzivatelia\Heslo;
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
  <p>
    <label for="heslo"><?= T::t('prihlasenie.pole_heslo') ?></label>
    <input id="heslo" name="heslo" type="password" maxlength="<?= Heslo::MAX_DLZKA ?>" required autocomplete="new-password">
    <details class="bublina"><summary aria-label="?">?</summary><p><?= T::t('heslo.chyba_kratke', ['min' => Heslo::MIN_DLZKA]) ?></p></details>
  </p>
  <p>
    <label for="heslo2"><?= T::t('registracia.pole_heslo_znova') ?></label>
    <input id="heslo2" name="heslo2" type="password" maxlength="<?= Heslo::MAX_DLZKA ?>" required autocomplete="new-password">
  </p>
  <p><button type="submit"><?= T::t('registracia.tlacidlo') ?></button></p>
</form>
