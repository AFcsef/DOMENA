<?php
declare(strict_types=1);
use Hsh\Jadro\Sablona as S;
use Hsh\Jadro\Texty as T;
/** @var array<string,mixed> $d */
$akcie = ['vidi' => 'jadro.akcia.vidi', 'prida' => 'jadro.akcia.pridat', 'upravi' => 'jadro.akcia.upravit', 'zmaze' => 'jadro.akcia.zmazat', 'osobitne' => 'jadro.akcia.osobitne'];
$moduly = [];
foreach ($d['riadky'] as $r) {
    $moduly[(int)$r['id_komponenty']]['nazov'] = (string)$r['komponent_nazov'];
    $moduly[(int)$r['id_komponenty']]['prava'][(string)$r['akcia']][] = $r;
}
$zamknute = $d['riadky'] !== [] && (int)$d['riadky'][0]['zamknute'] === 1;
$akcia = '/HRAME_STOLOVE_HRY/pouzivatelia/rola_prava.php?id=' . (int)$d['id_role'];
?>
<h1><?= T::t('matica.nadpis', ['rola' => $d['rola_nazov']]) ?></h1>
<p><a href="/HRAME_STOLOVE_HRY/pouzivatelia/role.php"><?= T::t('jadro.menu.roly') ?></a></p>
<?php if (!empty($d['hlaska'])): ?>
<p class="hlaska" role="status"><?= S::e($d['hlaska']) ?></p>
<?php endif; ?>
<?php if (!empty($d['chyba'])): ?>
<p class="chyba" role="alert"><?= S::e($d['chyba']) ?></p>
<?php endif; ?>
<?php if ($zamknute): ?>
<p class="upozornenie"><?= T::t('matica.zamknute_admin') ?></p>
<?php endif; ?>
<form method="post" action="<?= S::e($akcia) ?>" autocomplete="off">
  <?= $d['csrf_pole'] ?>
  <input type="hidden" name="verzia" value="<?= S::e($d['verzia_role']) ?>">
  <div class="tabulka">
  <table class="matica">
    <thead><tr>
      <th scope="col"><?= T::t('matica.stlpec_modul') ?></th>
<?php foreach ($akcie as $kluc): ?>
      <th scope="col"><?= T::t($kluc) ?></th>
<?php endforeach; ?>
    </tr></thead>
    <tbody>
<?php foreach ($moduly as $m): ?>
      <tr>
        <th scope="row"><?= S::e($m['nazov']) ?></th>
<?php foreach ($akcie as $kod => $kluc): ?>
        <td data-akcia="<?= T::t($kluc) ?>"<?= ($m['prava'][$kod] ?? []) === [] ? ' class="prazdne"' : '' ?>>
<?php foreach ($m['prava'][$kod] ?? [] as $p): ?>
          <label class="pravo">
            <input type="checkbox" name="prava[]" value="<?= S::e($p['id_prava']) ?>"<?= (int)$p['povolene'] === 1 ? ' checked' : '' ?><?= (int)$p['zamknute'] === 1 ? ' disabled' : '' ?>>
            <?= S::e($p['pravo_nazov']) ?>
<?php if ((int)$p['zamknute'] === 1): ?> <span aria-hidden="true">&#128274;</span><span class="skryte"><?= T::t('matica.zamknute_ikona') ?></span><?php endif; ?>
<?php if ((int)$p['vyzaduje_2fa'] === 1): ?> <span class="drobne">(<?= T::t('matica.vyzaduje_2fa') ?>)</span><?php endif; ?>
          </label>
<?php endforeach; ?>
        </td>
<?php endforeach; ?>
      </tr>
<?php endforeach; ?>
    </tbody>
  </table>
  </div>
<?php if (!$zamknute): ?>
<section class="blok">
  <div class="pole">
    <label for="kod2fa"><?= T::t('nastavenie_2fa.pole_kod') ?></label>
    <input id="kod2fa" name="kod2fa" type="text" inputmode="numeric" maxlength="7" autocomplete="one-time-code">
    <details class="bublina"><summary data-vysvetlenie="<?= T::t('jadro.bublina.napoveda') ?>" title="<?= T::t('jadro.napoveda') ?>" aria-label="<?= T::t('jadro.napoveda') ?>">?</summary><p><?= T::t('matica.2fa_napoveda') ?></p></details>
  </div>
  <p><button type="submit"><?= T::t('jadro.tlacidlo.ulozit') ?></button> <a href="/HRAME_STOLOVE_HRY/pouzivatelia/role.php"><?= T::t('jadro.tlacidlo.zrusit') ?></a></p>
</section>
<?php endif; ?>
</form>