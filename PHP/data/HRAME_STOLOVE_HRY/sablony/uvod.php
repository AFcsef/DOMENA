<?php
declare(strict_types=1);
use Hsh\Jadro\Texty as T;
/** @var array<string,mixed> $d */
?>
<section class="uvitanie blok">
  <h1><?= T::t('uvod.nadpis') ?></h1>
  <p><?= T::t('uvod.text') ?></p>
</section>
<?php if (!empty($d['prihlaseny'])): ?>
<?php if (empty($d['dvojfaktor_zapnuty'])): ?>
<p class="upozornenie" role="status"><?= $d['cakajuce_roly'] !== '' ? T::t('profil.rola_obmedzena', ['rola' => $d['cakajuce_roly']]) : T::t('uvod.upozornenie_2fa') ?> <a href="/HRAME_STOLOVE_HRY/nastavenie_2fa.php"><?= T::t('nastavenie_2fa.tlacidlo') ?></a></p>
<?php endif; ?>
<p class="drobne naposledy">
<?php if ($d['predchadzajuce_prihlasenie'] !== null): ?>
  <?= T::t('uvod.naposledy', ['cas' => $d['predchadzajuce_prihlasenie']]) ?>
<?php else: ?>
  <?= T::t('uvod.prve_prihlasenie') ?>
<?php endif; ?>
</p>
<?php endif; ?>