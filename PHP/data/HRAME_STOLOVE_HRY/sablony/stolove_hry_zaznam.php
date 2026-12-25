<?php
declare(strict_types=1);
use Hsh\Jadro\Sablona as S;
use Hsh\Jadro\Texty as T;
/** @var array<string,mixed> $h */
// Kto a kedy hru vytvoril, upravil a schválil; databáza tieto údaje vracia len oprávneným.
if (($h['vytvorene'] ?? null) === null) {
    return;
}
?>
<section class="blok sh-zaznam">
  <h2><?= T::t('stolove_hry.zaznam.nadpis') ?></h2>
  <dl class="udaje sh-zaznam">
<?php foreach (['vytvoril' => 'vytvorene', 'upravil' => 'upravene', 'schvalil' => 'schvalene'] as $kto => $kedy): ?>
<?php if ($h[$kedy] !== null && ($kto === 'vytvoril' || $h[$kto] !== null)): ?>
    <dt><?= T::t(\Hsh\StoloveHry\Hra::ZAZNAM[$kto]) ?></dt><dd><?= S::e($h[$kto] ?? '-') ?>, <?= S::e(\date('j. n. Y H:i', (int)\strtotime((string)$h[$kedy]))) ?></dd>
<?php endif; ?>
<?php endforeach; ?>
  </dl>
</section>