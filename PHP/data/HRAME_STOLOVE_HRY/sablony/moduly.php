<?php
declare(strict_types=1);
use Hsh\Jadro\Jednotka as J;
use Hsh\Jadro\Riadok as R;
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
<?php if (!empty($d['chyba'])): ?>
<p class="chyba" role="alert"><?= S::e($d['chyba']) ?></p>
<?php endif; ?>
<?php // každý modul je malá zbalená karta; po uložení nastavenia ostane otvorená ?>
<?php if ($d['nastavenia'] !== null): ?>
<details class="modul blok"<?= (empty($d['hlaska']) && empty($d['chyba'])) || ($d['otvoreny'] ?? '') !== '' ? '' : ' open' ?>>
<summary><h2><?= \Hsh\Jadro\Ikona::svg('moduly') ?><?= T::t('moduly.hlavny') ?></h2> <span class="drobne"><?= T::t('moduly.hlavny_popis') ?></span> <span class="stitok"><?= \Hsh\Jadro\Ikona::svg('nastavenia') ?><?= T::t('moduly.ma_nastavenia') ?></span></summary>
<div class="tabulka karty">
<table>
  <caption class="skryte"><?= T::t('nastavenia.popis_tabulky') ?></caption>
  <thead><tr>
    <th scope="col"><?= T::t('nastavenia.stlpec_nazov') ?></th>
    <th scope="col"><?= T::t('nastavenia.stlpec_hodnota') ?></th>
    <th scope="col"><?= T::t('role.popis') ?></th>
    <th scope="col"></th>
  </tr></thead>
  <tbody>
<?php foreach ($d['nastavenia'] as $r): ?>
    <tr>
      <td data-label="<?= T::t('nastavenia.stlpec_nazov') ?>"><?= S::e($r['nazov']) ?></td>
      <td data-label="<?= T::t('nastavenia.stlpec_hodnota') ?>"><?= $hodnota($r, (int)$r['hodnota']) ?></td>
      <td data-label="<?= T::t('role.popis') ?>"><?= S::e($r['popis']) ?></td>
      <td class="bez-popisu">
<?php $moze = !empty($d['moze_menit']); $ano_nie = $r['jednotka'] === 'áno/nie'; $spat = '/HRAME_STOLOVE_HRY/moduly/index.php'; ?>
        <?= R::ceruzka(S::e($r['nazov']), $moze, ($d['otvorene'] ?? 0) === (int)$r['id']) ?>
<?php if ($moze): ?>
          <form method="post" action="/HRAME_STOLOVE_HRY/moduly/nastavenie.php?id=<?= (int)$r['id'] ?>" autocomplete="off">
            <?= $d['csrf_pole'] ?>
            <input type="hidden" name="vriadku" value="1">
            <input type="hidden" name="verzia" value="<?= S::e($r['verzia']) ?>">
<?php if ($ano_nie): ?>
            <select name="hodnota" aria-label="<?= T::t('nastavenia.nova_hodnota') ?>">
<?php foreach ([1 => 'jadro.hodnota.ano', 0 => 'jadro.hodnota.nie'] as $h => $kluc): ?>
              <option value="<?= $h ?>"<?= (int)$r['hodnota'] === $h ? ' selected' : '' ?>><?= T::t($kluc) ?></option>
<?php endforeach; ?>
            </select>
<?php else: ?>
            <input name="hodnota" type="number" required min="<?= (int)$r['min_hodnota'] ?>" max="<?= (int)$r['max_hodnota'] ?>" value="<?= (int)$r['hodnota'] ?>" aria-label="<?= T::t('nastavenia.nova_hodnota') ?>">
            <p class="drobne"><?= T::t('nastavenia.rozsah', ['min' => $r['min_hodnota'], 'max' => $r['max_hodnota'], 'predvolena' => $r['predvolena']]) ?></p>
<?php endif; ?>
<?php if ((int)$r['citlive'] === 1): ?>
            <input name="kod2fa" type="text" inputmode="numeric" maxlength="7" autocomplete="one-time-code" placeholder="<?= T::t('nastavenie_2fa.pole_kod') ?>" aria-label="<?= T::t('nastavenie_2fa.pole_kod') ?>">
<?php endif; ?>
            <?= R::tlacidla($spat) ?>
          </form>
        <?= R::koniec() ?>
<?php endif; ?>
      </td>
    </tr>
<?php endforeach; ?>
  </tbody>
</table>
</div>
</details>
<?php endif; ?>
<?php foreach ($d['moduly'] ?? [] as $m): $zapnuty = (int)$m['aktivny'] === 1; $moze = (int)$m['moze'] === 1; ?>
<details class="modul blok"<?= $d['otvoreny'] === $m['kod'] ? ' open' : '' ?>>
<summary><h2><?= \Hsh\Jadro\Ikona::svg($m['kod'] === 'stolove_hry' ? 'hra' : 'moduly') ?><?= S::e($m['nazov']) ?></h2> <span class="drobne"><?= S::e($m['popis']) ?></span><?php if (isset($d['karty'][$m['kod']])): ?> <span class="stitok"><?= \Hsh\Jadro\Ikona::svg('nastavenia') ?><?= T::t('moduly.ma_nastavenia') ?></span><?php endif; ?><?php if (!$zapnuty): ?> <span class="stitok"><?= T::t('moduly.vypnuty') ?></span><?php endif; ?></summary>
<form method="post" action="/HRAME_STOLOVE_HRY/moduly/index.php">
  <?= $d['csrf_pole'] ?>
  <input type="hidden" name="modul" value="<?= S::e($m['kod']) ?>">
  <p><label class="prepinac"><input type="checkbox" name="aktivny" value="1"<?= $zapnuty ? ' checked' : '' ?><?= $moze ? '' : ' disabled' ?>> <?= T::t('moduly.zapnuty') ?></label></p>
  <p class="drobne"><?= T::t('moduly.vypnutie_popis') ?></p>
  <p><button type="submit"<?= $moze ? '' : ' disabled' ?>><?= \Hsh\Jadro\Ikona::svg('ulozit') ?><?= T::t('jadro.tlacidlo.ulozit') ?></button></p>
</form>
<?php if (isset($d['karty'][$m['kod']])): $rozsahy = $d['karty'][$m['kod']]['riadky']; $zModulov = true; ?>
<h3><?= T::t('stolove_hry.nastavenia') ?></h3>
<?php require __DIR__ . '/' . $d['karty'][$m['kod']]['sablona'] . '.php'; ?>
<?php endif; ?>
</details>
<?php endforeach; ?>
