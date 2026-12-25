<?php
declare(strict_types=1);
use Hsh\Jadro\Sablona as S;
use Hsh\Jadro\Texty as T;
use Hsh\StoloveHry\Hra;
/** @var array<string,mixed> $d */

// rozbaľovací výber jednej hodnoty vo filtri
$vyber = static function (string $nazov, string $popis, array $moznosti, int|string $teraz): void {
    echo '<p class="sh-pole"><label for="' . $nazov . '">' . $popis . '</label><select id="' . $nazov . '" name="' . $nazov . '">';
    foreach ($moznosti as $hodnota => $text) {
        echo '<option value="' . S::e((string)$hodnota) . '"' . ((string)$hodnota === (string)$teraz ? ' selected' : '') . '>' . S::e((string)$text) . '</option>';
    }
    echo '</select></p>';
};
$vsetko = [0 => T::text('stolove_hry.vsetky')];
// ponuky sa menia v nastaveniach hier; posledná voľba počtu hráčov je „viac ako N“ (hodnota N+1)
$najviac = $d['ponuky']['filter_hraci_max'];
$hraciM = [];
foreach (\range(1, $najviac) as $n) {
    $hraciM[$n] = T::text($n === 1 ? 'stolove_hry.hraci_jeden' : ($n < 5 ? 'stolove_hry.hraci_male' : 'stolove_hry.hraci_vela'), ['pocet' => $n]);
}
$hraciM[$najviac + 1] = T::text('stolove_hry.viac_ako', ['pocet' => $najviac]);
$minutyM = $vsetko;
foreach ($d['ponuky']['filter_minuty'] as $n) {
    $minutyM[$n] = T::text('stolove_hry.dlzka_do', ['minuty' => $n]);
}
$dlhe = \max($d['ponuky']['filter_minuty']);
$minutyM[$dlhe + 1] = T::text('stolove_hry.dlzka_nad', ['minuty' => $dlhe]);
$vekM = $vsetko;
foreach ($d['ponuky']['filter_vek'] as $n) {
    $vekM[$n] = T::text('stolove_hry.filter_vek_rokov', ['vek' => $n]);
}
$nahodaM = $vsetko;
foreach (\range(1, 5) as $n) {
    $nahodaM[$n] = $n . '/5';
}
// druhy: prvých šesť a zvolené sú vidieť hneď, ostatné po rozbalení
$hlavne = [];
$dalsie = [];
foreach ($d['druhy'] as $i => $r) {
    if ($i < 6 || \in_array((int)$r['id'], $d['druhy_vybrane'], true)) {
        $hlavne[] = $r;
    } else {
        $dalsie[] = $r;
    }
}
$cip = static function (array $r) use ($d): void {
    echo '<label class="sh-cip"' . ((string)($r['popis'] ?? '') === '' ? '' : ' title="' . S::e($r['popis']) . '"') . '><input type="checkbox" name="druh[]" value="' . (int)$r['id'] . '"'
        . (\in_array((int)$r['id'], $d['druhy_vybrane'], true) ? ' checked' : '') . '><span>' . S::e($r['nazov']) . '</span></label>';
};
$pocetFiltrov = \count(\array_filter([$d['hraci'], $d['hraci_max'], $d['minuty'], $d['vek'], $d['nahoda'], $d['vyber'], $d['vlastnici'], $d['polozky'] !== 1]));
?>
<div class="sh-hlava">
  <h1><?= T::t('stolove_hry.menu') ?></h1>
  <p class="drobne"><?= T::t('stolove_hry.pocty', ['hry' => (int)$d['pocty']['hry'], 'rozsirenia' => (int)$d['pocty']['rozsirenia']]) ?><?php if ($d['filtrovane']): ?><br><?= T::t('stolove_hry.najdene_pocet', ['pocet' => (int)$d['str']['celkom']]) ?><?php endif; ?></p>
