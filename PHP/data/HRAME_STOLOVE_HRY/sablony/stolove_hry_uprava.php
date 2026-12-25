<?php
declare(strict_types=1);
use Hsh\Jadro\Riadok as R;
use Hsh\Jadro\Sablona as S;
use Hsh\Jadro\Texty as T;
use Hsh\StoloveHry\Hra;
/** @var array<string,mixed> $d */
$data = $d['data'];
$h = $data['hra'] ?? [];
$idHry = (int)$d['id_hry'];
$adresa = '/HRAME_STOLOVE_HRY/stolove_hry/uprava.php' . ($idHry > 0 ? '?id=' . $idHry : '');
$v = static function (string $k, mixed $zDb = null) use ($d, $h): string {
    if (\is_array($d['vstup'])) {
        return \is_string($d['vstup'][$k] ?? null) ? $d['vstup'][$k] : '';
    }
    return (string)($zDb ?? $h[$k] ?? '');
};
$vybraneDruhy = \is_array($d['vstup']) ? \array_map('intval', (array)($d['vstup']['druhy'] ?? [])) : \array_map('intval', \array_column($data['druhy'] ?? [], 'id'));
// jednorazová značka formulára (druhé odoslanie sa nevykoná); hlavné údaje ju nemajú, tie stráži verzia
$raz = static fn(): string => '<input type="hidden" name="raz" value="' . \bin2hex(\random_bytes(8)) . '">';
$skryte = static fn(string $akcia, string $cast, ?int $riadok = null): string => $d['csrf_pole']
    . '<input type="hidden" name="akcia" value="' . $akcia . '"><input type="hidden" name="cast" value="' . $cast . '">'
    . ($akcia === 'zaklad' ? '' : $raz())
    . ($riadok === null ? '' : '<input type="hidden" name="id_riadku" value="' . $riadok . '">'
        . (isset($d['otlacky'][$cast][$riadok]) ? '<input type="hidden" name="otlacok" value="' . S::e($d['otlacky'][$cast][$riadok]) . '">' : ''));
// šípky na zmenu poradia
$sipky = static function (string $cast, int $riadok) use ($skryte, $adresa): void {
    foreach ([-1 => ['hore', 'stolove_hry.hore'], 1 => ['dole', 'stolove_hry.dole']] as $smer => [$druh, $kluc]) {
        echo '<form method="post" action="' . S::e($adresa) . '" class="sh-sipka">' . $skryte('posun', $cast, $riadok)
            . '<input type="hidden" name="smer" value="' . $smer . '">' . R::tlacidloIkona($druh, T::t($kluc)) . '</form>';
    }
};
$zmazat = static function (string $cast, int $riadok, bool $maDeti = false) use ($skryte, $adresa): void {
    echo '<form method="post" action="' . S::e($adresa) . '" class="sh-zmazat"' . ($cast === 'komponenty' ? ' data-naozaj="' . T::t('stolove_hry.naozaj_komponent') . '"' : '') . '>' . $skryte('zmazat_riadok', $cast, $riadok)
        . ($maDeti ? '<label class="volba"><input type="checkbox" class="sh-vypinac" name="aj_podriadene" value="1"> ' . T::t('stolove_hry.aj_podriadene') . '</label> ' : '')
        . R::tlacidloIkona('zmazat', T::t('jadro.akcia.zmazat')) . '</form>';
};
$zoznam = static function (string $k, string $kluc, array $hodnoty) use ($v): void {
    $teraz = $v($k);
    // hodnota mimo ponuky (napr. zo staršieho záznamu) sa pri uložení nesmie stratiť
    if ($teraz !== '' && !\in_array((int)$teraz, $hodnoty, true)) {
        $hodnoty[] = (int)$teraz;
        $hodnoty[0] > $hodnoty[1] ? \rsort($hodnoty) : \sort($hodnoty);
    }
    echo '<p><label for="' . $k . '">' . T::t($kluc) . '</label><select id="' . $k . '" name="' . $k . '"><option value="">' . T::t('stolove_hry.neuvedene') . '</option>';
    foreach ($hodnoty as $h) {
        echo '<option value="' . (int)$h . '"' . ($teraz !== '' && (int)$teraz === (int)$h ? ' selected' : '') . '>' . (int)$h . '</option>';
    }
    echo '</select></p>';
};
$ponuky = $d['ponuky'];
$roky = \range((int)\date('Y') + 1, $ponuky['rok_od']);
// mená: vyberá sa zo zapísaných, nové sa dopíše; výber sa pridá do poľa (stolove_hry.js)
$mena = static function (string $k, string $kluc, array $zapisane) use ($v): void {
    echo '<p class="siroke"><label for="' . $k . '">' . T::t($kluc) . '</label>';
    if ($zapisane !== []) {
        echo '<select data-pridat="' . $k . '" aria-label="' . T::t($kluc) . ': ' . T::t('stolove_hry.vybrat_zo_zapisanych') . '"><option value="">' . T::t('stolove_hry.vybrat_zo_zapisanych') . '</option>';
        foreach ($zapisane as $z) {
            echo '<option>' . S::e($z['nazov']) . '</option>';
        }
        echo '</select>';
    }
    echo '<input id="' . $k . '" name="' . $k . '" type="text" maxlength="1000" value="' . S::e($v($k)) . '"><span class="drobne">' . T::t('stolove_hry.ciarkou') . '</span></p>';
};
$otvorena = static fn(string $c): string => $d['cast'] === $c ? ' open' : '';
?>
<?= $idHry > 0 ? S::spat('/HRAME_STOLOVE_HRY/stolove_hry/hra.php?id=' . $idHry, 'stolove_hry.spat.hra') : S::spat('/HRAME_STOLOVE_HRY/stolove_hry/index.php', 'stolove_hry.spat.zoznam') ?>
<h1><?= S::e($d['nadpis']) ?></h1>
<?php if (!empty($d['hlaska'])): ?>
<p class="hlaska" role="status"><?= S::e($d['hlaska']) ?></p>
<?php endif; ?>
<?php if (!empty($d['chyba'])): ?>
<p class="chyba" role="alert"><?= S::e($d['chyba']) ?><?php if (!empty($d['existujuca'])): ?> <a href="/HRAME_STOLOVE_HRY/stolove_hry/hra.php?id=<?= (int)$d['existujuca']['id'] ?>"><?= T::t('stolove_hry.otvorit_existujucu') ?></a><?php endif; ?></p>
<?php endif; ?>

