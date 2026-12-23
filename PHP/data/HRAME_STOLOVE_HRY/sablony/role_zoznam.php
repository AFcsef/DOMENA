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
<p><a class="tlacidlo" href="/HRAME_STOLOVE_HRY/pouzivatelia/rola.php"><?= T::t('role.pridat') ?></a></p>
<?php endif; ?>
<?php if ($d['role'] === []): ?>
<p><?= T::t('role.ziadne') ?></p>
<?php else: ?>
<div class="tabulka karty siroka">
<table>
  <caption class="skryte"><?= T::t('role.popis_tabulky') ?></caption>
  <thead><tr>
    <th scope="col"><?= T::t('role.nazov') ?></th>
    <th scope="col"><?= T::t('role.kod') ?></th>
    <th scope="col"><?= T::t('role.popis') ?></th>
    <th scope="col"><?= T::t('role.stlpec_pocet_pouzivatelov') ?></th>
    <th scope="col"><?= T::t('role.stlpec_pocet_prav') ?></th>
    <th scope="col"><?= T::t('role.overenie') ?></th>
    <th scope="col"><?= T::t('role.stlpec_systemova') ?></th>
    <th scope="col"><?= T::t('role.stlpec_aktivna') ?></th>
    <th scope="col"></th>
  </tr></thead>
  <tbody>
<?php foreach ($d['role'] as $r): ?>
    <tr class="klik<?= !empty($d['simulovana']) && $d['simulovana'] === (int)$r['id'] ? ' simulovana' : '' ?>">
      <td data-label="<?= T::t('role.nazov') ?>"><a class="riadok-odkaz" href="/HRAME_STOLOVE_HRY/pouzivatelia/rola.php?id=<?= (int)$r['id'] ?>"><?= S::e($r['nazov']) ?></a></td>
      <td data-label="<?= T::t('role.kod') ?>"><code><?= S::e($r['kod']) ?></code></td>
      <td data-label="<?= T::t('role.popis') ?>"><?= S::e($r['popis']) ?></td>
      <td data-label="<?= T::t('role.stlpec_pocet_pouzivatelov') ?>"><?= S::e($r['pocet_pouzivatelov']) ?></td>
      <td data-label="<?= T::t('role.stlpec_pocet_prav') ?>"><?= S::e($r['pocet_prav']) ?></td>
      <td data-label="<?= T::t('role.overenie') ?>"><?= T::t($r['overenie'] === 'aplikacia' ? 'role.overenie_aplikacia' : 'role.overenie_ziadne') ?></td>
      <td data-label="<?= T::t('role.stlpec_systemova') ?>"><?= T::t((int)$r['systemova'] === 1 ? 'jadro.hodnota.ano' : 'jadro.hodnota.nie') ?></td>
      <td data-label="<?= T::t('role.stlpec_aktivna') ?>"><?= T::t((int)$r['aktivna'] === 1 ? 'jadro.hodnota.ano' : 'jadro.hodnota.nie') ?></td>
      <td class="bez-popisu">
        <div class="akcie">
          <?= R::ceruzka(S::e($r['nazov']), !empty($d['moze_spravovat'])) ?>
<?php if (!empty($d['moze_spravovat'])): ?>
            <form method="post" action="/HRAME_STOLOVE_HRY/pouzivatelia/rola.php?id=<?= (int)$r['id'] ?>" autocomplete="off">
              <?= $d['csrf_pole'] ?>
              <input type="hidden" name="akcia" value="uloz">
              <input type="hidden" name="vriadku" value="1">
              <input type="hidden" name="verzia" value="<?= S::e($r['verzia']) ?>">
              <input name="nazov" type="text" maxlength="80" required value="<?= S::e($r['nazov']) ?>" aria-label="<?= T::t('role.nazov') ?>">
              <input name="popis" type="text" maxlength="255" value="<?= S::e($r['popis']) ?>" aria-label="<?= T::t('role.popis') ?>">
              <?= R::tlacidla('/HRAME_STOLOVE_HRY/pouzivatelia/role.php') ?>
            </form>
          <?= R::koniec() ?>
<?php endif; ?>
          <a class="tlacidlo druhe" href="/HRAME_STOLOVE_HRY/pouzivatelia/rola_prava.php?id=<?= S::e($r['id']) ?>"><?= T::t('role.prava_odkaz') ?></a>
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
    </tr>
<?php endforeach; ?>
  </tbody>
</table>
</div>
<?php endif; ?>