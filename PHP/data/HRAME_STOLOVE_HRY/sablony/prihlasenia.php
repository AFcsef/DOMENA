<?php
declare(strict_types=1);
use Hsh\Jadro\Sablona as S;
use Hsh\Jadro\Texty as T;
/** @var array<string,mixed> $d */
/** @var list<array<string,mixed>> $zariadenia */
/** @var bool $sPonechat */
?>
<ul class="zariadenia">
<?php foreach ($zariadenia as $z): ?>
  <li>
    <strong><?= (string)$z['popis'] === '' ? T::t('prihlasenie.nezname') : S::e($z['popis']) ?></strong>
<?php if ((int)$z['aktualne'] === 1): ?> <span class="stitok zeleny"><?= T::t('prihlasenie.toto') ?></span><?php endif; ?>
<?php if ((int)$z['trvale'] === 1): ?> <span class="stitok"><?= T::t('prihlasenie.trvale_stitok') ?></span><?php endif; ?>
    <br><span class="drobne"><?= T::t('prihlasenie.casy', ['od' => $z['od'], 'naposledy' => $z['naposledy']]) ?></span>
  </li>
<?php endforeach; ?>
</ul>
<?php if (\count($zariadenia) > 1): ?>
<form method="post" action="/HRAME_STOLOVE_HRY/prihlasenia.php" class="zariadenia-akcie">
  <?= $d['csrf_pole'] ?>
<?php if ($sPonechat): ?>
  <input type="hidden" name="spat" value="<?= S::e($_SERVER['REQUEST_URI'] ?? '') ?>">
  <button type="submit" name="akcia" value="ponechat" class="druhe"><?= \Hsh\Jadro\Ikona::svg('aktivna') ?><?= T::t('prihlasenie.inde_ponechat') ?></button>
<?php endif; ?>
  <button type="submit" name="akcia" value="odhlasit"><?= \Hsh\Jadro\Ikona::svg('odhlasit') ?><?= T::t('prihlasenie.inde_odhlasit') ?></button>
</form>
<?php endif; ?>