<?php
$rezim = $d['rezim'];
$zmenene = $rezim === null ? [] : \array_keys($rezim['zmeny']);
?>
<?php if ($rezim !== null): ?>
<section class="blok sh-uprav-hlava">
  <p><?= \Hsh\Jadro\Ikona::svg('upravit_hru') ?> <strong><?= T::t('stolove_hry.rezim_uprav') ?></strong> <span class="stitok caka"><?= T::t(Hra::STAVY[(int)$h['stav']]) ?></span> <span class="drobne"><?= T::t('stolove_hry.vidite_len_vy') ?></span></p>
<?php if ((int)$h['stav'] === 0 && (string)$h['poznamka'] !== ''): ?>
  <p class="upozornenie"><?= T::t('stolove_hry.poznamka') ?>: <?= S::e($h['poznamka']) ?></p>
<?php endif; ?>
<?php if ($rezim['upravuju'] !== []): ?>
  <p class="upozornenie"><?= T::t('stolove_hry.upravuje_aj', ['mena' => \implode(', ', $rezim['upravuju'])]) ?></p>
<?php endif; ?>
<?php if ($rezim['zmeny'] !== []): ?>
  <p class="drobne"><?= T::t('stolove_hry.upravene_bloky', ['bloky' => Hra::menaBlokov($rezim['zmeny'])]) ?></p>
<?php endif; ?>
</section>
<?php endif; ?>
<?php
// hlavička bloku: názov, značka zmeny, ceruzka (po otvorení krížik) a to, čo v bloku teraz je
$bloky = $data === null ? [] : Hra::bloky($data);
$riadkyBloku = static function (string ...$kody) use ($bloky): array {
    $r = [];
    foreach ($kody as $k) {
        $r = [...$r, ...($bloky[$k] ?? [])];
    }
    return $r;
};
$hlava = static function (string $nazov, array $kody, string $prehlad) use ($zmenene): void {
    echo '<summary><h2>' . T::t($nazov) . '</h2>'
        . (\array_intersect($kody, $zmenene) === [] ? '' : ' <span class="sh-upravene">' . T::t('stolove_hry.upravene') . '</span>')
        . '<span class="sh-pero" title="' . T::t('jadro.akcia.upravit') . '">' . \Hsh\Jadro\Ikona::svg('upravit_hru') . \Hsh\Jadro\Ikona::svg('zavriet') . '</span>'
        . '<span class="sh-prehlad">' . ($prehlad !== '' ? $prehlad : '<span class="drobne">' . T::t('stolove_hry.neuvedene') . '</span>') . '</span></summary>';
};
$riadkami = static fn(array $r): string => \implode('', \array_map(static fn(string $x): string => '<span>' . S::e($x) . '</span>', $r));
$trieda = static fn(array $kody): string => 'blok sh-uprav' . (\array_intersect($kody, $zmenene) === [] ? '' : ' sh-zmeneny');
?>
<details class="<?= $trieda(['zaklad', 'druhy']) ?>" id="zaklad"<?= $idHry === 0 ? ' open' : '' ?>>
<?php
$udaje = '';
foreach ($riadkyBloku('zaklad') as $x) {
    [$k, $hodnota] = \array_pad(\explode(': ', $x, 2), 2, '');
    $udaje .= '<span class="sh-udaj"><small>' . S::e($k) . '</small><strong>' . S::e($hodnota) . '</strong></span>';
}
if ($riadkyBloku('druhy') !== []) {
    $udaje .= '<span class="sh-udaj"><small>' . T::t('stolove_hry.pole.druhy') . '</small><strong>' . S::e(\implode(', ', $riadkyBloku('druhy'))) . '</strong></span>';
}
$hlava('stolove_hry.zakladne', ['zaklad', 'druhy'], $udaje);
?>
<?php // automaticky sa ukladá len nová a rozpracovaná hra, aby sa nedokončená úprava zverejnenej hry nezobrazila ostatným ?>
<form id="sh-zaklad" method="post" action="<?= S::e($adresa) ?>" class="sh-form" data-straz<?= $idHry === 0 || (int)($h['stav'] ?? 1) === 0 ? ' data-auto' : '' ?> data-ulozene="<?= T::t('stolove_hry.ulozene_auto') ?>" data-neulozene="<?= T::t('stolove_hry.neulozene_auto') ?>">
  <?= $skryte('zaklad', '') ?>
  <input type="hidden" name="verzia" value="<?= (int)($h['verzia'] ?? 0) ?>">
  <p class="siroke"><label for="nazov"><?= T::t('stolove_hry.pole.nazov') ?></label>
    <input id="nazov" name="nazov" type="text" required maxlength="150" value="<?= S::e($v('nazov')) ?>" data-zrkadlo="nazov"></p>
  <p><label for="typ"><?= T::t('stolove_hry.pole.typ') ?></label><select id="typ" name="typ">
