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
<?php
// doplnky (žetóny, figúrky) nie sú rozšírenia: majú vlastný blok a do počtu sa nerátajú
$jeDoplnok = static fn(array $r): bool => (int)$r['typ'] === 4;
$rozsirenia = \array_values(\array_filter($d['rozsirenia'], static fn(array $r): bool => !$jeDoplnok($r)));
$doplnky = \array_values(\array_filter($d['rozsirenia'], $jeDoplnok));
?>
<?php if ($rozsirenia !== []): ?>
  <section class="blok">
    <h2 class="sh-nadpis-roz" aria-label="<?= T::t('stolove_hry.rozsirenia') ?>"><?php $typ = 2; $popisZnacky = 'stolove_hry.rozsirenia'; require __DIR__ . '/stolove_hry_znacka.php'; ?> <span class="stitok zeleny"><?= \count($rozsirenia) ?></span></h2>
<?php $zoznam = $rozsirenia; $teraz = $id; require __DIR__ . '/stolove_hry_rozsirenia.php'; ?>
  </section>
<?php endif; ?>
<?php if ($doplnky !== []): ?>
  <section class="blok">
    <h2 class="sh-nadpis-roz"><?= T::t('stolove_hry.doplnky') ?> <span class="stitok zeleny"><?= \count($doplnky) ?></span></h2>
<?php $zoznam = $doplnky; $teraz = $id; require __DIR__ . '/stolove_hry_rozsirenia.php'; ?>
  </section>
<?php endif; ?>
</aside>
