<?php
declare(strict_types=1);
// Spoločná časť formulárov s novým heslom (registrácia, zmena a obnova hesla). Bez JavaScriptu ostanú obe polia a zoznam pravidiel.
// Voliteľne: $hesloPopis (kľúč popisu), $hesloMeno a $hesloEmail (na odfajkávanie pravidla priamo v prehliadači).
use Hsh\Jadro\HesloPole as HP;
use Hsh\Jadro\Sablona as S;
use Hsh\Jadro\Texty as T;
use Hsh\Pouzivatelia\Heslo;

$spolocne = ' data-heslo maxlength="' . Heslo::MAX_DLZKA . '" required autocomplete="new-password" autocapitalize="none" spellcheck="false"';
$kontrolaMena = isset($hesloMeno) || ($d['sablona'] ?? '') === 'registracia';
?>
<div data-hesla data-min="<?= Heslo::minDlzka() ?>" data-meno="<?= S::e($hesloMeno ?? '') ?>" data-email="<?= S::e($hesloEmail ?? '') ?>">
  <div class="pole-s">
    <span class="pole-nazov"><label for="heslo"><?= T::t($hesloPopis ?? 'prihlasenie.pole_heslo') ?></label>
    <details class="bublina"><summary data-vysvetlenie="<?= T::t('jadro.bublina.napoveda') ?>" title="<?= T::t('jadro.napoveda') ?>" aria-label="<?= T::t('jadro.napoveda') ?>">?</summary><p><?= T::t('heslo.napoveda') ?></p></details></span>
    <?= HP::vykresli('id="heslo" name="heslo" minlength="' . Heslo::minDlzka() . '"' . $spolocne, true) ?>
    <p class="drobne"><?= T::t('heslo.rada_iny_ucet') ?></p>
  </div>
  <div class="sila" aria-hidden="true"><span></span><span></span><span></span><span></span><span></span></div>
  <p class="pravidla-nadpis"><?= T::t('heslo.pravidla_povinne') ?></p>
  <ul class="pravidla">
    <li data-pravidlo="dlzka"><?= T::t('heslo.pravidlo_dlzka', ['min' => Heslo::minDlzka()]) ?></li>
<?php if ($kontrolaMena): ?>
    <li data-pravidlo="meno"><?= T::t('heslo.pravidlo_meno') ?></li>
<?php endif; ?>
    <li data-pravidlo="opakovanie"><?= T::t('heslo.pravidlo_opakovanie') ?></li>
    <li data-pravidlo="zhoda"><?= T::t('heslo.pravidlo_zhoda') ?></li>
    <li><?= T::t('heslo.pravidlo_uniknute') ?></li>
  </ul>
  <p class="pravidla-nadpis"><?= T::t('heslo.pravidla_odporucane') ?></p>
  <ul class="pravidla">
<?php foreach (['male' => 'heslo.pravidlo_male', 'velke' => 'heslo.pravidlo_velke', 'cislica' => 'heslo.pravidlo_cislica', 'znak' => 'heslo.pravidlo_znak'] as $druh => $kluc): ?>
    <li data-pravidlo="<?= $druh ?>"><?= T::t($kluc) ?></li>
<?php endforeach; ?>
  </ul>
  <div class="pole-s">
    <label for="heslo2"><?= T::t('registracia.pole_heslo_znova') ?></label>
    <?= HP::vykresli('id="heslo2" name="heslo2"' . $spolocne) ?>
  </div>
  <p class="hlaska" role="status" data-napoveda hidden><?= T::t('heslo.napoveda_vygenerovane') ?></p>
</div>