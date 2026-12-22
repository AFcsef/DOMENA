<?php
declare(strict_types=1);
use Hsh\Jadro\Sablona as S;
use Hsh\Jadro\Texty as T;
/** @var array<string,mixed> $d */
?>
<h1><?= T::t('zalozne_kody.nadpis') ?></h1>
<p><strong><?= T::t('zalozne_kody.dolezite') ?></strong> <?= T::t('zalozne_kody.popis') ?></p>
<ul class="zalozne-kody">
<?php foreach ($d['kody'] as $kod): ?>
  <li><code><?= S::e($kod) ?></code></li>
<?php endforeach; ?>
</ul>
<p><a href="/HRAME_STOLOVE_HRY/index.php"><?= T::t('zalozne_kody.pokracovat') ?></a></p>