<?php
declare(strict_types=1);
use Hsh\Jadro\Ikona;
use Hsh\Jadro\Sablona as S;
use Hsh\Jadro\Texty as T;
/** @var array<string,mixed> $d */
$cesta = '/HRAME_STOLOVE_HRY/stolove_hry/';
$adresa = $cesta . 'ziadosti.php?cast=' . $d['cast'];
$datum = static fn(string $k): string => \date('j. n. Y H:i', (int)\strtotime($k));
$x = $d['detail'];
?>
<h1><?= S::e($d['nadpis']) ?></h1>
<?php if (!empty($d['hlaska'])): ?>
<p class="hlaska" role="status"><?= S::e($d['hlaska']) ?></p>
<?php endif; ?>
<?php if (!empty($d['chyba'])): ?>
<p class="chyba" role="alert"><?= S::e($d['chyba']) ?></p>
<?php endif; ?>
<?php if ($d['cast'] === 'upravy'): ?>
<section class="blok">
  <ul class="sh-ziadosti">
<?php foreach ($d['zoznam'] as $r): ?>
    <li><a href="<?= $cesta . ($d['priamo'] ? 'uprava.php' : 'hra.php') ?>?id=<?= (int)$r['id'] ?>"><?= Ikona::svg('upravit_hru') ?><span><strong><?= S::e($r['nazov']) ?></strong></span><span aria-hidden="true">&#8250;</span></a></li>
<?php endforeach; ?>
  </ul>
</section>
<?php elseif ($d['zoznam'] === []): ?>
<section class="blok"><p><?= T::t('stolove_hry.ziadost_ziadna') ?></p></section>
<?php else: ?>
<div class="sh-schvalovanie">
<section class="blok">
  <ul class="sh-ziadosti">
<?php foreach ($d['zoznam'] as $r): ?>
    <li><a href="<?= $adresa ?>&amp;id=<?= (int)$r['id'] ?>"<?= $x !== null && (int)$x['id'] === (int)$r['id'] ? ' aria-current="true"' : '' ?>><?= Ikona::svg($r['povodna'] === null ? 'pridat' : 'upravit_hru') ?><span><strong><?= S::e($r['nazov']) ?> – <?= T::t($r['povodna'] === null ? 'stolove_hry.ziadost_nova' : 'stolove_hry.ziadost_uprava') ?></strong><small><?= S::e($r['autor']) ?> · <?= S::e($datum((string)$r['kedy'])) ?></small></span><span aria-hidden="true">&#8250;</span></a></li>
<?php endforeach; ?>
  </ul>
</section>
<?php if ($x !== null): ?>
<section class="blok sh-ziadost">
  <h2><?= S::e($x['nazov']) ?> <span class="stitok caka"><?= T::t('stolove_hry.ziadost_caka') ?></span></h2>
  <p class="drobne"><?= T::t('stolove_hry.ziadost_od', ['autor' => (string)$x['autor']]) ?> · <?= S::e($datum((string)$x['kedy'])) ?><?php if ($x['zmeny'] !== []): ?> · <?= T::t('stolove_hry.zmenene_bloky', ['bloky' => \Hsh\StoloveHry\Hra::menaBlokov($x['zmeny'])]) ?><?php endif; ?></p>
  <p><a href="<?= $cesta ?>hra.php?id=<?= (int)$x['id'] ?>"><?= Ikona::svg('nahlad') ?> <?= T::t('stolove_hry.nahlad_hry') ?></a></p>
<?php if ($x['povodna'] !== null && $x['zmeny'] === []): ?>
  <p><?= T::t('stolove_hry.bez_zmien') ?></p>
<?php endif; ?>
<?php foreach ($x['zmeny'] as $blok => $z): ?>
  <h3><?= T::t("stolove_hry.blok_$blok") ?></h3>
  <div class="sh-porovnanie">
    <div><p class="drobne"><?= T::t('stolove_hry.povodne') ?></p>
<?php foreach ($z['povodne'] as $r): ?><p<?= \in_array($r, $z['nove'], true) ? '' : ' class="sh-prec"' ?>><?= S::e($r) ?></p><?php endforeach; ?></div>
    <div class="sh-nove"><p class="drobne"><?= T::t('stolove_hry.navrhovane') ?></p>