<?php foreach (Hra::TYPY as $hodnota => $kluc): ?>
    <option value="<?= $hodnota ?>"<?= (int)$v('typ') === $hodnota ? ' selected' : '' ?>><?= T::t($kluc) ?></option>
<?php endforeach; ?>
  </select></p>
<?php
// základné hry, ktoré ešte nie sú priradené
$priradene = \array_column(\array_filter($data['vazby'] ?? [], static fn(array $r): bool => (int)$r['smer'] === 0), 'nazov', 'id_hry');
?>
  <p class="siroke"><label for="zakladna"><?= T::t('stolove_hry.pole.zakladna') ?></label><select id="zakladna" name="zakladna">
    <option value=""><?= T::t('stolove_hry.vyber_zakladnu') ?></option>
<?php foreach ($d['zaklady'] as $z): ?>
<?php if ((int)$z['id'] !== $idHry && !isset($priradene[(int)$z['id']])): ?>
    <option value="<?= (int)$z['id'] ?>"<?= (int)$v('zakladna') === (int)$z['id'] ? ' selected' : '' ?>><?= S::e($z['nazov']) ?></option>
<?php endif; ?>
<?php endforeach; ?>
  </select><span class="drobne"><?php if ($priradene !== []): ?><?= S::e(\implode(', ', $priradene)) ?>. <?php endif; ?><?= T::t('stolove_hry.zakladna_popis') ?></span></p>
<?php $zoznam('hraci_od', 'stolove_hry.pole.hraci_od', $ponuky['editor_hraci']); $zoznam('hraci_do', 'stolove_hry.pole.hraci_do', $ponuky['editor_hraci']);
$zoznam('minuty_od', 'stolove_hry.pole.minuty_od', $ponuky['editor_minuty']); $zoznam('minuty_do', 'stolove_hry.pole.minuty_do', $ponuky['editor_minuty']);
$zoznam('vek_od', 'stolove_hry.pole.vek', $ponuky['editor_vek']); ?>
  <p><label for="nahoda"><?= T::t('stolove_hry.pole.nahoda') ?></label><select id="nahoda" name="nahoda">
    <option value=""><?= T::t('stolove_hry.neuvedene') ?></option>
<?php for ($n = 1; $n <= 5; $n++): ?>
    <option value="<?= $n ?>"<?= (int)$v('nahoda') === $n ? ' selected' : '' ?>><?= $n ?>/5</option>
<?php endfor; ?>
  </select></p>
<?php $zoznam('rok_originalu', 'stolove_hry.pole.rok_originalu', $roky); $zoznam('rok_originalu_do', 'stolove_hry.pole.rok_originalu_do', $roky); ?>
  <p><label for="czsk_stav"><?= T::t('stolove_hry.pole.czsk_stav') ?></label><select id="czsk_stav" name="czsk_stav">
<?php foreach (Hra::CZSK as $s => $klucCzsk): ?>
    <option value="<?= $s ?>"<?= $v('czsk_stav') === $s ? ' selected' : '' ?>><?= T::t($klucCzsk) ?></option>
<?php endforeach; ?>
  </select></p>
<?php $zoznam('rok_czsk', 'stolove_hry.pole.rok_czsk', $roky); ?>
<?php $mena('vydavatelia', 'stolove_hry.pole.vydavatelia', $d['vydavatelia_zapisani']); $mena('autori', 'stolove_hry.pole.autori', $d['autori_zapisani']); ?>
  <fieldset class="siroke sh-druhy"><legend><?= T::t('stolove_hry.pole.druhy') ?></legend>
