<?php
declare(strict_types=1);
use Hsh\Jadro\Sablona as S;
use Hsh\Jadro\Texty as T;
use Hsh\StoloveHry\Hra;
/** @var array<string,mixed> $data */
// Obsah stránky hry. Rovnaký súbor kreslí stránku hry aj náhľad v editore.
$h = $data['hra'];
$obrazky = \array_values(\array_filter($data['prilohy'], static fn(array $r): bool => $r['druh'] === 'obrazok'));
// obrázky priradené položkám sekcií sa v hornej galérii neopakujú
$obrazky = \array_values(\array_filter($obrazky, static fn(array $r): bool => !\in_array($r['cesta'], \array_column($data['polozky'], 'obrazok'), true)));
\usort($obrazky, static fn(array $a, array $b): int => (int)$b['hlavny'] <=> (int)$a['hlavny']);
$hraci = Hra::rozsah($h['hraci_od'], $h['hraci_do']);
$minuty = Hra::rozsah($h['minuty_od'], $h['minuty_do']);
$czsk = $h['czsk_stav'] === 'vydane' ? (string)($h['rok_czsk'] ?? '') : T::text(Hra::CZSK[$h['czsk_stav']]);
$udaje = [
    'stolove_hry.pole.typ' => T::text(Hra::TYPY[(int)$h['typ']]),
    'stolove_hry.pole.druhy' => \implode(', ', \array_column($data['druhy'], 'nazov')),
    'stolove_hry.pole.hraci' => $hraci,
    'stolove_hry.pole.minuty' => $minuty === '' ? '' : $minuty . ' ' . T::text('stolove_hry.min'),
    'stolove_hry.pole.nahoda' => $h['nahoda'] === null ? T::text('stolove_hry.neuvedene') : (int)$h['nahoda'] . '/5',
    'stolove_hry.pole.vek' => $h['vek_od'] === null ? '' : (int)$h['vek_od'] . '+',
    'stolove_hry.pole.vydavatelia' => (string)$h['vydavatelia'],
    'stolove_hry.pole.autori' => (string)$h['autori'],
    'stolove_hry.pole.rok_originalu' => Hra::rozsah($h['rok_originalu'], $h['rok_originalu_do']),
    'stolove_hry.pole.rok_czsk' => $czsk,
];
?>
<div class="sh-karta">
<?php if ($obrazky !== []): ?>
  <div class="sh-obrazky">
<?php foreach ($obrazky as $o): ?>
<?php if (\str_starts_with((string)$o['cesta'], '/')): ?>
    <img src="<?= S::e($o['cesta']) ?>" alt="<?= S::e($o['nazov']) ?>" loading="lazy">
<?php else: ?>
    <p><?= S::externyOdkaz((string)$o['cesta'], S::e($o['nazov'])) ?></p>
<?php endif; ?>
<?php endforeach; ?>
  </div>
<?php endif; ?>
  <section class="blok">
    <h2><?= T::t('stolove_hry.parametre') ?></h2>
    <dl class="udaje">
<?php foreach ($udaje as $kluc => $hodnota): ?>
<?php if ($hodnota !== ''): ?>
      <dt><?= T::t($kluc) ?></dt><dd><?= S::e($hodnota) ?></dd>
<?php endif; ?>
<?php endforeach; ?>
    </dl>
  </section>
  <section class="blok sh-popis"<?= (string)$h['popis'] === '' ? ' hidden' : '' ?>>
    <h2><?= T::t('stolove_hry.pole.popis') ?></h2>
    <p data-nahlad="popis"><?= S::e($h['popis']) ?></p>
  </section>
<?php foreach ($data['sekcie'] as $s): ?>
  <section class="blok">
    <h2><?= S::e($s['nadpis']) ?></h2>
<?php if ((string)$s['uvod'] !== ''): ?>
    <p class="sh-text"><?= S::e($s['uvod']) ?></p>
<?php endif; ?>
    <div class="sh-sekcia<?= (int)$s['stlpce'] === 2 ? ' dva' : '' ?>">
<?php foreach ($data['polozky'] as $i): ?>
<?php if ((int)$i['id_sekcie'] === (int)$s['id']): ?>
      <div class="sh-polozka">
<?php if (\str_starts_with((string)$i['obrazok'], '/')): ?>
        <img src="<?= S::e($i['obrazok']) ?>" alt="" loading="lazy">
<?php endif; ?>
<?php if ((string)$i['nazov'] !== ''): ?>
        <h3><?= S::e($i['nazov']) ?></h3>
<?php endif; ?>
        <p class="sh-text"><?= S::e($i['text']) ?></p>
      </div>
<?php endif; ?>
<?php endforeach; ?>
    </div>
  </section>
<?php endforeach; ?>
<?php if ($data['komponenty'] !== []): ?>
  <section class="blok">
    <h2><?= T::t('stolove_hry.obsah') ?></h2>
    <ul class="sh-obsah">
<?php foreach (Hra::strom($data['komponenty']) as $k): ?>
      <li class="<?= $k['druh'] === 'nadpis' ? 'nadpis' : ((int)$k['uroven'] === 1 ? 'pod' : '') ?>"><span class="pocet"><?= $k['pocet'] === null ? '' : (int)$k['pocet'] . ((int)$k['viac_nez'] === 1 ? '+' : '') ?></span> <?= S::e($k['nazov']) ?></li>
<?php endforeach; ?>
    </ul>
  </section>
<?php endif; ?>
<?php
// odkazy, videá a súbory: spolu podľa vlastného nadpisu, bez neho podľa druhu
$skupiny = [];
foreach (\array_keys(Hra::DRUHY_PRILOH) as $druh) {
    foreach ($data['prilohy'] as $r) {
        if ($druh !== 'obrazok' && $r['druh'] === $druh) {
            $skupiny[(string)($r['skupina'] ?? '') !== '' ? (string)$r['skupina'] : T::text(Hra::DRUHY_PRILOH[$druh])][] = $r;
        }
    }
}
?>
<?php foreach ($skupiny as $nadpis => $odkazy): ?>
  <section class="blok">
    <h2><?= S::e($nadpis) ?></h2>
    <ul>
<?php foreach ($odkazy as $o): ?>
      <li><?php $popis = S::e($o['nazov']) . ((string)$o['jazyk'] !== '' ? ' (' . S::e($o['jazyk']) . ')' : ''); echo \str_starts_with((string)$o['cesta'], '/') ? '<a href="' . S::e($o['cesta']) . '">' . $popis . '</a>' : S::externyOdkaz((string)$o['cesta'], $popis); ?></li>
<?php endforeach; ?>
    </ul>
  </section>
<?php endforeach; ?>
<?php foreach ([1 => 'stolove_hry.rozsirenia', 0 => 'stolove_hry.patri_k'] as $smer => $kluc): ?>
<?php $vazby = \array_filter($data['vazby'], static fn(array $r): bool => (int)$r['smer'] === $smer); ?>
<?php if ($vazby !== []): ?>
  <section class="blok">
    <h2><?= T::t($kluc) ?></h2>
    <ul>
<?php foreach ($vazby as $v): ?>
      <li><a href="/HRAME_STOLOVE_HRY/stolove_hry/hra.php?id=<?= (int)$v['id_hry'] ?>"><?= S::e($v['nazov']) ?></a><?= $v['rok'] === null ? '' : ' (' . (int)$v['rok'] . ')' ?></li>
<?php endforeach; ?>
    </ul>
  </section>
<?php endif; ?>
<?php endforeach; ?>
</div>