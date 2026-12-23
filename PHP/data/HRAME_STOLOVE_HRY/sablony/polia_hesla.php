<?php
declare(strict_types=1);
// Spoločná časť formulárov s novým heslom (registrácia, neskôr zmena a obnova hesla). Bez JavaScriptu ostanú len obe polia.
use Hsh\Jadro\Texty as T;
use Hsh\Pouzivatelia\Heslo;
?>
<div data-hesla>
  <div class="pole">
    <label for="heslo"><?= T::t('prihlasenie.pole_heslo') ?></label>
    <input id="heslo" name="heslo" type="password" data-heslo minlength="<?= Heslo::minDlzka() ?>" maxlength="<?= Heslo::MAX_DLZKA ?>" required autocomplete="new-password" autocapitalize="none" spellcheck="false">
    <details class="bublina"><summary aria-label="?">?</summary><p><?= T::t('heslo.chyba_kratke', ['min' => Heslo::minDlzka()]) ?> <?= T::t('heslo.napoveda') ?></p></details>
  </div>
  <p>
    <label for="heslo2"><?= T::t('registracia.pole_heslo_znova') ?></label>
    <input id="heslo2" name="heslo2" type="password" data-heslo maxlength="<?= Heslo::MAX_DLZKA ?>" required autocomplete="new-password" autocapitalize="none" spellcheck="false">
  </p>
  <p data-len-js hidden><button type="button" data-generuj><?= T::t('heslo.vygenerovat') ?></button></p>
  <p data-len-js hidden><label class="volba"><input type="checkbox" data-ukaz> <?= T::t('heslo.zobrazit') ?></label></p>
  <p class="hlaska" role="status" data-napoveda hidden><?= T::t('heslo.napoveda_vygenerovane') ?></p>
</div>
<script src="/HRAME_STOLOVE_HRY/assets/js/heslo.js" defer></script>
