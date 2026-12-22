<?php
declare(strict_types=1);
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
<div class="tabulka">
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
    <tr>
      <td><?= S::e($r['nazov']) ?></td>
      <td><code><?= S::e($r['kod']) ?></code></td>
      <td><?= S::e($r['popis']) ?></td>
      <td><?= S::e($r['pocet_pouzivatelov']) ?></td>
      <td><?= S::e($r['pocet_prav']) ?></td>
      <td><?= T::t($r['overenie'] === 'aplikacia' ? 'role.overenie_aplikacia' : 'role.overenie_ziadne') ?></td>
      <td><?= T::t((int)$r['systemova'] === 1 ? 'jadro.hodnota.ano' : 'jadro.hodnota.nie') ?></td>
      <td><?= T::t((int)$r['aktivna'] === 1 ? 'jadro.hodnota.ano' : 'jadro.hodnota.nie') ?></td>
      <td>
        <div class="akcie">
          <a class="tlacidlo druhe" href="/HRAME_STOLOVE_HRY/pouzivatelia/rola.php?id=<?= S::e($r['id']) ?>"><?= T::t('jadro.akcia.upravit') ?></a>
          <a class="tlacidlo druhe" href="/HRAME_STOLOVE_HRY/pouzivatelia/rola_prava.php?id=<?= S::e($r['id']) ?>"><?= T::t('role.prava_odkaz') ?></a>
        </div>
      </td>
    </tr>
<?php endforeach; ?>
  </tbody>
</table>
</div>
<?php endif; ?>