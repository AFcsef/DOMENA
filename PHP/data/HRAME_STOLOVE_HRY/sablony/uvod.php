<?php
declare(strict_types=1);
use Hsh\Jadro\Sablona as S;
use Hsh\Jadro\Texty as T;
/** @var array<string,mixed> $d */
?>
<h1><?= T::t('uvod.nadpis') ?></h1>
<p><?= T::t('uvod.text') ?></p>
<p class="drobne">
<?php if ($d['predchadzajuce_prihlasenie'] !== null): ?>
  <?= T::t('uvod.naposledy', ['cas' => $d['predchadzajuce_prihlasenie']]) ?>
<?php else: ?>
  <?= T::t('uvod.prve_prihlasenie') ?>
<?php endif; ?>
</p>
<?php if (empty($d['dvojfaktor_zapnuty'])): ?>
<p class="upozornenie" role="status"><?= $d['cakajuce_roly'] !== '' ? T::t('profil.rola_obmedzena', ['rola' => $d['cakajuce_roly']]) : T::t('uvod.upozornenie_2fa') ?> <a href="/HRAME_STOLOVE_HRY/nastavenie_2fa.php"><?= T::t('nastavenie_2fa.tlacidlo') ?></a></p>
<?php endif; ?>
<?php if (!empty($d['prava'])): ?>
<h2><?= T::t('uvod.prava_nadpis') ?></h2>
<ul>
<?php foreach ($d['prava'] as $pravo): ?>
  <li><?= S::e($pravo) ?></li>
<?php endforeach; ?>
</ul>
<?php endif; ?>