<?php foreach ($d['druhy'] as $r): ?>
    <label class="sh-volba" title="<?= S::e($r['popis']) ?>"><input type="checkbox" class="sh-vypinac" name="druhy[]" value="<?= (int)$r['id'] ?>"<?= \in_array((int)$r['id'], $vybraneDruhy, true) ? ' checked' : '' ?>> <?= S::e($r['nazov']) ?></label>
<?php endforeach; ?>
  </fieldset>
  <p class="siroke sh-ulozit"><button type="submit"><?= \Hsh\Jadro\Ikona::svg('ulozit') ?><?= T::t('jadro.tlacidlo.ulozit') ?></button>
    <button type="button" class="druhe" data-vratit="<?= T::t('stolove_hry.vratit_potvrdenie') ?>" hidden><?= \Hsh\Jadro\Ikona::svg('predvolene') ?><?= T::t('stolove_hry.vratit_zmeny') ?></button>
    <span class="drobne" role="status" data-stav-ulozenia></span></p>
  <div class="siroke"><?= $idHry > 0 ? S::spat('/HRAME_STOLOVE_HRY/stolove_hry/hra.php?id=' . $idHry, 'stolove_hry.spat.hra') : S::spat('/HRAME_STOLOVE_HRY/stolove_hry/index.php', 'stolove_hry.spat.zoznam') ?></div>
</form>
</details>

<?php if ($data !== null) {
    $zmazatObrazok = static function (int $riadok) use ($skryte, $adresa): void {
        echo '<form method="post" action="' . S::e($adresa) . '" class="sh-zmazat" data-naozaj="' . T::t('stolove_hry.naozaj_obrazok') . '">' . $skryte('zmazat_riadok', 'prilohy', $riadok)
            . '<input type="hidden" name="spat" value="obrazky">' . R::tlacidloIkona('zmazat', T::t('jadro.akcia.zmazat')) . '</form>';
    };
    require __DIR__ . '/stolove_hry_sprava_obrazkov.php';
} ?>
<details class="<?= $trieda(['popis']) ?>" id="popis-blok"<?= $idHry === 0 ? ' open' : '' ?>>
<?php $hlava('stolove_hry.pole.popis', ['popis'], $riadkami($riadkyBloku('popis'))); ?>
  <p><textarea id="popis" name="popis" form="sh-zaklad" rows="8" maxlength="10000" data-zrkadlo="popis" aria-label="<?= T::t('stolove_hry.pole.popis') ?>"><?= S::e($v('popis')) ?></textarea></p>
  <p class="sh-ulozit"><button type="submit" form="sh-zaklad"><?= \Hsh\Jadro\Ikona::svg('ulozit') ?><?= T::t('jadro.tlacidlo.ulozit') ?></button></p>
</details>

<?php if ($data === null): ?>
<p class="drobne"><?= T::t('stolove_hry.najprv_ulozit') ?></p>
<?php return; endif; ?>

<details class="<?= $trieda(['obsah']) ?>" id="komponenty"<?= $otvorena('komponenty') ?>>
<?php $hlava('stolove_hry.obsah', ['obsah'], S::e(\implode(' · ', $riadkyBloku('obsah')))); ?>
<?php $druhy = ['polozka' => 'stolove_hry.druh.polozka', 'nadpis' => 'stolove_hry.druh.nadpis'];
$ponuka = [1 => [], 0 => []];
foreach ($d['komponenty'] as $m) {
    $ponuka[(int)$m['z_rodiny']][] = (string)$m['nazov'];
}
// $vyber: zoznam na výber existujúceho komponentu (len v spodnom formulári, v riadkoch stačí našepkávanie)
$formular = static function (?array $k, ?int $nad, bool $vyber = false) use ($skryte, $adresa, $druhy, $ponuka): void { ?>
  <form method="post" action="<?= S::e($adresa) ?>" class="sh-riadkovy">
    <?= $skryte('komponent', 'komponenty', $k === null ? null : (int)$k['id']) ?>
<?php if ($nad !== null): ?>
    <input type="hidden" name="id_nad" value="<?= $nad ?>">
<?php endif; ?>
    <input name="pocet" type="number" min="0" max="100000" class="pocet" value="<?= S::e($k['pocet'] ?? '') ?>" placeholder="<?= T::t('stolove_hry.pole.pocet') ?>" aria-label="<?= T::t('stolove_hry.pole.pocet') ?>">
<?php if ($vyber && $ponuka[1] + $ponuka[0] !== []): ?>
    <select name="existujuci" data-existujuci aria-label="<?= T::t('stolove_hry.ponuka.existujuci') ?>">
      <option value=""><?= T::t('stolove_hry.ponuka.existujuci') ?></option>
<?php foreach ([1 => 'stolove_hry.ponuka.tato', 0 => 'stolove_hry.ponuka.ostatne'] as $skupina => $kluc): ?>
<?php if ($ponuka[$skupina] !== []): ?>
      <optgroup label="<?= T::t($kluc) ?>">
<?php foreach ($ponuka[$skupina] as $meno): ?>
        <option><?= S::e($meno) ?></option>
<?php endforeach; ?>
      </optgroup>
<?php endif; ?>
<?php endforeach; ?>
    </select>
<?php endif; ?>
    <input name="nazov" type="text"<?= $vyber ? '' : ' required' ?> maxlength="150" list="sh-komponenty" autocomplete="off" value="<?= S::e($k['nazov'] ?? '') ?>" placeholder="<?= T::t('role.nazov') ?>" aria-label="<?= T::t('role.nazov') ?>">
    <select name="druh" aria-label="<?= T::t('stolove_hry.pole.druh') ?>">
<?php foreach ($druhy as $kod => $kluc): ?>
      <option value="<?= $kod ?>"<?= ($k['druh'] ?? 'polozka') === $kod ? ' selected' : '' ?>><?= T::t($kluc) ?></option>
<?php endforeach; ?>
    </select>
    <label class="volba"><input type="checkbox" class="sh-vypinac" name="viac" value="1"<?= (int)($k['viac_nez'] ?? 0) === 1 ? ' checked' : '' ?>> <?= T::t('stolove_hry.viac_nez') ?></label>
    <button type="submit"><?= \Hsh\Jadro\Ikona::svg($k === null ? 'pridat' : 'ulozit') ?><?= T::t($k === null ? 'jadro.akcia.pridat' : 'jadro.tlacidlo.ulozit') ?></button>
  </form>
<?php }; ?>
<ul class="sh-zoznam">
<?php foreach (Hra::strom($data['komponenty']) as $k): ?>
  <li class="<?= $k['druh'] === 'nadpis' ? 'nadpis' : ((int)$k['uroven'] === 1 ? 'pod' : '') ?>">
    <span class="text"><?= $k['pocet'] === null ? '' : (int)$k['pocet'] . ((int)$k['viac_nez'] === 1 ? '+' : '') . ' ' ?><?= S::e($k['nazov']) ?></span>
    <span class="nastroje">
