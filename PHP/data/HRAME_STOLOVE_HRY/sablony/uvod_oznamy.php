<?php
declare(strict_types=1);
use Hsh\Jadro\Texty as T;
/** @var array<string,mixed> $d */
// upozornenia k účtu na úvode (aj keď je úvodom hlavná stránka modulu)
$u = $d['uvod'] ?? $d;
?>
<?php if (!empty($d['prihlaseny'])): ?>
<?php if (empty($u['dvojfaktor_zapnuty'])): ?>
<p class="upozornenie" role="status"><?= $u['cakajuce_roly'] !== '' ? T::t('profil.rola_obmedzena', ['rola' => $u['cakajuce_roly']]) : T::t('uvod.upozornenie_2fa') ?> <a href="/HRAME_STOLOVE_HRY/nastavenie_2fa.php"><?= T::t('nastavenie_2fa.tlacidlo') ?></a></p>
<?php endif; ?>
<?php if (!empty($u['zariadenia'])): ?>
<section class="blok" role="status">
  <h2><?= T::t('prihlasenie.inde_nadpis') ?></h2>
<?php $zariadenia = $u['zariadenia']; $sPonechat = true; require __DIR__ . '/prihlasenia.php'; ?>
</section>
<?php endif; ?>
<p class="drobne naposledy">
<?php if ($u['predchadzajuce_prihlasenie'] !== null): ?>
  <?= T::t('uvod.naposledy', ['cas' => $u['predchadzajuce_prihlasenie']]) ?>
<?php else: ?>
  <?= T::t('uvod.prve_prihlasenie') ?>
<?php endif; ?>
</p>
<?php endif; ?>