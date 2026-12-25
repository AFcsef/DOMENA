<?php
declare(strict_types=1);
use Hsh\Jadro\Sablona as S;
use Hsh\Jadro\Texty as T;
use Hsh\StoloveHry\Hra;
/** @var array<string,mixed> $d */

// rozbaľovací filter (návrh dizajnu): polia s ikonkami, použité filtre ako štítky
$ikonka = static function (string $ikona): void {
    require __DIR__ . '/ikona.php';
};
// vek: bez výberu dospelý s dieťaťom, po výbere krúžok so zvoleným vekom (mení aj JS)
$ikonaVeku = static function (int $vek) use ($ikonka): void {
    echo '<span class="sh-vek-ikona"><span data-vek-nic' . ($vek > 0 ? ' hidden' : '') . '>';
    $ikonka('vek');
    echo '</span><span data-vek-kruh' . ($vek > 0 ? '' : ' hidden') . '><svg class="ikona" viewBox="0 0 24 24" aria-hidden="true" focusable="false"><circle cx="12" cy="12" r="10.5"/><text x="12" y="15.5" text-anchor="middle">' . ($vek > 0 ? $vek . '+' : '') . '</text></svg></span></span>';
};
$popisPola = static function (string $ikona, string $popis, string $pre = '', int $vek = 0) use ($ikonka, $ikonaVeku): void {
    echo '<' . ($pre === '' ? 'span' : 'label for="' . $pre . '"') . ' class="sh-popis-pola">';
    echo '<span class="sh-ik" title="' . $popis . '">';
    if ($ikona === 'vek') {
        $ikonaVeku($vek);
    } else {
        $ikonka($ikona);
    }
    echo '</span>';
    echo '<span>' . $popis . '</span></' . ($pre === '' ? 'span' : 'label') . '>';
};
// rozbaľovací výber jednej hodnoty vo filtri
$vyber = static function (string $nazov, string $ikona, string $popis, array $moznosti, int|string $teraz) use ($popisPola): void {
    echo '<p class="sh-pole">';
    $popisPola($ikona, $popis, $nazov, $ikona === 'vek' ? (int)$teraz : 0);
    echo '<select id="' . $nazov . '" name="' . $nazov . '">';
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
$polozkyM = [1 => T::text('stolove_hry.polozky_zakladne'), 3 => T::text('stolove_hry.polozky_vsetko')];
// výber viacerých hodnôt (druh hry, vlastník): v políčku najviac dve mená, ostatné ako +N
$viac = static function (string $ikona, string $popis, string $pole, array $moznosti, array $vybrane, bool $hladanie, ?int $vsetci) use ($popisPola, $d): void {
    $ja = (int)($d['ja'] ?? 0);
    $mena = [];
    $ludia = $pole === 'vlastnik';
    $avatar = static fn(array $o): string => '<span class="av av' . ((int)$o['id'] % 6) . '" aria-hidden="true">' . S::e(\mb_strtoupper(\mb_substr((string)$o['meno'], 0, 1))) . '</span>';
    $pocet = static fn(int $n): string => T::text($n === 1 ? 'stolove_hry.pocet_hra' : ($n >= 2 && $n <= 4 ? 'stolove_hry.pocet_hry' : 'stolove_hry.pocet_hier'), ['n' => $n]);
    foreach ($moznosti as $o) {
        if (\in_array((int)$o['id'], $vybrane, true)) {
            $mena[] = (string)$o['meno'];
        }
    }
?>
      <div class="sh-vlastnik<?= $pole === 'druh' ? ' sh-druh-vyber' : ($ludia ? ' sh-ludia' : '') ?>">
        <?php $popisPola($ikona, $popis); ?>
<?php if ($ludia): ?>
        <div class="sh-skupiny" data-skupiny hidden>
          <button type="button" class="sh-skupina" data-oblubeni aria-pressed="false"><?= \Hsh\Jadro\Ikona::svg('hviezda') ?><span><?= T::t('stolove_hry.oblubeni') ?> (<span data-pocet-oblubenych></span>)</span></button>
<?php foreach ($d['moje_skupiny'] as $s): ?>
          <button type="button" class="sh-skupina" data-clenovia="<?= \implode(',', \array_column($s['clenovia'], 'id')) ?>" aria-pressed="false"><?= S::e($s['nazov']) ?> (<?= \count($s['clenovia']) ?>)</button>
<?php endforeach; ?>
          <a class="sh-spravovat" href="/HRAME_STOLOVE_HRY/stolove_hry/ludia.php"><?= \Hsh\Jadro\Ikona::svg('nastavenia') ?><?= T::t('stolove_hry.spravovat_skupiny') ?></a>
        </div>
<?php endif; ?>
        <details data-viac>
          <summary data-vsetko="<?= T::t('stolove_hry.vsetky') ?>"><span data-vybrane><?= $mena === [] ? T::t('stolove_hry.vsetky') : S::e(\implode(', ', \array_slice($mena, 0, 2))) ?></span> <span class="stitok zeleny" data-dalsie<?= \count($mena) > 2 ? '' : ' hidden' ?>>+<?= \max(0, \count($mena) - 2) ?></span></summary>
          <div class="sh-vlastnik-panel">
<?php if ($hladanie): ?>
            <input type="search" data-hladat hidden autocomplete="off" placeholder="<?= T::t('stolove_hry.vlastnici_hladat') ?>" aria-label="<?= T::t('stolove_hry.vlastnici_hladat') ?>">
<?php endif; ?>
            <ul>
<?php if ($ludia): ?>
              <li class="sh-oddiel" data-oddiel="oblubeni">&#9733; <?= T::t('stolove_hry.oblubeni') ?></li>
              <li class="sh-oddiel" data-oddiel="ostatni"><?= T::t('stolove_hry.ostatni') ?></li>
<?php endif; ?>
<?php foreach ($moznosti as $o): ?>
<?php if ($ludia): $hviezda = (int)($o['oblubeny'] ?? 0) === 1; ?>
              <li><label class="sh-volba"><input type="checkbox" name="<?= $pole ?>[]" value="<?= (int)$o['id'] ?>"<?= \in_array((int)$o['id'], $vybrane, true) ? ' checked' : '' ?><?= $hviezda ? ' data-oblubeny' : '' ?>><?= $avatar($o) ?><span data-meno><?= S::e($o['meno']) ?></span> <span class="drobne sh-pocet-hier"><?= S::e($pocet((int)$o['pocet'])) ?></span></label>
<?php if ((int)$o['id'] !== $ja): ?><button type="button" class="sh-hviezda" data-hviezda="<?= (int)$o['id'] ?>" aria-pressed="<?= $hviezda ? 'true' : 'false' ?>" title="<?= T::t($hviezda ? 'stolove_hry.oblubeny_odobrat' : 'stolove_hry.oblubeny_pridat') ?>" data-pridat-text="<?= T::t('stolove_hry.oblubeny_pridat') ?>" data-odobrat-text="<?= T::t('stolove_hry.oblubeny_odobrat') ?>" hidden><?= \Hsh\Jadro\Ikona::svg('hviezda') ?></button><?php else: ?><span class="sh-hviezda"></span><?php endif; ?></li>
<?php else: ?>
              <li><label class="sh-volba"<?= (string)($o['popis'] ?? '') === '' ? '' : ' title="' . S::e($o['popis']) . '"' ?>><input type="checkbox" class="sh-vypinac" name="<?= $pole ?>[]" value="<?= (int)$o['id'] ?>"<?= \in_array((int)$o['id'], $vybrane, true) ? ' checked' : '' ?>><span data-meno><?= S::e($o['meno']) ?></span><?php if (isset($o['pocet'])): ?> <span class="drobne">(<?= (int)$o['pocet'] ?>)</span><?php endif; ?></label></li>
<?php endif; ?>
<?php endforeach; ?>
            </ul>
<?php if ($hladanie): ?>
            <p class="drobne" data-nikto hidden><?= T::t('stolove_hry.vlastnici_nikto') ?></p>
<?php endif; ?>
<?php if ($ludia): ?>
            <div class="sh-ulozit-vyber" data-ulozit-vyber hidden>
              <input type="text" maxlength="40" placeholder="<?= T::t('stolove_hry.skupina_nazov') ?>" aria-label="<?= T::t('stolove_hry.skupina_nazov') ?>">
              <button type="button" class="druhe"><?= T::t('stolove_hry.skupina_ulozit_vyber') ?></button>
              <p class="chyba" role="alert" hidden></p>
            </div>
<?php endif; ?>
          </div>
        </details>
<?php if ($vsetci !== null): ?>
        <fieldset class="sh-rezim">
          <legend><?= T::t('stolove_hry.vlastnici_rezim') ?></legend>
          <label><input type="radio" name="vsetci" value="1"<?= $vsetci === 1 ? ' checked' : '' ?>><span><?= T::t('stolove_hry.vlastnici_vsetci') ?></span></label>
          <label><input type="radio" name="vsetci" value="0"<?= $vsetci === 0 ? ' checked' : '' ?>><span><?= T::t('stolove_hry.vlastnici_aspon') ?></span></label>
        </fieldset>
<?php endif; ?>
      </div>
<?php };
$druhyM = \array_map(static fn(array $r): array => ['id' => $r['id'], 'meno' => $r['nazov'], 'popis' => $r['popis'] ?? ''], $d['druhy']);

// použité filtre: štítok a adresa bez neho
$adresa = '/HRAME_STOLOVE_HRY/stolove_hry/index.php';
$filter = $d['str']['filter'];
$bez = static function (array $kluce, ?string $pole = null, int $hodnota = 0) use ($filter, $adresa): string {
    $f = $filter;
    foreach ($kluce as $k) {
        unset($f[$k]);
    }
    if ($pole !== null) {
        $f[$pole] = \array_values(\array_diff($f[$pole] ?? [], [$hodnota]));
        if ($f[$pole] === []) {
            unset($f[$pole]);
        }
    }
    return $adresa . ($f !== [] ? '?' . \http_build_query($f) : '');
};
$stitky = [];
if ($d['hladaj'] !== '') {
    $stitky[] = [T::text('stolove_hry.hladane') . ': ' . $d['hladaj'], $bez(['hladaj'])];
}
foreach ([['hraci', $d['hraci'], $hraciM, 'stolove_hry.filter_hraci'], ['hraci_max', $d['hraci_max'], $hraciM, 'stolove_hry.filter_hraci_max'],
    ['minuty', $d['minuty'], $minutyM, 'stolove_hry.pole.minuty'], ['vek', $d['vek'], $vekM, 'stolove_hry.filter_vek'],
    ['nahoda', $d['nahoda'], $nahodaM, 'stolove_hry.pole.nahoda']] as [$kluc, $hodnota, $moznosti, $popis]) {
    if ($hodnota > 0) {
        $stitky[] = [T::text($popis) . ': ' . ($moznosti[$hodnota] ?? $hodnota), $bez([$kluc])];
    }
}
foreach ($d['druhy'] as $r) {
    if (\in_array((int)$r['id'], $d['druhy_vybrane'], true)) {
        $stitky[] = [T::text('stolove_hry.pole.druhy') . ': ' . $r['nazov'], $bez([], 'druh', (int)$r['id'])];
    }
}
if (isset($filter['polozky'])) {
    $stitky[] = [$polozkyM[$d['polozky']] ?? '', $bez(['polozky'])];
}
foreach (['mam' => 'stolove_hry.mam', 'chcem' => 'stolove_hry.chcem'] as $kluc => $popis) {
    if (isset($filter[$kluc])) {
        $stitky[] = [T::text($popis), $bez([$kluc])];
    }
}
if (isset($filter['vyber'])) {
    $stitky[] = [T::text($filter['vyber'] === 'navrhy' ? 'stolove_hry.stav.navrhy' : 'stolove_hry.stav.koncepty'), $bez(['vyber'])];
}
foreach ($d['ponuka_vlastnikov'] as $o) {
    if (\in_array((int)$o['id'], $d['vlastnici'], true)) {
        $stitky[] = [T::text('stolove_hry.vlastnici') . ': ' . $o['meno'], $bez(['vsetci'], 'vlastnik', (int)$o['id'])];
    }
}
$pocetFiltrov = \count($stitky) - ($d['hladaj'] !== '' ? 1 : 0);
?>
<div class="sh-hlava">
  <h1><?= T::t('stolove_hry.menu') ?></h1>
  <p class="drobne sh-pocty">
    <span title="<?= T::t('stolove_hry.menu') ?>"><?php $ikonka('krabica'); ?> <?= (int)$d['pocty']['hry'] ?></span>
    <span title="<?= T::t('stolove_hry.rozsirenia') ?>"><?php $ikonka('puzzle'); ?> <?= (int)$d['pocty']['rozsirenia'] ?></span>
  </p>
</div>
<?php if ($d['uvod'] !== null) { require __DIR__ . '/uvod_oznamy.php'; } ?>
<?php if (!empty($d['hlaska'])): ?>
<p class="hlaska" role="status"><?= S::e($d['hlaska']) ?></p>
<?php endif; ?>
<?php foreach ($d['oznamenia'] as $o): ?>
<p class="hlaska" role="status"><a href="/HRAME_STOLOVE_HRY/stolove_hry/hra.php?id=<?= (int)$o['id'] ?>"><?= T::t((int)$o['oznamenie'] === 1 ? 'stolove_hry.zverejnena' : 'stolove_hry.vratena', ['hra' => $o['nazov']]) ?></a><?php if ((string)$o['poznamka'] !== ''): ?><br><span class="drobne"><?= S::e($o['poznamka']) ?></span><?php endif; ?></p>
<?php endforeach; ?>
<?php if ($d['ponuka_vlastnikov'] !== []): ?>
<form method="post" action="<?= $adresa ?>" data-oblubeny-form hidden><?= $d['csrf_pole'] ?? '' ?><input type="hidden" name="akcia" value="oblubeny"><input type="hidden" name="id"><input type="hidden" name="zapnute"><input type="hidden" name="nazov"><input type="hidden" name="clenovia"></form>
<?php endif; ?>
<form method="get" action="<?= $adresa ?>" class="blok sh-filter" data-filter>
  <input type="checkbox" id="sh-filtre" class="sh-filtre-prepinac">
  <div class="sh-hladanie">
    <span class="sh-lupa"><span class="sh-lupa-ik" title="<?= T::t('stolove_hry.hladat_hru') ?>"><?php $ikonka('lupa'); ?></span><input id="hladaj" name="hladaj" type="search" maxlength="100" value="<?= S::e($d['hladaj']) ?>" placeholder="<?= T::t('stolove_hry.hladat_hru') ?>" aria-label="<?= T::t('stolove_hry.hladat_hru') ?>"></span>
    <label for="sh-filtre" class="sh-filtre-tlac" title="<?= T::t('stolove_hry.filtre') ?>"><?php $ikonka('filter'); ?><span class="sh-slovo"><?= T::t('stolove_hry.filtre') ?></span><?php if ($pocetFiltrov > 0): ?> <span class="sh-pocet"><?= $pocetFiltrov ?></span><?php endif; ?><span class="sh-sipka"><?php $ikonka('sipka'); ?></span></label>
  </div>
  <label for="sh-filtre" class="sh-zaves" aria-hidden="true"></label>
  <div class="sh-panel">
    <div class="sh-panel-hlava">
      <strong><?= T::t('stolove_hry.filtre') ?></strong>
      <a href="<?= $adresa ?>"><?= \Hsh\Jadro\Ikona::svg('zrusit') ?><?= T::t('stolove_hry.zrusit_filter') ?></a>
    </div>
    <div class="sh-polia">
<?php
$vyber('hraci', 'hraci', T::t('stolove_hry.filter_hraci'), $hraciM, $d['hraci'] ?: 1);
$vyber('hraci_max', 'hraci', T::t('stolove_hry.filter_hraci_max'), [0 => T::text('stolove_hry.bez_obmedzenia')] + $hraciM, $d['hraci_max']);
$vyber('minuty', 'hodiny', T::t('stolove_hry.pole.minuty'), $minutyM, $d['minuty']);
$vyber('vek', 'vek', T::t('stolove_hry.filter_vek'), $vekM, $d['vek']);
$viac('stitok', T::t('stolove_hry.pole.druhy'), 'druh', $druhyM, $d['druhy_vybrane'], false, null);
?>
      <div class="sh-pole sh-kocky">
        <?php $popisPola('kocka', T::t('stolove_hry.pole.nahoda')); ?>
        <span class="sh-kocky-volby" role="radiogroup" aria-label="<?= T::t('stolove_hry.pole.nahoda') ?>">
<?php foreach ($nahodaM as $hodnota => $text): ?>
          <label title="<?= $hodnota === 0 ? S::e($text) : T::t('stolove_hry.pole.nahoda') . ' ' . S::e($text) ?>"><input type="radio" name="nahoda" value="<?= $hodnota ?>" aria-label="<?= S::e($text) ?>"<?= (int)$d['nahoda'] === $hodnota ? ' checked' : '' ?>><span><?php if ($hodnota === 0): ?><?= S::e($text) ?><?php else: $ikonka('kocka' . $hodnota); endif; ?></span></label>
<?php endforeach; ?>
        </span>
      </div>
<?php
$vyber('polozky', 'krabica', T::t('stolove_hry.polozky'), $polozkyM, $d['polozky']);
if ($d['ponuka_vlastnikov'] !== []) {
    $viac('osoba', T::t('stolove_hry.vlastnici'), 'vlastnik', $d['ponuka_vlastnikov'], $d['vlastnici'], true, $d['vsetci']);
}
?>
<?php if (!$d['verejnost']): ?>
<?php foreach (['mam' => ['mam', 'stolove_hry.mam'], 'chcem' => ['srdce', 'stolove_hry.chcem']] as $kluc => [$ikona, $popis]): ?>
      <label class="sh-prepinac-pole"><span class="sh-ik" title="<?= T::t($popis) ?>"><?php $ikonka($ikona); ?></span><span><?= T::t($popis) ?></span><input type="checkbox" class="sh-vypinac" name="<?= $kluc ?>" value="1"<?= $d[$kluc] ? ' checked' : '' ?>></label>
<?php endforeach; ?>
<?php endif; ?>
    </div>
<?php foreach (['zorad', 'smer'] as $k): if (isset($filter[$k])): ?>
    <input type="hidden" name="<?= $k ?>" value="<?= S::e($filter[$k]) ?>">
<?php endif; endforeach; ?>
<?php if (isset($filter['vyber'])): ?>
    <input type="hidden" name="vyber" value="<?= S::e($filter['vyber']) ?>">
<?php endif; ?>
    <div class="sh-tlacidla">
<?php if ($d['filtrovane']): ?>
      <a class="tlacidlo druhe" href="<?= $adresa ?>"><?= \Hsh\Jadro\Ikona::svg('zrusit') ?><?= T::t('stolove_hry.zrusit_filter') ?></a>
<?php endif; ?>
      <button type="submit" title="<?= T::t('stolove_hry.zobrazit_hry') ?>"><?php $ikonka('lupa'); ?><span><?= T::t('stolove_hry.zobrazit_hry') ?></span> <span data-pocet>(<?= (int)$d['str']['celkom'] ?>)</span></button>
    </div>
  </div>
<?php if ($d['filtrovane']): ?>
  <div class="sh-pouzite">
<?php if ($stitky !== []): ?>
    <span class="drobne"><?= T::t('stolove_hry.pouzite') ?></span>
<?php foreach ($stitky as [$text, $url]): ?>
    <a class="sh-stitok-filtra" href="<?= S::e($url) ?>" title="<?= T::t('stolove_hry.zrusit_filter') ?>"><?= S::e($text) ?> <span aria-hidden="true">&#215;</span></a>
<?php endforeach; ?>
<?php endif; ?>
    <span class="drobne sh-najdene"><?= T::t('stolove_hry.najdene_pocet', ['pocet' => (int)$d['str']['celkom']]) ?></span>
  </div>
<?php endif; ?>
</form>
<?php if ($d['moze_pridat']): ?>
<p class="sh-pridat"><a class="tlacidlo" href="/HRAME_STOLOVE_HRY/stolove_hry/uprava.php"><?= \Hsh\Jadro\Ikona::svg('pridat') ?><?= T::t('stolove_hry.pridat') ?></a>
  <a href="<?= $adresa ?>?vyber=koncepty"><?= \Hsh\Jadro\Ikona::svg('rozpracovane') ?><?= T::t('stolove_hry.stav.koncepty') ?></a>
<?php if ($d['smie_schvalit']): ?>
  <a href="<?= $adresa ?>?vyber=navrhy"><?= \Hsh\Jadro\Ikona::svg('na_schvalenie') ?><?= T::t('stolove_hry.stav.navrhy') ?></a>
<?php endif; ?>
<?php if ($d['moze_zmazat']): ?>
  <a href="/HRAME_STOLOVE_HRY/stolove_hry/zmazane.php"><?= \Hsh\Jadro\Ikona::svg('kos') ?><?= T::t('stolove_hry.kos_nadpis') ?></a>
<?php endif; ?></p>
<?php endif; ?>
<?php if ($d['hry'] === []): ?>
<p><?= T::t('stolove_hry.ziadne') ?></p>
<?php else: ?>
<?php
$zorad = $d['zorad'];
$verejnost = (bool)$d['verejnost'];
$karta = static function (array $r) use ($ikonka, $zorad, $verejnost): void {
$typ = (int)$r['typ'];
$nazov = (string)$r['nazov'];
$zaklad = $typ === 1 ? '' : (string)$r['zaklad'];
// pri rozšírení sa neopakuje názov základnej hry; poradie ide do druhého riadku
$poradie = '';
if ($zaklad !== '' && \str_starts_with($nazov, $zaklad)) {
    $nazov = (string)\preg_replace('/^[\s:–—-]+/u', '', \substr($nazov, \strlen($zaklad))) ?: (string)$r['nazov'];
}
if ($zaklad !== '' && \preg_match('/^(\d+)\.\s*rozšírenie\s+(.+)$/u', $nazov, $m) === 1) {
    [$poradie, $nazov] = [' ' . (int)$m[1], $m[2]];
}
$minut = Hra::rozsah($r['minuty_od'], $r['minuty_do']);
$hraci = Hra::rozsah($r['hraci_od'], $r['hraci_do']);
$rok = (string)($r['rok_originalu'] ?? $r['rok_czsk'] ?? '');
$nahoda = (int)($r['nahoda'] ?? 0);
$nahoda = $nahoda >= 1 && $nahoda <= 5 ? $nahoda : 0;
// vždy päť údajov v rovnakom poradí, chýbajúci ako pomlčka
$udaje = [
    ['kalendar', $rok, T::t('stolove_hry.karta.rok'), $r['rok_originalu'] !== null || $rok === '' ? 'stolove_hry.pole.rok_originalu' : 'stolove_hry.pole.rok_czsk'],
    ['hraci', $hraci, T::t('stolove_hry.hraci'), 'stolove_hry.pole.hraci'],
    ['hodiny', $minut, T::t('stolove_hry.min'), 'stolove_hry.pole.minuty'],
    ['vek', $r['vek_od'] === null ? '' : (int)$r['vek_od'] . '+', T::t('stolove_hry.filter_vek'), 'stolove_hry.pole.vek'],
    ['kocka' . ($nahoda ?: ''), $nahoda === 0 ? '' : $nahoda . '/5', T::t('stolove_hry.pole.nahoda'), 'stolove_hry.pole.nahoda'],
    // šiesty stĺpec vedľa náhody: rozšírenia zapísané na webe, prihlásenému tie z jeho zbierky
    ['puzzle', (int)$r['rozsireni'] > 0 ? (string)(int)$r[$verejnost ? 'rozsireni' : 'moje_rozsireni'] : '', T::t($verejnost ? 'stolove_hry.karta.rozsirenia' : 'stolove_hry.karta.moje'),
        $verejnost ? 'stolove_hry.karta.rozsirenia_na_webe' : 'stolove_hry.karta.rozsirenia_moje'],
];
$kratke = \array_filter([$hraci === '' ? '' : $hraci . ' ' . T::text('stolove_hry.hraci'), $minut === '' ? '' : $minut . ' ' . T::text('stolove_hry.min')]);
?>
  <li class="blok sh-hra<?= $typ === 1 ? '' : ' sh-roz' ?>">
    <a href="/HRAME_STOLOVE_HRY/stolove_hry/hra.php?id=<?= (int)$r['id'] ?>">
      <span class="sh-nahlad-obr sh-farba<?= (int)$r['id'] % 6 ?>">
<?php if (\str_starts_with((string)$r['obrazok'], '/')): ?>
        <img src="<?= S::e(\Hsh\StoloveHry\Subory::nahladAdresa((string)$r['obrazok'])) ?>" alt="" loading="lazy">
<?php else: ?>
        <span aria-hidden="true"><?= S::e(\mb_strtoupper(\mb_substr($nazov, 0, 1))) ?></span>
<?php endif; ?>
      </span>
      <span class="sh-hlavicka">
        <?php if ($typ !== 1) { require __DIR__ . '/stolove_hry_znacka.php'; } ?>
        <span class="sh-telo">
          <strong title="<?= S::e($nazov) ?>"><?= S::e($nazov) ?></strong>
          <span class="sh-typ"><?= T::t(Hra::TYPY[$typ] ?? Hra::TYPY[1]) ?><?= S::e($poradie) ?><?= $zaklad === '' ? '' : ' · ' . S::e($zaklad) ?></span>
<?php if ((string)$r['s_rozsirenim'] !== ''): ?>
          <span class="drobne"><?= T::t('stolove_hry.s_rozsirenim', ['nazvy' => \explode(', ', (string)$r['s_rozsirenim'])[0]]) ?><?= \substr_count((string)$r['s_rozsirenim'], ', ') > 0 ? ' +' . \substr_count((string)$r['s_rozsirenim'], ', ') : '' ?></span>
<?php endif; ?>
<?php if ($zorad === 'vydavatel' && (string)($r['vydavatel'] ?? '') !== ''): ?>
          <span class="drobne sh-vydavatel" title="<?= T::t('stolove_hry.zorad.vydavatel') ?>: <?= S::e($r['vydavatel']) ?>"><?= S::e($r['vydavatel']) ?></span>
<?php endif; ?>
<?php if ((string)$r['najdene'] !== ''): ?>
          <span class="drobne"><?= T::t('stolove_hry.najdene_rozsirenie', ['nazvy' => $r['najdene']]) ?></span>
<?php endif; ?>
        </span>
      </span>
<?php if ($kratke !== []): ?>
      <span class="sh-kratke"><?= S::e(\implode(' · ', $kratke)) ?></span>
<?php endif; ?>
      <span class="sh-patka">
<?php foreach ($udaje as [$ikona, $hodnota, $popis, $bublina]): ?>
        <span title="<?= T::t($bublina) ?>"><?php $ikonka($ikona); ?><b><?= $hodnota === '' ? '—' : S::e($hodnota) ?></b><small><?= $popis ?></small></span>
<?php endforeach; ?>
      </span>
<?php if ((int)$r['stav'] !== 2 || (int)$r['mam'] === 1 || (int)$r['chcem'] === 1): ?>
      <span class="sh-stitky">
<?php if ((int)$r['stav'] !== 2): ?><span class="stitok caka"><?= T::t(Hra::STAVY[(int)$r['stav']]) ?></span><?php endif; ?>
<?php if ((int)$r['mam'] === 1): ?><span class="stitok zeleny"><?= T::t('stolove_hry.mam') ?></span><?php endif; ?>
<?php if ((int)$r['chcem'] === 1): ?><span class="stitok sedy"><?= T::t('stolove_hry.chcem') ?></span><?php endif; ?>
      </span>
<?php endif; ?>
    </a>
  </li>
<?php
};
$mriezka = '<ul class="sh-mriezka sh-karty" data-velkost="' . (int)$d['velkost'] . '" data-stlpce="' . (int)$d['stlpce'] . '">';
// prepínač veľkosti: na PC tri veľkosti, na telefóne jeden alebo dva stĺpce
$volby = [
    'velkost' => [1 => ['mriezka', 'vzhlad.zaoblenie.male'], 2 => ['riadky', 'vzhlad.zaoblenie.stredne'], 3 => ['stvorec', 'vzhlad.zaoblenie.velke']],
    'stlpce' => [1 => ['stvorec', 'stolove_hry.stlpce_jeden'], 2 => ['stlpce', 'stolove_hry.stlpce_dva']],
];
// zoradenie: výber a smer (šípka); predvolene názov od A po Z
$zoradenia = ['nazov' => ['pismeno', 'role.nazov'], 'rok' => ['kalendar', 'stolove_hry.zorad.rok'], 'hraci' => ['hraci', 'stolove_hry.pole.hraci'],
    'dlzka' => ['hodiny', 'stolove_hry.pole.minuty'], 'vek' => ['vek', 'stolove_hry.filter_vek'], 'nahoda' => ['kocka3', 'stolove_hry.pole.nahoda'],
    'vydavatel' => ['vydavatel', 'stolove_hry.zorad.vydavatel'], 'pridane' => ['plus', 'stolove_hry.zorad.pridane']];
$zoradAdresa = static function (string $zorad, int $opacne) use ($filter, $adresa): string {
    unset($filter['zorad'], $filter['smer']);
    $filter += \array_filter(['zorad' => $zorad === 'nazov' ? '' : $zorad, 'smer' => $opacne === 1 ? 'z' : '']);
    return $adresa . ($filter !== [] ? '?' . \http_build_query($filter) : '');
};
// naposledy pridané sú predvolene zostupne
$sipka = ($d['opacne'] === 1) !== ($d['zorad'] === 'pridane') ? 'dole' : 'hore';
$smer = static function () use ($d, $zoradAdresa, $sipka, $ikonka): void {
    echo '<a class="sh-smer" href="' . S::e($zoradAdresa($d['zorad'], 1 - $d['opacne'])) . '" title="' . T::t('stolove_hry.zorad.smer') . '" aria-label="' . T::t('stolove_hry.zorad.smer') . '">';
    $ikonka($sipka);
    echo '</a>';
};
?>
<div class="sh-lista">
<div class="sh-zoradit">
  <details data-viac>
    <summary title="<?= T::t('stolove_hry.zoradit') ?>"><?php $ikonka('zoradit'); ?><span class="sh-slovo"><?= T::t('stolove_hry.zoradit') ?>:</span> <strong><?= T::t($zoradenia[$d['zorad']][1]) ?></strong><?php $ikonka('sipka'); ?></summary>
    <div class="sh-ponuka-zorad">
      <p class="sh-ponuka-hlava"><strong><?= T::t('stolove_hry.zoradit') ?></strong><?php $smer(); ?></p>
      <ul>
<?php foreach ($zoradenia as $kluc => [$ikona, $popis]): ?>
        <li><a href="<?= S::e($zoradAdresa($kluc, 0)) ?>" title="<?= T::t($popis) ?>"<?= $d['zorad'] === $kluc ? ' aria-current="true"' : '' ?>><?php $ikonka($ikona); ?><span><?= T::t($popis) ?></span><?php if ($d['zorad'] === $kluc) { $ikonka('fajka'); } ?></a></li>
<?php endforeach; ?>
      </ul>
    </div>
  </details>
  <?php $smer(); ?>

</div>
<form method="post" action="/HRAME_STOLOVE_HRY/stolove_hry/zobrazenie.php" class="sh-velkosti">
  <?= $d['csrf_pole'] ?>
  <input type="hidden" name="spat" value="<?= S::e($d['spat']) ?>">
  <span class="drobne"><?= T::t('stolove_hry.velkost_nahladov') ?></span>
<?php foreach ($volby as $pole => $moznosti): ?>
  <span class="sh-prepinac-velkosti sh-pre-<?= $pole ?>" role="group" aria-label="<?= T::t('stolove_hry.velkost_nahladov') ?>">
<?php foreach ($moznosti as $hodnota => [$ikona, $popis]): ?>
    <button type="submit" name="<?= $pole ?>" value="<?= $hodnota ?>" title="<?= T::t($popis) ?>" aria-label="<?= T::t($popis) ?>" aria-pressed="<?= (int)$d[$pole] === $hodnota ? 'true' : 'false' ?>"><?php $ikonka($ikona); ?></button>
<?php endforeach; ?>
  </span>
<?php endforeach; ?>
</form>
</div>
<?php if ($d['skupiny'] === null): ?>
<?= $mriezka ?>

<?php foreach ($d['hry'] as $r) { $karta($r); } ?>
</ul>
<?php else: // hra so svojimi rozšíreniami má vlastný blok; hry bez rozšírení idú vedľa seba v spoločnom ?>
<?php
$bloky = [];
$samostatne = false;
foreach ($d['hry'] as $r) {
    $roz = $d['skupiny'][(int)$r['id']];
    if ($roz === [] && $samostatne) {
        $bloky[\array_key_last($bloky)][] = $r;
    } else {
        $bloky[] = \array_merge([$r], $roz);
    }
    $samostatne = $roz === [];
}
?>
<?php foreach ($bloky as $blok): ?>
<section class="blok sh-skupina">
  <?= $mriezka ?>

<?php foreach ($blok as $r) { $karta($r); } ?>
  </ul>
</section>
<?php endforeach; ?>
<?php endif; ?>
<?php $str = $d['str']; require __DIR__ . '/strankovanie.php'; ?>
<?php endif; ?>
