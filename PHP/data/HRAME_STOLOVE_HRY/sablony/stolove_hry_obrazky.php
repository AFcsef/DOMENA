<?php
declare(strict_types=1);
use Hsh\Jadro\Ikona;
use Hsh\Jadro\Sablona as S;
use Hsh\Jadro\Texty as T;
use Hsh\StoloveHry\Subory;
/** @var array<string,mixed> $data */
// galéria obrázkov hry; priradené položkám sekcií sa tu neopakujú
$vSekciach = \array_column($data['polozky'], 'obrazok');
$obrazky = \array_values(\array_filter($data['prilohy'], static fn(array $r): bool => $r['druh'] === 'obrazok' && !\in_array($r['cesta'], $vSekciach, true)));
\usort($obrazky, static fn(array $a, array $b): int => (int)$b['hlavny'] <=> (int)$a['hlavny']);
$vlastne = \array_values(\array_filter($obrazky, static fn(array $r): bool => \str_starts_with((string)$r['cesta'], '/')));
// „Spravovať“ len na stránke hry (nie v náhľade editora) tomu, kto smie hru upraviť
$spravovat = ($d['sablona'] ?? '') === 'stolove_hry_hra' && !empty($d['prihlaseny']) && (int)($data['hra']['moze_upravit'] ?? 0) === 1;
?>
<?php if ($vlastne !== []): ?>
<section class="gal" data-galeria data-pocet="<?= T::t('stolove_hry.obrazky_rozsah', ['od' => '{od}', 'do' => '{do}', 'spolu' => '{spolu}']) ?>" data-zavriet="<?= T::t('stolove_hry.obrazky_zavriet') ?>" data-predosly="<?= T::t('stolove_hry.obrazky_predosly') ?>" data-dalsi="<?= T::t('stolove_hry.obrazky_dalsi') ?>">
  <div class="gal-hlava blok">
    <h2><?= T::t('stolove_hry.obrazky') ?></h2>
<?php if ($spravovat): ?>
    <?= \Hsh\Jadro\Riadok::odkazUpravit('/HRAME_STOLOVE_HRY/stolove_hry/uprava.php?id=' . (int)$data['hra']['id'] . '&cast=obrazky#obrazky') ?>
<?php endif; ?>
    <span class="gal-pocet drobne" hidden></span>
    <button type="button" class="ikonove gal-spat" title="<?= T::t('stolove_hry.obrazky_predosly') ?>" aria-label="<?= T::t('stolove_hry.obrazky_predosly') ?>" hidden><?= Ikona::svg('predosla') ?></button>
    <button type="button" class="ikonove gal-dalej" title="<?= T::t('stolove_hry.obrazky_dalsi') ?>" aria-label="<?= T::t('stolove_hry.obrazky_dalsi') ?>" hidden><?= Ikona::svg('dalsia') ?></button>
  </div>
  <div class="gal-okno">
    <ul class="gal-pas">
<?php foreach ($vlastne as $i => $o): $uloz = \str_starts_with((string)$o['cesta'], Subory::ADRESA); ?>
      <li data-i="<?= $i ?>"><a href="<?= S::e((string)$o['cesta'] . ($uloz ? '&v=1' : '')) ?>" title="<?= T::t('stolove_hry.obrazky_zvacsit') ?>" draggable="false"><img src="<?= S::e(Subory::nahladAdresa((string)$o['cesta'])) ?>" alt="<?= S::e($o['nazov']) ?>" loading="lazy" draggable="false"></a></li>
<?php endforeach; ?>
    </ul>
  </div>
  <p class="gal-bodky" aria-hidden="true" hidden></p>
</section>
<?php endif; ?>
<?php foreach ($obrazky as $o): if (!\str_starts_with((string)$o['cesta'], '/')): ?>
<p><?= S::externyOdkaz((string)$o['cesta'], S::e($o['nazov'])) ?></p>
<?php endif; endforeach; ?>
