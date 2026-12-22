<?php
declare(strict_types=1);
use Hsh\Jadro\Sablona as S;
use Hsh\Jadro\Texty as T;
/** @var array<string,mixed> $d */
?>
<h1><?= T::t('nastavenie_2fa.nadpis') ?></h1>
<?php if (!empty($d['vyzva'])): ?>
<p class="upozornenie" role="status"><?= S::e($d['vyzva']) ?></p>
<?php endif; ?>
<p><?= T::t('nastavenie_2fa.uvod') ?></p>
<ol>
  <li><?= T::t('nastavenie_2fa.krok1') ?></li>
  <li><?= T::t('nastavenie_2fa.krok2') ?>
    <p class="kluc"><code><?= S::e($d['tajomstvo']['formatovane']) ?></code></p>
    <p class="drobne"><?= T::t('nastavenie_2fa.kluc_upozornenie') ?> <code><?= S::e($d['tajomstvo']['uri']) ?></code></p>
  </li>
  <li><?= T::t('nastavenie_2fa.krok3') ?></li>
</ol>
<?php if (!empty($d['chyba'])): ?>
<p class="chyba" role="alert"><?= S::e($d['chyba']) ?></p>
<?php endif; ?>
<form method="post" action="/HRAME_STOLOVE_HRY/nastavenie_2fa.php" autocomplete="off">
  <?= $d['csrf_pole'] ?>
  <p>
    <label for="kod"><?= T::t('nastavenie_2fa.pole_kod') ?></label>
    <input id="kod" name="kod" type="text" inputmode="numeric" pattern="[0-9 ]{6,7}" maxlength="7" required autocomplete="one-time-code">
  </p>
  <p><button type="submit"><?= T::t('nastavenie_2fa.tlacidlo') ?></button></p>
</form>
<?php if (!empty($d['mozno_odlozit'])): ?>
<p><a href="/HRAME_STOLOVE_HRY/index.php"><?= T::t('nastavenie_2fa.neskor') ?></a></p>
<?php endif; ?>
