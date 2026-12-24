<?php
declare(strict_types=1);
use Hsh\Jadro\Sablona as S;
use Hsh\Jadro\Texty as T;
use Hsh\StoloveHry\Hra;
/** @var array<string,mixed> $d */
?>
<h1><?= T::t('stolove_hry.menu') ?></h1>
<?php if (!empty($d['hlaska'])): ?>
<p class="hlaska" role="status"><?= S::e($d['hlaska']) ?></p>
<?php endif; ?>
<?php foreach ($d['oznamenia'] as $o): ?>
<p class="hlaska" role="status"><a href="/HRAME_STOLOVE_HRY/stolove_hry/hra.php?id=<?= (int)$o['id'] ?>"><?= T::t((int)$o['oznamenie'] === 1 ? 'stolove_hry.zverejnena' : 'stolove_hry.vratena', ['hra' => $o['nazov']]) ?></a><?php if ((string)$o['poznamka'] !== ''): ?><br><span class="drobne"><?= S::e($o['poznamka']) ?></span><?php endif; ?></p>
<?php endforeach; ?>
<form method="get" action="/HRAME_STOLOVE_HRY/stolove_hry/index.php" class="filter blok">
  <p><label for="hladaj"><?= T::t('stolove_hry.pole.nazov') ?></label>
    <input id="hladaj" name="hladaj" type="search" maxlength="100" value="<?= S::e($d['hladaj']) ?>"></p>
  <p><label for="druh"><?= T::t('stolove_hry.pole.druhy') ?></label>
    <select id="druh" name="druh">
      <option value=""><?= T::t('stolove_hry.vsetky') ?></option>
<?php foreach ($d['druhy'] as $r): ?>
      <option value="<?= (int)$r['id'] ?>"<?= (int)$r['id'] === $d['druh'] ? ' selected' : '' ?>><?= S::e($r['nazov']) ?></option>
<?php endforeach; ?>
    </select></p>
  <p><label for="hraci"><?= T::t('stolove_hry.pole.hraci') ?></label>
    <input id="hraci" name="hraci" type="number" min="1" max="99" value="<?= $d['hraci'] ?: '' ?>"></p>
  <p><label for="vyber"><?= T::t('zoznam.stav') ?></label>
    <select id="vyber" name="vyber">
<?php foreach (['' => 'stolove_hry.vsetky', 'mam' => 'stolove_hry.mam', 'chcem' => 'stolove_hry.chcem', 'navrhy' => 'stolove_hry.stav.navrhy', 'koncepty' => 'stolove_hry.stav.koncepty'] as $v => $kluc): ?>
      <option value="<?= $v ?>"<?= $d['vyber'] === $v ? ' selected' : '' ?>><?= T::t($kluc) ?></option>
<?php endforeach; ?>
    </select></p>
<?php if (!$d['smie_vlastnikov']): ?>
  <p class="sh-moje"><label class="sh-volba"><input type="checkbox" class="sh-vypinac" name="vlastnik[]" value="<?= (int)$d['ja'] ?>"<?= $d['vlastnici'] !== [] ? ' checked' : '' ?>><span><?= T::t('stolove_hry.len_moje') ?></span></label></p>
<?php endif; ?>
<?php if ($d['ponuka_vlastnikov'] !== []):
    // v lište najviac dve vybrané mená, ostatné ako +N
    $mena = [];
    foreach ($d['ponuka_vlastnikov'] as $o) {
        if (\in_array((int)$o['id'], $d['vlastnici'], true)) {
            $mena[] = (string)$o['meno'];
        }
    }
?>
  <div class="sh-vlastnik">
    <span class="sh-popis"><?= T::t('stolove_hry.vlastnici') ?></span>
    <details data-vlastnici>
      <summary data-vsetko="<?= T::t('stolove_hry.vsetky') ?>"><span data-vybrane><?= $mena === [] ? T::t('stolove_hry.vsetky') : S::e(\implode(', ', \array_slice($mena, 0, 2))) ?></span> <span class="stitok zeleny" data-dalsie<?= \count($mena) > 2 ? '' : ' hidden' ?>>+<?= \max(0, \count($mena) - 2) ?></span></summary>
      <div class="sh-vlastnik-panel">
        <input type="search" data-hladat hidden autocomplete="off" placeholder="<?= T::t('stolove_hry.vlastnici_hladat') ?>" aria-label="<?= T::t('stolove_hry.vlastnici_hladat') ?>">
        <ul>
