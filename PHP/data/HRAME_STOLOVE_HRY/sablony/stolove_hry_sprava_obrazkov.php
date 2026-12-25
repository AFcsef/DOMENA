<?php
declare(strict_types=1);
use Hsh\Jadro\Ikona;
use Hsh\Jadro\Sablona as S;
use Hsh\Jadro\Texty as T;
use Hsh\StoloveHry\Subory;
/** @var array<string,mixed> $d */
// správa obrázkov v editore hry: poradie ťahaním alebo šípkami (prvý je titulný), pridanie viacerých naraz, zmazanie
$vSekciach = \array_column($data['polozky'], 'obrazok');
$obr = \array_values(\array_filter($data['prilohy'], static fn(array $r): bool => $r['druh'] === 'obrazok' && !\in_array($r['cesta'], $vSekciach, true)));
\usort($obr, static fn(array $a, array $b): int => (int)$b['hlavny'] <=> (int)$a['hlavny']);
$ids = \array_map(static fn(array $r): int => (int)$r['id'], $obr);
$vymena = static function (int $i, int $j) use ($ids): string {
    $n = $ids;
    [$n[$i], $n[$j]] = [$n[$j], $n[$i]];
    return \implode(',', $n);
};
?>
<details class="<?= $trieda(['prilohy']) ?>" id="obrazky"<?= $d['cast'] === 'obrazky' ? ' open' : '' ?>>
<?php
$male = '';
foreach ($obr as $r) {
    if (\str_starts_with((string)$r['cesta'], '/')) {
        $male .= '<img src="' . S::e(Subory::nahladAdresa((string)$r['cesta'])) . '" alt="' . S::e($r['nazov']) . '" loading="lazy">';
    }
}
$hlava('stolove_hry.obrazky_hry', [], $male);
?>
<p class="drobne"><?= T::t('stolove_hry.obrazky_spolu', ['pocet' => \count($obr)]) ?></p>
<p class="drobne"><?= T::t('stolove_hry.obrazky_popis') ?> <?= T::t('stolove_hry.obrazky_velkost', ['velkost' => Subory::najviac()]) ?></p>
<ul class="so" data-poradie-obrazkov>
<?php foreach ($obr as $i => $r): ?>
  <li class="so-karta" data-id="<?= (int)$r['id'] ?>">
    <div class="so-obr"><?php if (\str_starts_with((string)$r['cesta'], '/')): ?><img src="<?= S::e(Subory::nahladAdresa((string)$r['cesta'])) ?>" alt="<?= S::e($r['nazov']) ?>" title="<?= S::e($r['nazov']) ?>" loading="lazy" draggable="false"><?php else: ?><span><?= S::e($r['nazov']) ?></span><?php endif; ?></div>
    <div class="so-riadok">
      <span class="rm-uchop" aria-hidden="true"><svg class="ikona" viewBox="0 0 24 24" focusable="false"><path d="M9 6h.01M9 12h.01M9 18h.01M15 6h.01M15 12h.01M15 18h.01"/></svg></span>
<?php if ($i === 0): ?>
      <span class="stitok"><?= T::t('stolove_hry.titulny') ?></span>
<?php else: ?>
      <span class="drobne"><?= T::t('stolove_hry.obrazok_cislo', ['n' => $i + 1]) ?></span>
<?php endif; ?>
      <?php $zmazatObrazok((int)$r['id']); ?>
    </div>
    <div class="so-sipky">
<?php foreach ([-1 => ['&#8592;', 'stolove_hry.hore'], 1 => ['&#8594;', 'stolove_hry.dole']] as $smer => [$znak, $kluc]): $j = $i + $smer; ?>
      <form method="post" action="<?= S::e($adresa) ?>"><?= $skryte('obrazky_poradie', 'obrazky') ?><input type="hidden" name="poradie" value="<?= isset($ids[$j]) ? $vymena($i, $j) : '' ?>"><button type="submit" class="ikonove" title="<?= T::t($kluc) ?>" aria-label="<?= T::t($kluc) ?>: <?= S::e($r['nazov']) ?>"<?= isset($ids[$j]) ? '' : ' disabled' ?>><?= $znak ?></button></form>
<?php endforeach; ?>
    </div>
  </li>
<?php endforeach; ?>
  <li class="so-pridat">
    <form method="post" action="<?= S::e($adresa) ?>" enctype="multipart/form-data" data-pridat-obrazky data-chyba="<?= T::t('stolove_hry.chyba_subor', ['velkost' => Subory::najviac()]) ?>">
      <?= $skryte('obrazky_pridat', 'obrazky') ?>
      <label><?= Ikona::svg('pridat') ?><strong><?= T::t('stolove_hry.obrazky_pridat') ?></strong><span class="drobne"><?= T::t('stolove_hry.obrazky_pustit') ?></span>
        <input type="file" name="subory[]" multiple required accept=".jpg,.jpeg,.jfif,.png,.gif,.webp"></label>
      <button type="submit"><?= T::t('jadro.akcia.pridat') ?></button>
    </form>
  </li>
</ul>
<form method="post" action="<?= S::e($adresa) ?>" data-poradie-form hidden><?= $skryte('obrazky_poradie', 'obrazky') ?><input type="hidden" name="poradie"></form>
</details>
