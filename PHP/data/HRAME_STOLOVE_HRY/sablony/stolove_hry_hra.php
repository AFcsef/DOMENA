<?php
declare(strict_types=1);
use Hsh\Jadro\Sablona as S;
use Hsh\Jadro\Texty as T;
use Hsh\StoloveHry\Hra;
/** @var array<string,mixed> $d */
$data = $d['data'];
$h = $data['hra'];
$id = (int)$h['id'];
?>
<?= S::spat('/HRAME_STOLOVE_HRY/stolove_hry/index.php', 'stolove_hry.spat.zoznam') ?>
<h1><?= S::e($h['nazov']) ?><?php if ((int)$h['stav'] !== 2): ?> <span class="stitok caka"><?= T::t(Hra::STAVY[(int)$h['stav']]) ?></span><?php endif; ?></h1>
<?php if (!empty($d['hlaska'])): ?>
<p class="hlaska" role="status"><?= S::e($d['hlaska']) ?></p>
<?php endif; ?>
<?php if (!empty($d['chyba'])): ?>
<p class="chyba" role="alert"><?= S::e($d['chyba']) ?></p>
<?php endif; ?>
<?php if ((int)$h['stav'] === 0 && (string)$h['poznamka'] !== ''): ?>
<p class="upozornenie"><?= T::t('stolove_hry.poznamka') ?>: <?= S::e($h['poznamka']) ?></p>
<?php endif; ?>
<?php if ($d['zaklad'] !== null): ?>
<p><span class="stitok zeleny"><?= T::t((int)$h['typ'] === 4 ? 'stolove_hry.doplnok_hry' : 'stolove_hry.rozsirenie_hry', ['hra' => $d['zaklad']['nazov']]) ?></span></p>
<?php endif; ?>
<?php $kopia = $h['povodna'] !== null; ?>
<?php if ($d['prihlaseny'] && (int)$h['moze_upravit'] !== 1 && (int)$h['stav'] === 2 && $d['smie_navrhnut']): // úprava zverejnenej hry ide cez pracovnú kópiu a schválenie ?>
<form method="post" class="sh-akcie">
  <?= $d['csrf_pole'] ?><input type="hidden" name="akcia" value="navrhnut_upravu">
  <button type="submit" class="druhe"><?= \Hsh\Jadro\Ikona::svg('upravit_hru') ?><?= T::t('stolove_hry.navrhnut_upravu') ?></button>
</form>
<?php endif; ?>
<?php if ($d['prihlaseny'] && ((int)$h['moze_upravit'] === 1 || (int)$h['moze_schvalit'] === 1)): ?>
<div class="sh-akcie">
<?php if ((int)$h['stav'] === 1): ?>
  <a class="tlacidlo" href="/HRAME_STOLOVE_HRY/stolove_hry/ziadosti.php?id=<?= $id ?>"><?= \Hsh\Jadro\Ikona::svg('na_schvalenie') ?><?= T::t('stolove_hry.otvorit_ziadost') ?></a>
<?php endif; ?>
<?php if ((int)$h['moze_upravit'] === 1): ?>
  <?= \Hsh\Jadro\Riadok::odkazUpravit('/HRAME_STOLOVE_HRY/stolove_hry/uprava.php?id=' . $id) ?>
<?php endif; ?>
<?php
// autor nezverejnenej hry: odoslať na schválenie, zverejniť len pre seba alebo vrátiť medzi rozpracované
$s = (int)$h['stav'];
if ((int)$h['moja'] === 1 && $s !== 2 && (int)$h['moze_upravit'] === 1):
    foreach (\array_filter([1 => $s !== 1 ? 'stolove_hry.odoslat' : null, 3 => $s === 0 && !$kopia ? 'stolove_hry.len_pre_mna' : null, 0 => $s === 3 ? 'stolove_hry.spat_koncept' : null]) as $cil => $kluc): ?>
  <form method="post">
    <?= $d['csrf_pole'] ?>
    <input type="hidden" name="akcia" value="stav">
    <input type="hidden" name="stav" value="<?= $cil ?>">
    <button type="submit" class="druhe"><?= \Hsh\Jadro\Ikona::svg(['stolove_hry.odoslat' => 'na_schvalenie', 'stolove_hry.len_pre_mna' => 'profil', 'stolove_hry.spat_koncept' => 'rozpracovane'][$kluc]) ?><?= T::t($kluc) ?></button>
  </form>
<?php endforeach; endif; ?>
<?php if ((int)$h['moze_schvalit'] === 1 && !$kopia && (int)$h['stav'] !== 1 && ((int)$h['stav'] === 2 || (int)$h['moja'] === 1)): ?>
<?php if ((int)$h['stav'] !== 2): ?>
  <form method="post">
    <?= $d['csrf_pole'] ?>
    <input type="hidden" name="akcia" value="stav">
    <input type="hidden" name="stav" value="2">
    <button type="submit"><?= \Hsh\Jadro\Ikona::svg('aktivna') ?><?= T::t('stolove_hry.schvalit') ?></button>
  </form>