<?php $sipky('komponenty', (int)$k['id']); ?>
      <?= R::ceruzka(S::e($k['nazov'])) ?>
<?php $formular($k, null); ?>
<?php if ((int)$k['uroven'] === 0): ?>
        <p class="drobne"><?= T::t('stolove_hry.pridat_pod') ?></p>
<?php $formular(null, (int)$k['id']); ?>
<?php endif; ?>
<?php $zmazat('komponenty', (int)$k['id'], (bool)$k['ma_deti']); ?>
      <?= R::koniec() ?>
    </span>
  </li>
<?php endforeach; ?>
</ul>
<?php $formular(null, null, true); ?>
<p class="drobne"><?= T::t('stolove_hry.komponent_popis') ?></p>
<datalist id="sh-komponenty">
<?php foreach ($d['komponenty'] as $k): ?>
  <option value="<?= S::e($k['nazov']) ?>"></option>
<?php endforeach; ?>
</datalist>
<details class="sh-vlozit"<?= $d['zoznam'] !== null ? ' open' : '' ?>>
  <summary><?= T::t('stolove_hry.vlozit_zoznam') ?></summary>
  <p class="drobne"><?= T::t('stolove_hry.vlozit_popis') ?></p>
  <form method="post" action="<?= S::e($adresa) ?>#komponenty">
    <?= $d['csrf_pole'] . $raz() ?>
    <input type="hidden" name="cast" value="komponenty">
    <textarea name="zoznam" rows="10" maxlength="20000" required data-zoznam aria-label="<?= T::t('stolove_hry.vlozit_zoznam') ?>"><?= S::e($d['zoznam']) ?></textarea>
    <p class="drobne"><?= T::t('stolove_hry.nahlad') ?></p>
    <ul class="sh-obsah" data-zoznam-nahlad>
<?php foreach (Hra::riadkyZoznamu((string)$d['zoznam']) as $r): ?>
      <li class="<?= $r['druh'] === 'nadpis' ? 'nadpis' : ($r['uroven'] === 1 ? 'pod' : '') ?>"><span class="pocet"><?= $r['pocet'] === null ? '' : $r['pocet'] . ($r['viac'] === 1 ? '+' : '') ?></span> <?= S::e($r['nazov']) ?></li>
<?php endforeach; ?>
    </ul>
    <p><button type="submit" name="akcia" value="nahlad_zoznam" class="druhe"><?= T::t('stolove_hry.upravit_riadky') ?></button>
<?php if ($d['zoznam'] !== null && $d['zoznam'] !== ''): ?>
      <button type="submit" name="akcia" value="vloz_zoznam"><?= \Hsh\Jadro\Ikona::svg('pridat') ?><?= T::t('stolove_hry.vlozit') ?></button>
<?php endif; ?>
    </p>
  </form>
</details>
</details>

