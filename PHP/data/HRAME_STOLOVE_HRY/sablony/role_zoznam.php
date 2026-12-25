<?php
declare(strict_types=1);
use Hsh\Jadro\Riadok as R;
use Hsh\Jadro\Sablona as S;
use Hsh\Jadro\Texty as T;
/** @var array<string,mixed> $d */
?>
<h1><?= T::t('jadro.menu.roly') ?></h1>
<?php if (!empty($d['hlaska'])): ?>
<p class="hlaska" role="status"><?= S::e($d['hlaska']) ?></p>
<?php endif; ?>
<?php if (!empty($d['moze_spravovat'])): ?>
<p><a class="tlacidlo" href="/HRAME_STOLOVE_HRY/pouzivatelia/rola.php"><?= \Hsh\Jadro\Ikona::svg('pridat') ?><?= T::t('role.pridat') ?></a></p>
<?php endif; ?>
<?php if ($d['role'] === []): ?>
<p><?= T::t('role.ziadne') ?></p>
<?php else: ?>
<div class="tabulka roly">
<table>
  <caption class="skryte"><?= T::t('role.popis_tabulky') ?></caption>
  <thead><tr>
    <th scope="col"><?= T::t('role.nazov') ?></th>
    <th scope="col"><?= T::t('role.popis') ?></th>
    <th scope="col"><?= T::t('role.stlpec_pouz') ?></th>
    <th scope="col"><?= T::t('role.stlpec_opravnenia') ?></th>
    <th scope="col"><?= T::t('role.overenie') ?></th>
    <th scope="col"><?= T::t('zoznam.stav') ?></th>
    <th scope="col"></th>
    <th></th>
  </tr></thead>
  <tbody>
<?php foreach ($d['role'] as $r): ?>
    <tr class="klik<?= !empty($d['simulovana']) && $d['simulovana'] === (int)$r['id'] ? ' simulovana' : '' ?>">
      <td class="r-nazov"><a class="riadok-odkaz" href="/HRAME_STOLOVE_HRY/pouzivatelia/rola.php?id=<?= (int)$r['id'] ?>"><?= S::e($r['nazov']) ?></a></td>
      <td class="r-popis" title="<?= S::e($r['popis']) ?>"><span class="orez"><?= (string)$r['popis'] === '' ? '&mdash;' : S::e($r['popis']) ?></span></td>
      <td class="r-pocet" title="<?= T::t('role.stlpec_pocet_pouzivatelov') ?>" aria-label="<?= T::t('role.stlpec_pocet_pouzivatelov') ?>: <?= S::e($r['pocet_pouzivatelov']) ?>"><?php $ikona = 'osoba'; require __DIR__ . '/ikona.php'; ?> <?= S::e($r['pocet_pouzivatelov']) ?></td>
      <td class="r-pocet" title="<?= T::t('role.stlpec_pocet_prav') ?>" aria-label="<?= T::t('role.stlpec_pocet_prav') ?>: <?= S::e($r['pocet_prav']) ?>"><?php $ikona = 'stit'; require __DIR__ . '/ikona.php'; ?> <?= S::e($r['pocet_prav']) ?></td>
      <td class="r-overenie"><?php if ($r['overenie'] === 'aplikacia'): ?><span class="stitok caka"><?= \Hsh\Jadro\Ikona::svg('overenie_aplikacia') ?><?= T::t('role.stitok_aplikacia') ?></span><?php else: ?><span class="stitok sedy"><?= \Hsh\Jadro\Ikona::svg('nevyzaduje') ?><?= T::t('role.overenie_ziadne') ?></span><?php endif; ?></td>
      <td class="r-stav"><?php if ((int)$r['systemova'] === 1): ?><span class="stitok"><?= \Hsh\Jadro\Ikona::svg('systemova') ?><?= T::t('role.stlpec_systemova') ?></span> <?php endif; ?><?php if ((int)$r['aktivna'] === 1): ?><span class="stitok zeleny"><?= \Hsh\Jadro\Ikona::svg('aktivna') ?><?= T::t('role.stlpec_aktivna') ?></span><?php else: ?><span class="stitok sedy"><?= \Hsh\Jadro\Ikona::svg('nevyzaduje') ?><?= T::t('role.stitok_neaktivna') ?></span><?php endif; ?></td>
      <td class="bez-popisu r-akcie">
        <div class="akcie">
          <?= R::ceruzka(S::e($r['nazov']), !empty($d['moze_spravovat'])) ?>
<?php if (!empty($d['moze_spravovat'])): ?>
            <form method="post" action="/HRAME_STOLOVE_HRY/pouzivatelia/rola.php?id=<?= (int)$r['id'] ?>" autocomplete="off">
              <?= $d['csrf_pole'] ?>
              <input type="hidden" name="akcia" value="uloz">
              <input type="hidden" name="vriadku" value="1">
              <input type="hidden" name="verzia" value="<?= S::e($r['verzia']) ?>">
              <input name="nazov" type="text" maxlength="80" required value="<?= S::e($r['nazov']) ?>" aria-label="<?= T::t('role.nazov') ?>">
              <textarea name="popis" rows="2" maxlength="255" data-jeden-riadok aria-label="<?= T::t('role.popis') ?>"><?= S::e($r['popis']) ?></textarea>
              <?= R::tlacidla('/HRAME_STOLOVE_HRY/pouzivatelia/role.php') ?>
            </form>
          <?= R::koniec() ?>
<?php endif; ?>
          <a class="ikonka stit" href="/HRAME_STOLOVE_HRY/pouzivatelia/rola_prava.php?id=<?= (int)$r['id'] ?>" title="<?= T::t('role.prava_odkaz') ?>" data-vysvetlenie="<?= T::t('role.bublina_prava') ?>" aria-label="<?= T::t('role.prava_odkaz') ?>: <?= S::e($r['nazov']) ?>"><?php $ikona = 'stit'; require __DIR__ . '/ikona.php'; ?></a>
<?php if (!empty($d['moze_simulovat'])): ?>
          <form method="post" action="/HRAME_STOLOVE_HRY/pouzivatelia/simulacia.php" class="maska-form">
            <?= $d['csrf_pole'] ?>
            <input type="hidden" name="akcia" value="zacni">
            <input type="hidden" name="rola" value="<?= (int)$r['id'] ?>">
            <button type="submit" class="maska" title="<?= T::t('simulacia.simulovat') ?>" data-vysvetlenie="<?= T::t('simulacia.bublina_simulovat') ?>" aria-label="<?= T::t('simulacia.simulovat') ?>: <?= S::e($r['nazov']) ?>"><?php require __DIR__ . '/maska.php'; ?></button>
          </form>
<?php endif; ?>
        </div>
      </td>
      <?php require __DIR__ . '/sipka.php'; ?>
    </tr>
<?php endforeach; ?>
  </tbody>
</table>
</div>
<?php $str = $d['str']; require __DIR__ . '/strankovanie.php'; ?>
<?php endif; ?>
