<?php
declare(strict_types=1);
use Hsh\Jadro\Ikona;
use Hsh\Jadro\Sablona as S;
use Hsh\Jadro\Texty as T;
use Hsh\StoloveHry\Hra;
/** @var array<string,mixed> $d */
$adresa = '/HRAME_STOLOVE_HRY/stolove_hry/ludia.php';
$av = static fn(array $o): string => '<span class="av av' . ((int)$o['id'] % 6) . '" aria-hidden="true">' . S::e(\mb_strtoupper(\mb_substr((string)$o['meno'], 0, 1))) . '</span>';
$obl = \array_values(\array_filter($d['ludia'], static fn(array $r): bool => (int)$r['oblubeny'] === 1));
// formulár skupiny: názov a členovia; nezaškrtnutých ukáže až „Pridať člena“
$formular = static function (?array $s) use ($d, $av, $adresa): void {
    $clenovia = \array_column($s['clenovia'] ?? [], 'id');
    $k = (int)($s['id'] ?? 0); ?>
    <form method="post" action="<?= $adresa ?>" class="sh-skupina-formular">
      <?= $d['csrf_pole'] ?>
      <input type="hidden" name="akcia" value="uloz">
      <input type="hidden" name="id" value="<?= $k ?: '' ?>">
      <label><?= T::t('stolove_hry.skupina_nazov') ?>
        <input type="text" name="nazov" maxlength="40" required value="<?= S::e($s['nazov'] ?? '') ?>"></label>
      <fieldset class="sh-clenovia">
        <legend><?= T::t('stolove_hry.skupina_clenovia') ?></legend>
<?php foreach ($d['ludia'] as $o): ?>
        <label class="sh-clen"><input type="checkbox" name="clenovia[]" value="<?= (int)$o['id'] ?>"<?= \in_array((int)$o['id'], $clenovia, true) ? ' checked' : '' ?>><?= $av($o) ?><?= S::e($o['meno']) ?><span class="sh-krizik" aria-hidden="true">&#215;</span></label>
<?php endforeach; ?>
        <label class="sh-pridat-clena"><input type="checkbox" data-pridat-clena>+ <?= T::t('stolove_hry.skupina_pridat_clena') ?></label>
      </fieldset>
      <button type="submit"><?= Ikona::svg('aktivna') ?><?= T::t('jadro.tlacidlo.ulozit') ?></button>
    </form>
<?php };
?>
<?= S::spat('/HRAME_STOLOVE_HRY/stolove_hry/index.php', 'stolove_hry.spat.zoznam') ?>
<h1><?= S::e($d['nadpis']) ?></h1>
<?php if (!empty($d['hlaska'])): ?>
<p class="hlaska" role="status"><?= S::e($d['hlaska']) ?></p>
<?php endif; ?>
<?php if (!empty($d['chyba'])): ?>
<p class="chyba" role="alert"><?= S::e($d['chyba']) ?></p>
<?php endif; ?>
<section class="blok sh-ludia-stranka">
  <p class="drobne"><?= T::t('stolove_hry.ludia_popis') ?></p>
  <details class="sh-nova"><summary class="tlacidlo">+ <?= T::t('stolove_hry.skupina_nova') ?></summary><?php $formular(null); ?></details>
  <div class="sh-karta-skupiny">
    <h2><span class="sh-hviezdicka"><?= Ikona::svg('hviezda') ?></span><?= T::t('stolove_hry.oblubeni') ?> <span class="drobne"><?= S::e(Hra::ludi(\count($obl))) ?> &#183; <?= T::t('stolove_hry.oblubeni_vzdy') ?></span></h2>
    <ul class="sh-chipy">
<?php foreach ($obl as $o): ?>
      <li><?= $av($o) ?><?= S::e($o['meno']) ?></li>
<?php endforeach; ?>
    </ul>
  </div>
  <div data-poradie-skupin>
<?php foreach ($d['skupiny'] as $s): ?>
    <div class="sh-karta-skupiny" data-skupina="<?= $s['id'] ?>">
      <h2><span class="sh-uchyt" data-uchyt hidden aria-hidden="true">&#8942;&#8942;</span><?= S::e($s['nazov']) ?> <span class="drobne"><?= S::e(Hra::ludi(\count($s['clenovia']))) ?></span></h2>
      <ul class="sh-chipy">
<?php foreach ($s['clenovia'] as $o): ?>
        <li><?= $av($o) ?><?= S::e($o['meno']) ?></li>
<?php endforeach; ?>
      </ul>
      <div class="sh-skupina-akcie">
        <details class="sh-upravit"><summary title="<?= T::t('jadro.akcia.upravit') ?>" aria-label="<?= T::t('jadro.akcia.upravit') ?>"><?= '<svg class="ikona" viewBox="0 0 24 24" aria-hidden="true"><path d="M4 20h16M14.5 4.5l4 4L9 18l-5 1 1-5z"/></svg>' ?></summary><?php $formular($s); ?></details>
        <details class="sh-zmazat"><summary title="<?= T::t('jadro.akcia.zmazat') ?>" aria-label="<?= T::t('jadro.akcia.zmazat') ?>"><?= Ikona::svg('kos') ?></summary>
          <form method="post" action="<?= $adresa ?>">
            <?= $d['csrf_pole'] ?>
            <input type="hidden" name="akcia" value="zmaz">
            <input type="hidden" name="id" value="<?= $s['id'] ?>">
            <p><?= T::t('stolove_hry.skupina_zmazat_naozaj') ?></p>
            <button type="submit"><?= Ikona::svg('kos') ?><?= T::t('jadro.akcia.zmazat') ?></button>
          </form>
        </details>
      </div>
    </div>
<?php endforeach; ?>
  </div>
  <form method="post" action="<?= $adresa ?>" data-poradie-skupin-form hidden><?= $d['csrf_pole'] ?><input type="hidden" name="akcia" value="poradie"><input type="hidden" name="poradie"></form>
</section>