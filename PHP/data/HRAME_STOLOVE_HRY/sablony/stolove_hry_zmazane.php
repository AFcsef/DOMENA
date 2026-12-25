<?php
declare(strict_types=1);
use Hsh\Jadro\Ikona;
use Hsh\Jadro\Sablona as S;
use Hsh\Jadro\Texty as T;
/** @var array<string,mixed> $d */
$adresa = '/HRAME_STOLOVE_HRY/stolove_hry/zmazane.php';
?>
<?= S::spat('/HRAME_STOLOVE_HRY/stolove_hry/index.php', 'stolove_hry.spat.zoznam') ?>
<h1><?= S::e($d['nadpis']) ?></h1>
<?php if (!empty($d['hlaska'])): ?>
<p class="hlaska" role="status"><?= S::e($d['hlaska']) ?></p>
<?php endif; ?>
<?php if (!empty($d['chyba'])): ?>
<p class="chyba" role="alert"><?= S::e($d['chyba']) ?></p>
<?php endif; ?>
<section class="blok">
<?php if ($d['polozky'] === []): ?>
  <p><?= T::t('stolove_hry.kos_prazdny') ?></p>
<?php else: ?>
  <ul class="sh-kos">
<?php foreach ($d['polozky'] as $i => $r):
    $skryte = $d['csrf_pole'] . '<input type="hidden" name="druh" value="' . ($r['druh'] === 'komponent' ? 'komponent' : 'hra') . '"><input type="hidden" name="id" value="' . (int)$r['id'] . '">'; ?>
    <li>
      <div class="sh-kos-popis">
        <strong><?= S::e($r['nazov']) ?></strong>
        <span class="drobne"><?= $r['druh'] === 'komponent' ? T::t('stolove_hry.kos_komponent') . ' · ' . S::e($r['hra']) : T::t('stolove_hry.kos_hra') ?> · <?= S::e(\date('j. n. Y H:i', (int)\strtotime((string)$r['zmazane']))) ?><?= (string)$r['kto'] !== '' ? ' · ' . S::e($r['kto']) : '' ?></span>
      </div>
      <form method="post" action="<?= $adresa ?>">
        <?= $skryte ?><input type="hidden" name="akcia" value="obnov">
        <button type="submit"><?= Ikona::svg('aktivna') ?><?= T::t('stolove_hry.kos_obnovit') ?></button>
      </form>
      <details>
        <summary><?= Ikona::svg('kos') ?><?= T::t('stolove_hry.kos_natrvalo') ?></summary>
        <p class="drobne"><?= T::t('stolove_hry.kos_natrvalo_popis') ?></p>
        <form method="post" action="<?= $adresa ?>">
          <?= $skryte ?><input type="hidden" name="akcia" value="natrvalo">
          <p><label for="kod<?= $i ?>"><?= T::t('nastavenie_2fa.pole_kod') ?></label>
            <input id="kod<?= $i ?>" name="kod2fa" type="text" inputmode="numeric" maxlength="7" autocomplete="one-time-code" required></p>
          <p><button type="submit"><?= Ikona::svg('kos') ?><?= T::t('stolove_hry.kos_natrvalo') ?></button></p>
        </form>
      </details>
    </li>
<?php endforeach; ?>
  </ul>
<?php endif; ?>
</section>