<details class="<?= $trieda(['prilohy']) ?>" id="prilohy"<?= $otvorena('prilohy') ?>>
<?php $hlava('stolove_hry.prilohy', ['prilohy'], $riadkami($riadkyBloku('prilohy'))); ?>
<p class="drobne"><?= T::t('stolove_hry.prilohy_popis') ?> <?= T::t('stolove_hry.skupina_popis') ?> <?= T::t('stolove_hry.subor_popis', ['velkost' => \Hsh\StoloveHry\Subory::najviac()]) ?></p>
<datalist id="sh-skupiny">
<?php foreach (\array_unique(\array_filter(\array_column($data['prilohy'], 'skupina'))) as $skupina): ?>
  <option value="<?= S::e($skupina) ?>"></option>
<?php endforeach; ?>
</datalist>
<?php $priloha = static function (?array $r) use ($skryte, $adresa): void { ?>
  <form method="post" action="<?= S::e($adresa) ?>" class="sh-riadkovy" enctype="multipart/form-data">
    <?= $skryte('priloha', 'prilohy', $r === null ? null : (int)$r['id']) ?>
    <select name="druh" aria-label="<?= T::t('stolove_hry.pole.druh') ?>">
<?php foreach (Hra::DRUHY_PRILOH as $kod => $kluc): ?>
      <option value="<?= $kod ?>"<?= ($r['druh'] ?? 'obrazok') === $kod ? ' selected' : '' ?>><?= T::t($kluc) ?></option>
<?php endforeach; ?>
    </select>
    <input name="nazov" type="text" required maxlength="150" value="<?= S::e($r['nazov'] ?? '') ?>" placeholder="<?= T::t('role.nazov') ?>" aria-label="<?= T::t('role.nazov') ?>">
    <label class="volba sh-subor"><?= T::t('stolove_hry.pole.subor') ?> <input name="subor" type="file" accept=".jpg,.jpeg,.jfif,.png,.gif,.webp,.pdf"></label>
    <input name="cesta" type="text" maxlength="500" value="<?= S::e($r['cesta'] ?? '') ?>" placeholder="<?= T::t('stolove_hry.pole.adresa') ?>" aria-label="<?= T::t('stolove_hry.pole.adresa') ?>">
    <select name="jazyk" aria-label="<?= T::t('stolove_hry.pole.jazyk') ?>">
      <option value=""><?= T::t('stolove_hry.pole.jazyk') ?></option>
<?php foreach (\array_unique(\array_filter([...Hra::JAZYKY, (string)($r['jazyk'] ?? '')])) as $j): ?>
      <option value="<?= S::e($j) ?>"<?= (string)($r['jazyk'] ?? '') === $j ? ' selected' : '' ?>><?= S::e(\mb_strtoupper($j)) ?></option>
<?php endforeach; ?>
    </select>
    <input name="skupina" type="text" maxlength="150" list="sh-skupiny" value="<?= S::e($r['skupina'] ?? '') ?>" placeholder="<?= T::t('stolove_hry.pole.skupina') ?>" aria-label="<?= T::t('stolove_hry.pole.skupina') ?>">
    <label class="volba"><input type="checkbox" class="sh-vypinac" name="hlavny" value="1"<?= (int)($r['hlavny'] ?? 0) === 1 ? ' checked' : '' ?>> <?= T::t('stolove_hry.hlavny_obrazok') ?></label>
    <button type="submit"><?= \Hsh\Jadro\Ikona::svg($r === null ? 'pridat' : 'ulozit') ?><?= T::t($r === null ? 'jadro.akcia.pridat' : 'jadro.tlacidlo.ulozit') ?></button>
  </form>
<?php }; ?>
<ul class="sh-zoznam">
<?php foreach ($data['prilohy'] as $r): ?>
  <li><span class="text"><?= S::e($r['nazov']) ?> <span class="drobne"><?= (string)$r['skupina'] !== '' ? S::e($r['skupina']) : T::t(Hra::DRUHY_PRILOH[$r['druh']]) ?></span></span>
    <span class="nastroje">
<?php $sipky('prilohy', (int)$r['id']); ?>
      <?= R::ceruzka(S::e($r['nazov'])) ?>
<?php $priloha($r); $zmazat('prilohy', (int)$r['id']); ?>
      <?= R::koniec() ?>
    </span>
  </li>
<?php endforeach; ?>
</ul>
<?php $priloha(null); ?>
</details>

