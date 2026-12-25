<?php
declare(strict_types=1);
use Hsh\Jadro\Sablona as S;
use Hsh\Jadro\Texty as T;
use Hsh\StoloveHry\Hra;
/** @var array<string,mixed> $data */
// Obsah stránky hry. Rovnaký súbor kreslí stránku hry aj náhľad v editore.
$h = $data['hra'];
$hraci = Hra::rozsah($h['hraci_od'], $h['hraci_do']);
$minuty = Hra::rozsah($h['minuty_od'], $h['minuty_do']);
$czsk = $h['czsk_stav'] === 'vydane' ? (string)($h['rok_czsk'] ?? '') : T::text(Hra::CZSK[$h['czsk_stav']]);
// prológ (odsek celý v úvodzovkách) sa píše kurzívou; rovnaké pravidlo má náhľad v editore (stolove_hry.js)
$prology = static fn(string $text): string => (string)\preg_replace('/^[ \t]*(„[^„“\r\n]+“)[ \t\r]*$/mu', '<span class="sh-prolog">$1</span>', S::e($text));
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
<?php
// druhy sú štítky nad parametrami
$druhy = \array_column($data['druhy'], 'nazov');
unset($udaje['stolove_hry.pole.druhy']);
if (empty($bezObrazkov)) {
    require __DIR__ . '/stolove_hry_obrazky.php';
}
?>
  <section class="blok">
    <h2><?= T::t('stolove_hry.parametre') ?></h2>
<?php if ($druhy !== []): ?>
    <p class="sh-druhy-stitky"><?php foreach ($druhy as $n): ?><span><?= S::e($n) ?></span> <?php endforeach; ?></p>
<?php endif; ?>
    <dl class="sh-parametre">
<?php foreach ($udaje as $kluc => $hodnota): ?>
<?php if ($hodnota !== ''): ?>
      <div><dt><?= T::t($kluc) ?></dt><dd><?= S::e($hodnota) ?></dd></div>
<?php endif; ?>
<?php endforeach; ?>
    </dl>
  </section>
  <section class="blok sh-popis"<?= (string)$h['popis'] === '' ? ' hidden' : '' ?>>
    <h2><?= \Hsh\Jadro\Ikona::svg('popis_hry') ?><?= T::t('stolove_hry.pole.popis') ?></h2>
    <p data-nahlad="popis"><?= $prology((string)$h['popis']) ?></p>
  </section>
<?php foreach ($data['sekcie'] as $s): ?>
  <section class="blok">
    <h2><?= S::e($s['nadpis']) ?></h2>
<?php if ((string)$s['uvod'] !== ''): ?>
    <p class="sh-text"><?= $prology((string)$s['uvod']) ?></p>
<?php endif; ?>
    <div class="sh-sekcia<?= (int)$s['stlpce'] === 2 ? ' dva' : '' ?><?= (int)$s['obrazok_vedla'] === 1 ? ' vedla' : '' ?>">
<?php foreach ($data['polozky'] as $i): ?>
<?php if ((int)$i['id_sekcie'] === (int)$s['id']): ?>
      <div class="sh-polozka">
<?php if (\str_starts_with((string)$i['obrazok'], '/')): ?>
        <img src="<?= S::e(\Hsh\StoloveHry\Subory::nahladAdresa((string)$i['obrazok'])) ?>" alt="" loading="lazy">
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
    <h2><?= \Hsh\Jadro\Ikona::svg('obsah_balenia') ?><?= T::t('stolove_hry.obsah') ?></h2>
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
    <ul class="sh-odkazy">
<?php foreach ($odkazy as $o): ?>
      <li><?php
// celý riadok je odkaz, šípka na konci to naznačuje
$ikona = 'sipka';
\ob_start();
require __DIR__ . '/ikona.php';
$popis = '<span>' . S::e($o['nazov']) . ((string)$o['jazyk'] !== '' ? ' (' . S::e($o['jazyk']) . ')' : '') . '</span>' . \ob_get_clean();
echo \str_starts_with((string)$o['cesta'], '/') ? '<a href="' . S::e($o['cesta']) . '">' . $popis . '</a>' : S::externyOdkaz((string)$o['cesta'], $popis);
?></li>
<?php endforeach; ?>
    </ul>
  </section>
<?php endforeach; ?>
</div>