<?php foreach ($z['nove'] as $r): ?><p<?= \in_array($r, $z['povodne'], true) ? '' : ' class="sh-pribudlo"' ?>><?= S::e($r) ?></p><?php endforeach; ?></div>
  </div>
<?php endforeach; ?>
<?php foreach ($x['bloky'] as $blok => $riadky): ?>
  <h3><?= T::t("stolove_hry.blok_$blok") ?></h3>
  <div class="sh-porovnanie sh-jeden"><div class="sh-nove"><?php foreach ($riadky as $r): ?><p><?= S::e($r) ?></p><?php endforeach; ?></div></div>
<?php endforeach; ?>
<?php if ($x['priebeh'] !== []): ?>
  <h3><?= T::t('stolove_hry.priebeh') ?></h3>
  <ul class="sh-priebeh">
<?php foreach (\array_reverse($x['priebeh']) as $p): ?>
    <li class="sh-p-<?= S::e($p['druh']) ?>"><strong><?= T::t('stolove_hry.priebeh_' . $p['druh']) ?> <?= S::e($datum((string)$p['kedy'])) ?> · <?= S::e($p['kto']) ?></strong><?php if ((string)$p['poznamka'] !== ''): ?><small>„<?= S::e($p['poznamka']) ?>“</small><?php endif; ?></li>
<?php endforeach; ?>
  </ul>
<?php endif; ?>
<?php if ($d['cast'] === 'cakajuce'): ?>
  <form method="post" action="<?= $adresa ?>&amp;id=<?= (int)$x['id'] ?>">
    <?= $d['csrf_pole'] ?>
    <input type="hidden" name="akcia" value="stiahnut">
    <p><button type="submit"><?= Ikona::svg('vratit') ?><?= T::t('stolove_hry.stiahnut') ?></button></p>
  </form>
  <p class="drobne"><?= T::t('stolove_hry.stiahnut_popis') ?></p>
<?php else: ?>
  <form method="post" action="<?= $adresa ?>&amp;id=<?= (int)$x['id'] ?>">
    <?= $d['csrf_pole'] ?>
    <input type="hidden" name="verzia" value="<?= (int)$x['verzia'] ?>">
<?php if ($x['subeh'] || $d['subeh']): ?>
    <p class="upozornenie"><?= T::t('stolove_hry.subeh') ?></p>
    <p><label class="volba"><input type="checkbox" class="sh-vypinac" name="aj_subeh" value="1"> <?= T::t('stolove_hry.subeh_suhlas') ?></label></p>
<?php endif; ?>
    <p><label for="dovod"><?= T::t('stolove_hry.dovod') ?></label>
      <textarea id="dovod" name="poznamka" rows="2" maxlength="500"></textarea></p>
    <p><label class="volba"><input type="checkbox" class="sh-vypinac" name="email" value="1" checked> <?= T::t('stolove_hry.poslat_email') ?></label></p>
<?php if ((int)$x['moja'] === 1): ?>
    <p class="upozornenie"><?= T::t('stolove_hry.vlastny_navrh') ?></p>
<?php endif; ?>
    <div class="sh-tlacidla">
      <button type="submit" class="druhe" name="akcia" value="vratit"><?= Ikona::svg('vratit') ?><?= T::t('stolove_hry.vratit_dopracovanie') ?></button>
      <a class="tlacidlo druhe" href="<?= $cesta ?>uprava.php?id=<?= (int)$x['id'] ?>"><?= Ikona::svg('upravit_hru') ?><?= T::t('stolove_hry.upravit_publikovat') ?></a>
<?php if ((int)$x['moja'] !== 1): ?>
      <button type="submit" name="akcia" value="schvalit"><?= Ikona::svg('aktivna') ?><?= T::t('stolove_hry.schvalit_zverejnit') ?></button>
<?php endif; ?>
    </div>
  </form>
<?php endif; ?>
</section>
<?php endif; ?>
</div>
<?php endif; ?>