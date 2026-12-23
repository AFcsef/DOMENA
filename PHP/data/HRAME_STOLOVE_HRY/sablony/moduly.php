<?php
declare(strict_types=1);
use Hsh\Jadro\Jednotka as J;
use Hsh\Jadro\Sablona as S;
use Hsh\Jadro\Texty as T;
/** @var array<string,mixed> $d */
$hodnota = static fn(array $r, int $h): string => $r['jednotka'] === 'áno/nie'
    ? T::t($h === 1 ? 'jadro.hodnota.ano' : 'jadro.hodnota.nie')
    : S::e($h) . ' ' . S::e(J::tvar($h, (string)$r['jednotka']));
?>
<h1><?= T::t('jadro.menu.moduly') ?></h1>
<?php if (!empty($d['hlaska'])): ?>
<p class="hlaska" role="status"><?= S::e($d['hlaska']) ?></p>
<?php endif; ?>
<?php // každý modul je malá zbalená karta; po uložení nastavenia ostane otvorená ?>
<details class="modul blok"<?= empty($d['hlaska']) ? '' : ' open' ?>>
<summary><span class="modul-nazov"><?= T::t('moduly.hlavny') ?></span> <span class="drobne"><?= T::t('moduly.hlavny_popis') ?></span></summary>
<div class="tabulka karty">
<table>
  <caption class="skryte"><?= T::t('nastavenia.popis_tabulky') ?></caption>
  <thead><tr>
    <th scope="col"><?= T::t('nastavenia.stlpec_nazov') ?></th>
    <th scope="col"><?= T::t('nastavenia.stlpec_hodnota') ?></th>
    <th scope="col"><?= T::t('role.popis') ?></th>
<?php if (!empty($d['moze_menit'])): ?>
    <th scope="col"></th>
<?php endif; ?>
  </tr></thead>
  <tbody>
<?php foreach ($d['nastavenia'] as $r): ?>
    <tr>
      <td data-label="<?= T::t('nastavenia.stlpec_nazov') ?>"><?= S::e($r['nazov']) ?></td>
      <td data-label="<?= T::t('nastavenia.stlpec_hodnota') ?>"><?= $hodnota($r, (int)$r['hodnota']) ?></td>
      <td data-label="<?= T::t('role.popis') ?>"><?= S::e($r['popis']) ?></td>
<?php if (!empty($d['moze_menit'])): ?>
      <td class="bez-popisu">
        <div class="akcie">
          <a class="tlacidlo druhe" href="/HRAME_STOLOVE_HRY/moduly/nastavenie.php?id=<?= (int)$r['id'] ?>"><?= T::t('jadro.akcia.upravit') ?></a>
        </div>
      </td>
<?php endif; ?>
    </tr>
<?php endforeach; ?>
  </tbody>
</table>
</div>
</details>