<?php endif; ?>
  <?php if ((int)$h['stav'] === 2 || (int)$h['moja'] !== 1): ?>
  <details class="sh-vratit"><summary><?= T::t('stolove_hry.do_navrhu') ?></summary>
    <form method="post" class="sh-riadkovy">
      <?= $d['csrf_pole'] ?>
      <input type="hidden" name="akcia" value="stav">
      <input type="hidden" name="stav" value="0">
      <input name="poznamka" type="text" maxlength="500" placeholder="<?= T::t('stolove_hry.poznamka') ?>" aria-label="<?= T::t('stolove_hry.poznamka') ?>">
      <button type="submit" class="druhe"><?= \Hsh\Jadro\Ikona::svg('predvolene') ?><?= T::t('stolove_hry.vratit') ?></button>
    </form>
  </details>
<?php endif; ?>
<?php endif; ?>
</div>
<?php endif; ?>
<?php require __DIR__ . '/stolove_hry_obrazky.php'; $bezObrazkov = true; ?>
<?php if ($d['prihlaseny']): // osobná zbierka: vlastný blok pod obrázkami ?>
<section class="blok sh-moja-zbierka">
  <h2><?= T::t('stolove_hry.moja_zbierka') ?></h2>
<?php foreach (['mam' => 'stolove_hry.mam', 'chcem' => 'stolove_hry.chcem'] as $pole => $kluc): ?>
  <form method="post">
    <?= $d['csrf_pole'] ?>
    <input type="hidden" name="akcia" value="mam_chcem">
    <input type="hidden" name="mam" value="<?= $pole === 'mam' ? 1 - (int)$h['mam'] : ((int)$h['chcem'] === 1 ? (int)$h['mam'] : 0) ?>">
    <input type="hidden" name="chcem" value="<?= $pole === 'chcem' ? 1 - (int)$h['chcem'] : ((int)$h['mam'] === 1 ? (int)$h['chcem'] : 0) ?>">
    <button type="submit" class="sh-prepinac" aria-pressed="<?= (int)$h[$pole] === 1 ? 'true' : 'false' ?>"><span aria-hidden="true"></span><?= T::t($kluc) ?></button>
  </form>
<?php endforeach; ?>
</section>
<?php endif; ?>
<div class="sh-detail-obal">
<div class="sh-detail<?= $d['zaklad'] !== null || $d['rozsirenia'] !== [] ? ' s-bokom' : '' ?>">
<div class="sh-hlavny">
<?php require __DIR__ . '/stolove_hry_karta.php'; ?>
</div>
<?php if ($d['zaklad'] !== null || $d['rozsirenia'] !== []) { require __DIR__ . '/stolove_hry_bok.php'; } ?>
</div>
</div>
<?php require __DIR__ . '/stolove_hry_zbierky.php'; ?>
<?php require __DIR__ . '/stolove_hry_zaznam.php'; ?>
<?php if ($d['verzie'] !== []): ?>
<details class="blok">
  <summary><?= \Hsh\Jadro\Ikona::svg('rozpracovane') ?><?= T::t('stolove_hry.historia_verzii') ?></summary>
<?php foreach ($d['verzie'] as $verzia): $zm = \json_decode((string)$verzia['zmeny'], true) ?: []; ?>
  <p><strong><?= S::e(\date('j. n. Y H:i', (int)\strtotime((string)$verzia['kedy']))) ?> · <?= S::e((string)$verzia['kto']) ?></strong> <span class="drobne"><?= S::e(Hra::menaBlokov($zm)) ?></span></p>
<?php foreach ($zm as $blok => $z): ?>
  <div class="sh-porovnanie">
    <div><p class="drobne"><?= T::t("stolove_hry.blok_$blok") ?> · <?= T::t('stolove_hry.povodne') ?></p><?php foreach ($z['povodne'] as $r): ?><p><?= S::e($r) ?></p><?php endforeach; ?></div>
    <div class="sh-nove"><p class="drobne"><?= T::t('stolove_hry.nove') ?></p><?php foreach ($z['nove'] as $r): ?><p><?= S::e($r) ?></p><?php endforeach; ?></div>
  </div>
<?php endforeach; ?>
<?php endforeach; ?>
</details>
<?php endif; ?>
<?php if ((int)$h['moze_zmazat'] === 1 && !$kopia): ?>
<details class="blok">
  <summary><?= \Hsh\Jadro\Ikona::svg('kos') ?><?= T::t('stolove_hry.zmazat') ?></summary>
<?php if ($d['zaklad'] === null && $d['rozsirenia'] !== []): ?>
  <p class="upozornenie"><?= T::t('stolove_hry.chyba_zmaz_rozsirenia') ?></p>
<?php else: ?>
  <p><?= T::t('stolove_hry.zmazat_popis') ?></p>
  <form method="post">
    <?= $d['csrf_pole'] ?>
    <input type="hidden" name="akcia" value="zmazat">
    <p><label for="kod2fa"><?= T::t('nastavenie_2fa.pole_kod') ?></label>
      <input id="kod2fa" name="kod2fa" type="text" inputmode="numeric" maxlength="7" autocomplete="one-time-code" required></p>
    <p><button type="submit"><?= \Hsh\Jadro\Ikona::svg('kos') ?><?= T::t('jadro.akcia.zmazat') ?></button></p>
  </form>
<?php endif; ?>
</details>
<?php endif; ?>