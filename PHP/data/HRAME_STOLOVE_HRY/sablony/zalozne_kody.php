<?php
declare(strict_types=1);
use Hsh\Jadro\Sablona as S;
use Hsh\Jadro\Texty as T;
/** @var array<string,mixed> $d */
?>
<h1><?= T::t('zalozne_kody.nadpis') ?></h1>
<p class="drobne"><?= T::t('sprievodca.krok', ['krok' => 4, 'spolu' => 4]) ?></p>
<section class="blok">
<h2><?= T::t('zalozne_kody.krok') ?></h2>
<p><strong><?= T::t('zalozne_kody.dolezite') ?></strong> <?= T::t('zalozne_kody.popis') ?></p>
<ul class="zalozne-kody">
<?php foreach ($d['kody'] as $kod): ?>
  <li><code><?= S::e($kod) ?></code></li>
<?php endforeach; ?>
</ul>
<form method="get" action="/HRAME_STOLOVE_HRY/index.php">
  <p><label><input type="checkbox" required> <?= T::t('zalozne_kody.potvrdenie') ?></label></p>
  <p><button type="submit"><?= \Hsh\Jadro\Ikona::svg('dalsia') ?><?= T::t('zalozne_kody.pokracovat') ?></button></p>
</form>
</section>
