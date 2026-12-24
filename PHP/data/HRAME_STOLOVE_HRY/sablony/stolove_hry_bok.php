<?php
declare(strict_types=1);
use Hsh\Jadro\Sablona as S;
use Hsh\Jadro\Texty as T;
/** @var array<string,mixed> $d */
/** @var int $id */
// bočný stĺpec: rozšírenia hry; na stránke rozšírenia aj cesta späť na základnú hru a ostatné rozšírenia
$zaklad = $d['zaklad'];
$nazovZakladu = $zaklad === null ? (string)$d['data']['hra']['nazov'] : (string)$zaklad['nazov'];
?>
<aside class="sh-bocny">
<?php if ($zaklad !== null): ?>
  <p class="blok sh-kzakladu"><a href="/HRAME_STOLOVE_HRY/stolove_hry/hra.php?id=<?= (int)$zaklad['id_hry'] ?>"><span aria-hidden="true">&#8592;</span> <?= T::t('stolove_hry.spat_na_zaklad', ['hra' => $zaklad['nazov']]) ?></a></p>
<?php endif; ?>
<?php if ($d['rozsirenia'] !== []): ?>
  <section class="blok">
    <h2><?= T::t('stolove_hry.rozsirenia') ?> <span class="stitok zeleny"><?= \count($d['rozsirenia']) ?></span></h2>
    <ul class="sh-rozsirenia">
<?php foreach ($d['rozsirenia'] as $r): ?>
<?php
// názov bez opakovaného názvu základnej hry; „N.rozšírenie“ ide do druhého riadku
$nazov = (string)$r['nazov'];
if (\str_starts_with($nazov, $nazovZakladu)) {
    $nazov = (string)\preg_replace('/^[\s:–—-]+/u', '', \substr($nazov, \strlen($nazovZakladu))) ?: (string)$r['nazov'];
}
$poradie = '';
if (\preg_match('/^(\d+\.\s*rozšírenie)\s+(.+)$/u', $nazov, $m) === 1) {
    [$poradie, $nazov] = [$m[1], $m[2]];
}
?>
      <li>
        <a href="/HRAME_STOLOVE_HRY/stolove_hry/hra.php?id=<?= (int)$r['id_hry'] ?>"<?= (int)$r['id_hry'] === $id ? ' aria-current="page"' : '' ?>>
<?php if (\str_starts_with((string)$r['obrazok'], '/')): ?>
          <img src="<?= S::e($r['obrazok']) ?>" alt="" loading="lazy">
<?php else: ?>
          <span class="sh-mini sh-farba<?= (int)$r['id_hry'] % 6 ?>" aria-hidden="true"><?= S::e(\mb_strtoupper(\mb_substr($nazov, 0, 1))) ?></span>
<?php endif; ?>
<?php if ($poradie !== ''): ?>
          <span><?= S::e($poradie) ?></span>
<?php endif; ?>
          <strong><?= S::e($nazov) ?></strong>
<?php if ($r['rok'] !== null): ?>
          <span class="drobne">(<?= (int)$r['rok'] ?>)</span>
<?php endif; ?>
        </a>
      </li>
<?php endforeach; ?>
    </ul>
  </section>
<?php endif; ?>
</aside>