<details class="<?= $trieda(['sekcie']) ?>" id="sekcie"<?= $d['cast'] === 'sekcie' || $d['cast'] === 'polozky' ? ' open' : '' ?>>
<?php $hlava('stolove_hry.sekcie', ['sekcie'], $riadkami($riadkyBloku('sekcie'))); ?>
<p class="drobne"><?= T::t('stolove_hry.sekcie_popis') ?></p>
<?php $sekcia = static function (?array $s) use ($skryte, $adresa): void { ?>
  <form method="post" action="<?= S::e($adresa) ?>" class="sh-riadkovy">
    <?= $skryte('sekcia', 'sekcie', $s === null ? null : (int)$s['id']) ?>
    <input name="nadpis" type="text" required maxlength="150" value="<?= S::e($s['nadpis'] ?? '') ?>" placeholder="<?= T::t('stolove_hry.pole.nadpis') ?>" aria-label="<?= T::t('stolove_hry.pole.nadpis') ?>">
    <textarea name="uvod" rows="3" maxlength="5000" placeholder="<?= T::t('stolove_hry.pole.uvod') ?>" aria-label="<?= T::t('stolove_hry.pole.uvod') ?>"><?= S::e($s['uvod'] ?? '') ?></textarea>
    <select name="stlpce" aria-label="<?= T::t('stolove_hry.pole.stlpce') ?>">
      <option value="1"><?= T::t('stolove_hry.stlpec_1') ?></option>
      <option value="2"<?= (int)($s['stlpce'] ?? 1) === 2 ? ' selected' : '' ?>><?= T::t('stolove_hry.stlpce_2') ?></option>
    </select>
    <label class="sh-volba"><input type="checkbox" class="sh-vypinac" name="obrazok_vedla" value="1"<?= (int)($s['obrazok_vedla'] ?? 1) === 1 ? ' checked' : '' ?>><span><?= T::t('stolove_hry.obrazok_vedla') ?></span></label>
    <button type="submit"><?= \Hsh\Jadro\Ikona::svg($s === null ? 'pridat' : 'ulozit') ?><?= T::t($s === null ? 'jadro.akcia.pridat' : 'jadro.tlacidlo.ulozit') ?></button>
  </form>
<?php };
$obrazky = \array_filter($data['prilohy'], static fn(array $r): bool => $r['druh'] === 'obrazok');
$polozka = static function (int $idSekcie, ?array $i) use ($skryte, $adresa, $obrazky): void { ?>
  <form method="post" action="<?= S::e($adresa) ?>" class="sh-riadkovy">
    <?= $skryte('polozka', 'polozky', $i === null ? null : (int)$i['id']) ?>
    <input type="hidden" name="id_sekcie" value="<?= $idSekcie ?>">
    <input name="nazov" type="text" maxlength="150" value="<?= S::e($i['nazov'] ?? '') ?>" placeholder="<?= T::t('role.nazov') ?>" aria-label="<?= T::t('role.nazov') ?>">
    <textarea name="text" rows="3" maxlength="5000" placeholder="<?= T::t('stolove_hry.pole.text') ?>" aria-label="<?= T::t('stolove_hry.pole.text') ?>"><?= S::e($i['text'] ?? '') ?></textarea>
    <select name="id_prilohy" aria-label="<?= T::t('stolove_hry.priloha.obrazok') ?>">
      <option value=""><?= T::t('stolove_hry.bez_obrazka') ?></option>
<?php foreach ($obrazky as $o): ?>
      <option value="<?= (int)$o['id'] ?>"<?= (int)($i['id_prilohy'] ?? 0) === (int)$o['id'] ? ' selected' : '' ?>><?= S::e($o['nazov']) ?></option>
<?php endforeach; ?>
    </select>
    <button type="submit"><?= \Hsh\Jadro\Ikona::svg($i === null ? 'pridat' : 'ulozit') ?><?= T::t($i === null ? 'jadro.akcia.pridat' : 'jadro.tlacidlo.ulozit') ?></button>
  </form>
<?php }; ?>
<?php foreach ($data['sekcie'] as $s): ?>
<div class="sh-sekcia-uprava">
  <ul class="sh-zoznam">
    <li class="nadpis"><span class="text"><?= S::e($s['nadpis']) ?></span>
      <span class="nastroje">
<?php $sipky('sekcie', (int)$s['id']); ?>
        <?= R::ceruzka(S::e($s['nadpis'])) ?>
<?php $sekcia($s); $zmazat('sekcie', (int)$s['id']); ?>
        <?= R::koniec() ?>
      </span>
    </li>
<?php foreach ($data['polozky'] as $i): ?>
<?php if ((int)$i['id_sekcie'] === (int)$s['id']): $co = S::e((string)($i['nazov'] ?: \mb_substr((string)$i['text'], 0, 40))); ?>
    <li class="pod"><span class="text"><?= $co ?></span>
      <span class="nastroje">
<?php $sipky('polozky', (int)$i['id']); ?>
        <?= R::ceruzka($co) ?>
<?php $polozka((int)$s['id'], $i); $zmazat('polozky', (int)$i['id']); ?>
        <?= R::koniec() ?>
      </span>
    </li>
<?php endif; ?>
<?php endforeach; ?>
  </ul>
  <details><summary><?= \Hsh\Jadro\Ikona::svg('pridat') ?><?= T::t('stolove_hry.pridat_polozku') ?></summary><?php $polozka((int)$s['id'], null); ?></details>
</div>
<?php endforeach; ?>
<p class="drobne"><?= T::t('stolove_hry.nova_sekcia') ?></p>
<?php $sekcia(null); ?>
</details>