</div>
<?php if ($d['uvod'] !== null) { require __DIR__ . '/uvod_oznamy.php'; } ?>
<?php if (!empty($d['hlaska'])): ?>
<p class="hlaska" role="status"><?= S::e($d['hlaska']) ?></p>
<?php endif; ?>
<?php foreach ($d['oznamenia'] as $o): ?>
<p class="hlaska" role="status"><a href="/HRAME_STOLOVE_HRY/stolove_hry/hra.php?id=<?= (int)$o['id'] ?>"><?= T::t((int)$o['oznamenie'] === 1 ? 'stolove_hry.zverejnena' : 'stolove_hry.vratena', ['hra' => $o['nazov']]) ?></a><?php if ((string)$o['poznamka'] !== ''): ?><br><span class="drobne"><?= S::e($o['poznamka']) ?></span><?php endif; ?></p>
<?php endforeach; ?>
<form method="get" action="/HRAME_STOLOVE_HRY/stolove_hry/index.php" class="sh-filter" data-filter>
  <div class="sh-hladanie">
    <input id="hladaj" name="hladaj" type="search" maxlength="100" value="<?= S::e($d['hladaj']) ?>" placeholder="<?= T::t('stolove_hry.hladat_hru') ?>" aria-label="<?= T::t('stolove_hry.hladat_hru') ?>">
    <input type="checkbox" id="sh-filtre" class="sh-filtre-prepinac">
    <label for="sh-filtre" class="sh-filtre-tlac"><?= T::t('stolove_hry.filtre') ?><?php if ($pocetFiltrov > 0): ?> <span class="stitok"><?= $pocetFiltrov ?></span><?php endif; ?></label>
  </div>
  <div class="sh-polia">
<?php
$vyber('hraci', T::t('stolove_hry.filter_hraci'), $hraciM, $d['hraci'] ?: 1);
$vyber('hraci_max', T::t('stolove_hry.filter_hraci_max'), [0 => T::text('stolove_hry.bez_obmedzenia')] + $hraciM, $d['hraci_max']);
$vyber('minuty', T::t('stolove_hry.pole.minuty'), $minutyM, $d['minuty']);
$vyber('vek', T::t('stolove_hry.filter_vek'), $vekM, $d['vek']);
$vyber('nahoda', T::t('stolove_hry.pole.nahoda'), $nahodaM, $d['nahoda']);
$vyber('polozky', T::t('stolove_hry.polozky'), [1 => T::text('stolove_hry.polozky_zakladne'), 3 => T::text('stolove_hry.polozky_vsetko')], $d['polozky']);
if (!$d['verejnost']) {
    $vyber('vyber', T::t('zoznam.stav'), ['' => T::text('stolove_hry.vsetky'), 'mam' => T::text('stolove_hry.mam'), 'chcem' => T::text('stolove_hry.chcem'),
        'navrhy' => T::text('stolove_hry.stav.navrhy'), 'koncepty' => T::text('stolove_hry.stav.koncepty')], $d['vyber']);
}
?>
<?php if (!$d['smie_vlastnikov'] && !$d['verejnost']): ?>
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
  </div>
  <div class="sh-cipy" role="group" aria-label="<?= T::t('stolove_hry.pole.druhy') ?>">
<?php foreach ($hlavne as $r) { $cip($r); } ?>
<?php if ($dalsie !== []): ?>
    <details class="sh-dalsie">
      <summary><?= T::t('stolove_hry.dalsie_typy', ['pocet' => \count($dalsie)]) ?></summary>
      <div><?php foreach ($dalsie as $r) { $cip($r); } ?></div>
    </details>
<?php endif; ?>
  </div>
  <div class="sh-tlacidla">
    <button type="submit" data-bez-js><?= T::t('zoznam.filtrovat') ?></button>
<?php if ($d['filtrovane']): ?>
    <a class="tlacidlo druhe" href="/HRAME_STOLOVE_HRY/stolove_hry/index.php"><?= T::t('stolove_hry.zrusit_filter') ?></a>
<?php endif; ?>
  </div>
</form>
<?php if ($d['moze_pridat']): ?>
<p class="sh-pridat"><a class="tlacidlo" href="/HRAME_STOLOVE_HRY/stolove_hry/uprava.php"><?= T::t('stolove_hry.pridat') ?></a>
  <a href="/HRAME_STOLOVE_HRY/stolove_hry/index.php?vyber=koncepty"><?= T::t('stolove_hry.stav.koncepty') ?></a></p>
