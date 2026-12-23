<?php
declare(strict_types=1);
use Hsh\Jadro\Sablona as S;
use Hsh\Jadro\Texty as T;
/** @var array<string,mixed> $d */
$stavy = ['odoslana' => 'pozvanky.stav_odoslana', 'prijata' => 'pozvanky.stav_prijata', 'zrusena' => 'pozvanky.stav_zrusena', 'vyprsana' => 'pozvanky.stav_vyprsana'];
$poslednaStrana = \max(1, (int)\ceil($d['celkom'] / $d['na_stranu']));
$strana = $d['strana'];
?>
<h1><?= T::t('jadro.menu.pozvanky') ?></h1>
<?php if (!empty($d['hlaska'])): ?>
<p class="hlaska" role="status"><?= S::e($d['hlaska']) ?></p>
<?php endif; ?>
<?php if (!empty($d['chyba'])): ?>
<p class="chyba" role="alert"><?= S::e($d['chyba']) ?></p>
<?php endif; ?>
<?php if (!empty($d['moze_vytvorit'])): ?>
<section class="blok">
<h2><?= T::t('pozvanky.nova_nadpis') ?></h2>
<form method="post" action="/HRAME_STOLOVE_HRY/pouzivatelia/pozvanky.php" autocomplete="off">
  <?= $d['csrf_pole'] ?>
  <input type="hidden" name="akcia" value="vytvor">
  <p>
    <label for="email"><?= T::t('zoznam.stlpec_email') ?></label>
    <input id="email" name="email" type="email" maxlength="190" required value="<?= S::e($d['hodnoty']['email']) ?>">
  </p>
  <p>
    <label for="meno"><?= T::t('pozvanky.pole_meno') ?></label>
    <input id="meno" name="meno" type="text" maxlength="80" value="<?= S::e($d['hodnoty']['meno']) ?>">
  </p>
  <p><button type="submit"><?= T::t('pozvanky.odoslat') ?></button></p>
</form>
</section>
<?php endif; ?>
<?php if ($d['riadky'] === []): ?>
<p><?= T::t('pozvanky.ziadne') ?></p>
<?php else: ?>
<div class="tabulka karty">
<table>
  <caption class="skryte"><?= T::t('jadro.menu.pozvanky') ?></caption>
  <thead><tr><th scope="col"><?= T::t('zoznam.stlpec_email') ?></th><th scope="col"><?= T::t('zoznam.stlpec_meno') ?></th><th scope="col"><?= T::t('zoznam.stav') ?></th><th scope="col"><?= T::t('pozvanky.stlpec_platne') ?></th><th scope="col"><?= T::t('pozvanky.stlpec_pozval') ?></th><th></th></tr></thead>
  <tbody>
<?php foreach ($d['riadky'] as $r): ?>
    <tr>
      <td data-label="<?= T::t('zoznam.stlpec_email') ?>"><?= S::e($r['email']) ?></td>
      <td data-label="<?= T::t('zoznam.stlpec_meno') ?>"><?= S::e($r['meno_pozvaneho']) ?></td>
      <td data-label="<?= T::t('zoznam.stav') ?>"><?= isset($stavy[$r['stav']]) ? T::t($stavy[$r['stav']]) : '' ?></td>
      <td data-label="<?= T::t('pozvanky.stlpec_platne') ?>"><?= S::e($r['platne_do']) ?></td>
      <td data-label="<?= T::t('pozvanky.stlpec_pozval') ?>"><?= S::e($r['pozval']) ?></td>
      <td class="bez-popisu">
<?php if ($r['stav'] === 'odoslana'): ?>
        <form method="post" action="/HRAME_STOLOVE_HRY/pouzivatelia/pozvanky.php" class="v-riadku">
          <?= $d['csrf_pole'] ?>
          <input type="hidden" name="akcia" value="zrus">
          <input type="hidden" name="id" value="<?= (int)$r['id'] ?>">
          <button type="submit"><?= T::t('pozvanky.zrusit') ?></button>
        </form>
<?php endif; ?>
      </td>
    </tr>
<?php endforeach; ?>
  </tbody>
</table>
</div>
<nav aria-label="<?= T::t('zoznam.strankovanie') ?>" class="strankovanie">
<?php if ($strana > 1): ?><a href="?strana=<?= $strana - 1 ?>"><?= T::t('zoznam.predchadzajuca') ?></a><?php endif; ?>
  <span><?= T::t('zoznam.strana', ['strana' => $strana, 'spolu' => $poslednaStrana]) ?></span>
<?php if ($strana < $poslednaStrana): ?><a href="?strana=<?= $strana + 1 ?>"><?= T::t('zoznam.dalsia') ?></a><?php endif; ?>
</nav>
<?php endif; ?>
