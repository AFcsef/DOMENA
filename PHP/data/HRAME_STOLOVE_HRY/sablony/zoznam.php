<?php
declare(strict_types=1);
use Hsh\Jadro\Sablona as S;
use Hsh\Jadro\Texty as T;
/** @var array<string,mixed> $d */
$riadky = $d['riadky'];
$celkom = $d['celkom'];
$strana = $d['strana'];
$naStranu = $d['na_stranu'];
$poslednaStrana = \max(1, (int)\ceil($celkom / $naStranu));
$dopyt = static fn(int $s): string => \http_build_query(['hladaj' => $d['hladaj'], 'aktivny' => $d['aktivny_text'], 'strana' => $s]);
?>
<h1><?= T::t('jadro.menu.pouzivatelia') ?></h1>
<form method="get" action="/HRAME_STOLOVE_HRY/pouzivatelia/zoznam.php" class="filter blok">
  <p>
    <label for="hladaj"><?= T::t('zoznam.hladat') ?></label>
    <input id="hladaj" name="hladaj" type="search" maxlength="100" value="<?= S::e($d['hladaj']) ?>">
  </p>
  <p>
    <label for="aktivny"><?= T::t('zoznam.stav') ?></label>
    <select id="aktivny" name="aktivny">
      <option value=""<?= $d['aktivny_text'] === '' ? ' selected' : '' ?>><?= T::t('zoznam.stav_vsetci') ?></option>
      <option value="1"<?= $d['aktivny_text'] === '1' ? ' selected' : '' ?>><?= T::t('zoznam.stav_aktivni') ?></option>
      <option value="0"<?= $d['aktivny_text'] === '0' ? ' selected' : '' ?>><?= T::t('zoznam.stav_neaktivni') ?></option>
    </select>
  </p>
  <p><button type="submit"><?= T::t('zoznam.filtrovat') ?></button></p>
</form>
<p><?= T::t('zoznam.najdenych', ['pocet' => $celkom]) ?></p>
<?php if ($riadky === []): ?>
<p><?= T::t('zoznam.ziadni') ?></p>
<?php else: ?>
<div class="tabulka karty">
<table>
  <caption class="skryte"><?= T::t('zoznam.popis_tabulky') ?></caption>
  <thead><tr><th scope="col"><?= T::t('zoznam.stlpec_meno') ?></th><th scope="col"><?= T::t('zoznam.stlpec_email') ?></th><th scope="col"><?= T::t('zoznam.stlpec_zobrazene') ?></th><th scope="col"><?= T::t('zoznam.stlpec_aktivny') ?></th><th scope="col"><?= T::t('zoznam.stlpec_2fa') ?></th><th scope="col"><?= T::t('zoznam.stlpec_posledne') ?></th></tr></thead>
  <tbody>
<?php foreach ($riadky as $r): ?>
    <tr class="klik">
      <td data-label="<?= T::t('zoznam.stlpec_meno') ?>"><a class="riadok-odkaz" href="/HRAME_STOLOVE_HRY/pouzivatelia/detail.php?id=<?= (int)$r['id'] ?>"><?= S::e($r['prihlasovacie_meno']) ?></a></td>
      <td data-label="<?= T::t('zoznam.stlpec_email') ?>"><?= S::e($r['email']) ?></td>
      <td data-label="<?= T::t('zoznam.stlpec_zobrazene') ?>"><?= S::e($r['zobrazene_meno']) ?></td>
      <td data-label="<?= T::t('zoznam.stlpec_aktivny') ?>"><?= T::t((int)$r['aktivny'] === 1 ? 'jadro.hodnota.ano' : 'jadro.hodnota.nie') ?></td>
      <td data-label="<?= T::t('zoznam.stlpec_2fa') ?>"><?= T::t((int)$r['dvojfaktor_zapnuty'] === 1 ? 'jadro.hodnota.ano' : 'jadro.hodnota.nie') ?></td>
      <td data-label="<?= T::t('zoznam.stlpec_posledne') ?>"><?= S::e($r['posledne_prihlasenie']) ?></td>
    </tr>
<?php endforeach; ?>
  </tbody>
</table>
</div>
<nav aria-label="<?= T::t('zoznam.strankovanie') ?>" class="strankovanie">
<?php if ($strana > 1): ?><a href="?<?= S::e($dopyt($strana - 1)) ?>"><?= T::t('zoznam.predchadzajuca') ?></a><?php endif; ?>
  <span><?= T::t('zoznam.strana', ['strana' => $strana, 'spolu' => $poslednaStrana]) ?></span>
<?php if ($strana < $poslednaStrana): ?><a href="?<?= S::e($dopyt($strana + 1)) ?>"><?= T::t('zoznam.dalsia') ?></a><?php endif; ?>
</nav>
<?php endif; ?>