<?php endif; ?>
<?php if ($d['hry'] === []): ?>
<p><?= T::t('stolove_hry.ziadne') ?></p>
<?php else: ?>
<?php
$karta = static function (array $r): void {
$minut = Hra::rozsah($r['minuty_od'], $r['minuty_do']);
$pilulky = \array_filter([
    '&#128101;' => Hra::rozsah($r['hraci_od'], $r['hraci_do']),
    '&#9201;' => $minut === '' ? '' : $minut . ' ' . T::text('stolove_hry.min'),
    '' => $r['vek_od'] === null ? '' : (int)$r['vek_od'] . '+',
]);
?>
  <li class="blok sh-hra">
    <a href="/HRAME_STOLOVE_HRY/stolove_hry/hra.php?id=<?= (int)$r['id'] ?>">
      <span class="sh-nahlad-obr sh-farba<?= (int)$r['id'] % 6 ?>">
<?php if (\str_starts_with((string)$r['obrazok'], '/')): ?>
        <img src="<?= S::e($r['obrazok']) ?>" alt="" loading="lazy">
<?php else: ?>
        <span aria-hidden="true"><?= S::e(\mb_strtoupper(\mb_substr((string)$r['nazov'], 0, 1))) ?></span>
<?php endif; ?>
<?php $typ = (int)$r['typ']; require __DIR__ . '/stolove_hry_znacka.php'; ?>
<?php if ((int)$r['rozsireni'] > 0): ?>
        <span class="sh-plus">+<?= (int)$r['rozsireni'] ?></span>
<?php endif; ?>
      </span>
      <span class="sh-telo">
        <strong><?= S::e($r['nazov']) ?></strong>
<?php if ((int)$r['typ'] !== 1 && (string)$r['zaklad'] !== ''): ?>
        <span class="drobne"><?= T::t('stolove_hry.k_hre', ['hra' => $r['zaklad']]) ?></span>
<?php endif; ?>
<?php if ((string)$r['s_rozsirenim'] !== ''): ?>
        <span class="drobne"><?= T::t('stolove_hry.s_rozsirenim', ['nazvy' => \explode(', ', (string)$r['s_rozsirenim'])[0]]) ?><?= \substr_count((string)$r['s_rozsirenim'], ', ') > 0 ? ' +' . \substr_count((string)$r['s_rozsirenim'], ', ') : '' ?></span>
<?php endif; ?>
<?php if ((string)$r['najdene'] !== ''): ?>
        <span class="drobne"><?= T::t('stolove_hry.najdene_rozsirenie', ['nazvy' => $r['najdene']]) ?></span>
<?php endif; ?>
        <span class="drobne sh-rok"><?= S::e((string)($r['rok_originalu'] ?? $r['rok_czsk'] ?? '')) ?></span>
        <span class="sh-stitky">
<?php foreach ($pilulky as $znak => $text): ?>
          <span class="sh-pilulka"><?php if ($znak !== ''): ?><span aria-hidden="true"><?= $znak ?></span> <?php endif; ?><?= S::e($text) ?></span>
<?php endforeach; ?>
<?php if ((int)$r['stav'] !== 2): ?><span class="stitok caka"><?= T::t(Hra::STAVY[(int)$r['stav']]) ?></span><?php endif; ?>
<?php if ((int)$r['mam'] === 1): ?><span class="stitok zeleny"><?= T::t('stolove_hry.mam') ?></span><?php endif; ?>
<?php if ((int)$r['chcem'] === 1): ?><span class="stitok sedy"><?= T::t('stolove_hry.chcem') ?></span><?php endif; ?>
        </span>
      </span>
    </a>
  </li>
<?php
};
?>
<?php if ($d['skupiny'] === null): ?>
<ul class="sh-mriezka">
<?php foreach ($d['hry'] as $r) { $karta($r); } ?>
</ul>
<?php else: // každá hra so svojimi rozšíreniami v samostatnom bloku ?>
<?php foreach ($d['hry'] as $r): ?>
<section class="blok sh-skupina">
  <ul class="sh-mriezka sh-jedna">
<?php $karta($r); ?>
  </ul>
<?php if ($d['skupiny'][(int)$r['id']] !== []): ?>
  <div>
    <h2><?= T::t('stolove_hry.rozsirenia') ?> <span class="stitok zeleny"><?= \count($d['skupiny'][(int)$r['id']]) ?></span></h2>
<?php $zoznam = $d['skupiny'][(int)$r['id']]; $nazovZakladu = (string)$r['nazov']; $teraz = 0; require __DIR__ . '/stolove_hry_rozsirenia.php'; ?>
  </div>
<?php endif; ?>
</section>
<?php endforeach; ?>
<?php endif; ?>
<?php $str = $d['str']; require __DIR__ . '/strankovanie.php'; ?>
<?php endif; ?>