<?php foreach ($d['ponuka_vlastnikov'] as $o): ?>
          <li><label class="sh-volba"><input type="checkbox" class="sh-vypinac" name="vlastnik[]" value="<?= (int)$o['id'] ?>"<?= \in_array((int)$o['id'], $d['vlastnici'], true) ? ' checked' : '' ?>><span data-meno><?= S::e($o['meno']) ?></span> <span class="drobne">(<?= (int)$o['pocet'] ?>)</span></label></li>
<?php endforeach; ?>
        </ul>
        <p class="drobne" data-nikto hidden><?= T::t('stolove_hry.vlastnici_nikto') ?></p>
        <label class="sh-volba sh-vsetci"><input type="checkbox" class="sh-vypinac" name="vsetci" value="1"<?= $d['vsetci'] === 1 ? ' checked' : '' ?>><span><?= T::t('stolove_hry.vlastnici_vsetci') ?></span></label>
      </div>
    </details>
  </div>
<?php endif; ?>
  <p><button type="submit"><?= T::t('zoznam.filtrovat') ?></button></p>
</form>
<?php if ($d['moze_pridat']): ?>
<p><a class="tlacidlo" href="/HRAME_STOLOVE_HRY/stolove_hry/uprava.php"><?= T::t('stolove_hry.pridat') ?></a>
  <a href="/HRAME_STOLOVE_HRY/stolove_hry/index.php?vyber=koncepty"><?= T::t('stolove_hry.stav.koncepty') ?></a></p>
<?php endif; ?>
<?php if ($d['hry'] === []): ?>
<p><?= T::t('stolove_hry.ziadne') ?></p>
<?php else: ?>
<ul class="sh-mriezka">
<?php foreach ($d['hry'] as $r): ?>
  <li class="blok">
    <a href="/HRAME_STOLOVE_HRY/stolove_hry/hra.php?id=<?= (int)$r['id'] ?>">
      <span class="sh-nahlad-obr"><?php if (\str_starts_with((string)$r['obrazok'], '/')): ?><img src="<?= S::e($r['obrazok']) ?>" alt="" loading="lazy"><?php else: ?><span aria-hidden="true">&#127922;</span><?php endif; ?></span>
      <strong><?= S::e($r['nazov']) ?></strong>
      <span class="drobne"><?= S::e(\implode(' · ', \array_filter([
          (string)($r['rok_czsk'] ?? $r['rok_originalu']),
          Hra::rozsah($r['hraci_od'], $r['hraci_do']) === '' ? '' : Hra::rozsah($r['hraci_od'], $r['hraci_do']) . ' ' . T::text('stolove_hry.hraci'),
          Hra::rozsah($r['minuty_od'], $r['minuty_do']) === '' ? '' : Hra::rozsah($r['minuty_od'], $r['minuty_do']) . ' ' . T::text('stolove_hry.min'),
          $r['vek_od'] === null ? '' : (int)$r['vek_od'] . '+',
      ]))) ?></span>
      <span class="drobne"><?= S::e($r['druhy']) ?></span>
      <span class="sh-stitky">
<?php if ((int)$r['stav'] !== 2): ?><span class="stitok caka"><?= T::t(Hra::STAVY[(int)$r['stav']]) ?></span><?php endif; ?>
<?php if ((int)$r['mam'] === 1): ?><span class="stitok zeleny"><?= T::t('stolove_hry.mam') ?></span><?php endif; ?>
<?php if ((int)$r['chcem'] === 1): ?><span class="stitok sedy"><?= T::t('stolove_hry.chcem') ?></span><?php endif; ?>
<?php if ((int)$r['rozsireni'] > 0): ?><span class="stitok">+<?= (int)$r['rozsireni'] ?></span><?php endif; ?>
      </span>
    </a>
  </li>
<?php endforeach; ?>
</ul>
<?php $str = $d['str']; require __DIR__ . '/strankovanie.php'; ?>
<?php endif; ?>