<details class="<?= $trieda(['vazby']) ?>" id="vazby"<?= $otvorena('vazby') ?>>
<?php $hlava('stolove_hry.rozsirenia', ['vazby'], $riadkami($riadkyBloku('vazby'))); ?>
<ul class="sh-zoznam">
<?php foreach ($data['vazby'] as $r): ?>
  <li><span class="text"><?= S::e($r['nazov']) ?><?php if ((int)$r['smer'] === 0): ?> <span class="drobne"><?= T::t('stolove_hry.patri_k') ?></span><?php endif; ?></span>
    <span class="nastroje"><?php $zmazat('vazby', (int)$r['id']); ?></span></li>
<?php endforeach; ?>
</ul>
<?php if ((int)$h['typ'] === 1): ?>
<form method="post" action="<?= S::e($adresa) ?>" class="sh-riadkovy">
  <?= $skryte('vazba', 'vazby') ?>
  <input name="nazov" type="text" required maxlength="150" list="sh-rozsirenia" autocomplete="off" placeholder="<?= T::t('stolove_hry.pole.nazov_rozsirenia') ?>" aria-label="<?= T::t('stolove_hry.pole.nazov_rozsirenia') ?>">
  <button type="submit"><?= \Hsh\Jadro\Ikona::svg('pridat') ?><?= T::t('jadro.akcia.pridat') ?></button>
</form>
<datalist id="sh-rozsirenia">
<?php foreach ($d['rozsirenia'] as $z): ?>
  <option value="<?= S::e($z['nazov']) ?>"></option>
<?php endforeach; ?>
</datalist>
<?php else: ?>
<p class="drobne"><?= T::t('stolove_hry.zaklad_v_udajoch') ?></p>
<?php endif; ?>
</details>

<?php require __DIR__ . '/stolove_hry_zaznam.php'; ?>

<section class="sh-nahlad">
  <h2><?= T::t('stolove_hry.nahlad_stranky') ?></h2>
  <fieldset class="sh-sirka">
    <legend class="skryte"><?= T::t('stolove_hry.nahlad_stranky') ?></legend>
    <label class="volba"><input type="radio" name="sirka" value="pc" checked> <?= T::t('stolove_hry.pc') ?></label>
    <label class="volba"><input type="radio" name="sirka" value="telefon"> <?= T::t('stolove_hry.telefon') ?></label>
  </fieldset>
  <div class="sh-ram">
    <h1 data-nahlad="nazov"><?= S::e($h['nazov']) ?></h1>
<?php require __DIR__ . '/stolove_hry_karta.php'; ?>
  </div>
</section><?= S::spat('/HRAME_STOLOVE_HRY/stolove_hry/hra.php?id=' . $idHry, 'stolove_hry.spat.hra') ?>

<?php if ($rezim !== null): // spodná lišta: náhľad, uloženie pre seba, odoslanie ?>
<div class="blok sh-lista-uprav">
  <a class="tlacidlo druhe" href="/HRAME_STOLOVE_HRY/stolove_hry/hra.php?id=<?= $idHry ?>" title="<?= T::t('stolove_hry.nahlad_hry') ?>"><?= \Hsh\Jadro\Ikona::svg('nahlad') ?><span><?= T::t('stolove_hry.nahlad_hry') ?></span></a>
<?php if ((int)$h['moja'] === 1): ?>
<?php if ($h['povodna'] !== null): ?>
  <form method="post" action="<?= S::e($adresa) ?>" data-naozaj="<?= T::t('stolove_hry.zrusit_zmeny_naozaj') ?>">
    <?= $d['csrf_pole'] ?><input type="hidden" name="akcia" value="zrusit_zmeny">
    <button type="submit" class="druhe" title="<?= T::t('stolove_hry.zrusit_zmeny') ?>"><?= \Hsh\Jadro\Ikona::svg('vratit') ?><span><?= T::t('stolove_hry.zrusit_zmeny') ?></span></button>
  </form>
<?php elseif ((int)$h['stav'] === 0): ?>
  <form method="post" action="<?= S::e($adresa) ?>">
    <?= $d['csrf_pole'] ?><input type="hidden" name="akcia" value="len_pre_mna">
    <button type="submit" class="druhe"><?= \Hsh\Jadro\Ikona::svg('profil') ?><?= T::t('stolove_hry.len_pre_mna') ?></button>
  </form>
<?php endif; ?>
<?php if ((int)$h['stav'] !== 1): ?>
  <form method="post" action="<?= S::e($adresa) ?>" class="sh-odoslat">
    <?= $d['csrf_pole'] ?><input type="hidden" name="akcia" value="odoslat">
    <input type="text" name="poznamka" maxlength="500" placeholder="<?= T::t('stolove_hry.sprava_k_ziadosti') ?>" aria-label="<?= T::t('stolove_hry.sprava_k_ziadosti') ?>">
    <button type="submit"><?= \Hsh\Jadro\Ikona::svg('na_schvalenie') ?><?= T::t('stolove_hry.poslat_schvalit') ?></button>
  </form>
<?php endif; ?>
<?php endif; ?>
</div>
<?php endif; ?>
