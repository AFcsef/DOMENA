<?php
declare(strict_types=1);
use Hsh\Jadro\Sablona as S;
use Hsh\Jadro\Texty as T;
/** @var array<string,mixed> $d */
// kto hru má a kto ju chce; prázdne sa nezobrazuje
if (($d['zbierky'] ?? []) === []) {
    return;
}
?>
<section class="blok sh-zbierka">
  <h2><?= T::t('stolove_hry.zbierka_nadpis') ?></h2>
<?php foreach (['mam' => 'stolove_hry.zbierka_maju', 'chcem' => 'stolove_hry.zbierka_chcu'] as $pole => $kluc):
    $ludia = \array_filter($d['zbierky'], static fn(array $r): bool => (int)$r[$pole] === 1);
    if ($ludia === []) { continue; } ?>
  <h3><?= T::t($kluc, ['pocet' => \count($ludia)]) ?></h3>
  <ul>
<?php foreach ($ludia as $o): ?>
    <li><span class="av av<?= (int)$o['id'] % 6 ?>" aria-hidden="true"><?= S::e(\mb_strtoupper(\mb_substr((string)$o['meno'], 0, 1))) ?></span><?= S::e($o['meno']) ?></li>
<?php endforeach; ?>
  </ul>
<?php endforeach; ?>
  <p class="drobne"><?= T::t('stolove_hry.zbierka_popis') ?></p>
</section>