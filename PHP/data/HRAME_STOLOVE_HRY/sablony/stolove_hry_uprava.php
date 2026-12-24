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
$skryte = static fn(string $akcia, string $cast, ?int $riadok = null): string => $d['csrf_pole']
    . '<input type="hidden" name="akcia" value="' . $akcia . '"><input type="hidden" name="cast" value="' . $cast . '">'
    . ($riadok === null ? '' : '<input type="hidden" name="id_riadku" value="' . $riadok . '">');
// šípky na zmenu poradia
$sipky = static function (string $cast, int $riadok) use ($skryte, $adresa): void {
    foreach ([-1 => ['&uarr;', 'stolove_hry.hore'], 1 => ['&darr;', 'stolove_hry.dole']] as $smer => [$znak, $kluc]) {
        echo '<form method="post" action="' . S::e($adresa) . '" class="sh-sipka">' . $skryte('posun', $cast, $riadok)
            . '<input type="hidden" name="smer" value="' . $smer . '"><button type="submit" class="druhe" title="' . T::t($kluc) . '" aria-label="' . T::t($kluc) . '">' . $znak . '</button></form>';
    }
};
$zmazat = static function (string $cast, int $riadok, bool $maDeti = false) use ($skryte, $adresa): void {
    echo '<form method="post" action="' . S::e($adresa) . '" class="sh-zmazat">' . $skryte('zmazat_riadok', $cast, $riadok)
        . ($maDeti ? '<label class="volba"><input type="checkbox" name="aj_podriadene" value="1"> ' . T::t('stolove_hry.aj_podriadene') . '</label> ' : '')
        . '<button type="submit" class="druhe">' . T::t('jadro.akcia.zmazat') . '</button></form>';
};
$cislo = static function (string $k, string $kluc, int $min, int $max) use ($v): void {
    echo '<p><label for="' . $k . '">' . T::t($kluc) . '</label><input id="' . $k . '" name="' . $k . '" type="number" min="' . $min . '" max="' . $max . '" value="' . S::e($v($k)) . '"></p>';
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

<?php if ($idHry > 0 && (int)$h['stav'] !== 2): ?>
<div class="sh-akcie">
  <span class="stitok caka"><?= T::t(Hra::STAVY[(int)$h['stav']]) ?></span>
<?php if ((int)$h['moja'] === 1): ?>
<?php foreach (\array_filter([1 => (int)$h['stav'] !== 1 ? 'stolove_hry.odoslat' : null, 3 => (int)$h['stav'] === 0 ? 'stolove_hry.len_pre_mna' : null]) as $cil => $kluc): ?>
  <form method="post" action="/HRAME_STOLOVE_HRY/stolove_hry/hra.php?id=<?= $idHry ?>">
    <?= $d['csrf_pole'] ?><input type="hidden" name="akcia" value="stav"><input type="hidden" name="stav" value="<?= $cil ?>">
    <button type="submit" class="druhe"><?= T::t($kluc) ?></button>
  </form>
<?php endforeach; ?>
<?php endif; ?>
</div>
<?php endif; ?>
<details class="blok"<?= $idHry === 0 || $d['cast'] === '' ? ' open' : '' ?>>
<summary><h2><?= T::t('stolove_hry.zakladne') ?></h2></summary>
<?php // automaticky sa ukladá len nová a rozpracovaná hra, aby sa nedokončená úprava zverejnenej hry nezobrazila ostatným ?>
<form method="post" action="<?= S::e($adresa) ?>" class="sh-form" data-straz<?= $idHry === 0 || (int)($h['stav'] ?? 1) === 0 ? ' data-auto' : '' ?> data-ulozene="<?= T::t('stolove_hry.ulozene_auto') ?>" data-neulozene="<?= T::t('stolove_hry.neulozene_auto') ?>">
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
<?php $cislo('hraci_od', 'stolove_hry.pole.hraci_od', 1, 99); $cislo('hraci_do', 'stolove_hry.pole.hraci_do', 1, 99);
$cislo('minuty_od', 'stolove_hry.pole.minuty_od', 1, 6000); $cislo('minuty_do', 'stolove_hry.pole.minuty_do', 1, 6000);
$cislo('vek_od', 'stolove_hry.pole.vek', 1, 99); ?>
  <p><label for="nahoda"><?= T::t('stolove_hry.pole.nahoda') ?></label><select id="nahoda" name="nahoda">
    <option value=""><?= T::t('stolove_hry.neuvedene') ?></option>
<?php for ($n = 1; $n <= 5; $n++): ?>
    <option value="<?= $n ?>"<?= (int)$v('nahoda') === $n ? ' selected' : '' ?>><?= $n ?>/5</option>
<?php endfor; ?>
  </select></p>
<?php $cislo('rok_originalu', 'stolove_hry.pole.rok_originalu', 1800, 2200); $cislo('rok_originalu_do', 'stolove_hry.pole.rok_originalu_do', 1800, 2200); ?>
  <p><label for="czsk_stav"><?= T::t('stolove_hry.pole.czsk_stav') ?></label><select id="czsk_stav" name="czsk_stav">
<?php foreach (Hra::CZSK as $s => $klucCzsk): ?>
    <option value="<?= $s ?>"<?= $v('czsk_stav') === $s ? ' selected' : '' ?>><?= T::t($klucCzsk) ?></option>
<?php endforeach; ?>
  </select></p>
<?php $cislo('rok_czsk', 'stolove_hry.pole.rok_czsk', 1800, 2200); ?>
  <p class="siroke"><label for="vydavatelia"><?= T::t('stolove_hry.pole.vydavatelia') ?></label>
    <input id="vydavatelia" name="vydavatelia" type="text" maxlength="1000" value="<?= S::e($v('vydavatelia')) ?>"><span class="drobne"><?= T::t('stolove_hry.ciarkou') ?></span></p>
  <p class="siroke"><label for="autori"><?= T::t('stolove_hry.pole.autori') ?></label>
    <input id="autori" name="autori" type="text" maxlength="1000" value="<?= S::e($v('autori')) ?>"><span class="drobne"><?= T::t('stolove_hry.ciarkou') ?></span></p>
  <fieldset class="siroke sh-druhy"><legend><?= T::t('stolove_hry.pole.druhy') ?></legend>
<?php foreach ($d['druhy'] as $r): ?>
    <label class="volba" title="<?= S::e($r['popis']) ?>"><input type="checkbox" name="druhy[]" value="<?= (int)$r['id'] ?>"<?= \in_array((int)$r['id'], $vybraneDruhy, true) ? ' checked' : '' ?>> <?= S::e($r['nazov']) ?></label>
<?php endforeach; ?>
  </fieldset>
  <p class="siroke"><label for="popis"><?= T::t('stolove_hry.pole.popis') ?></label>
    <textarea id="popis" name="popis" rows="8" maxlength="10000" data-zrkadlo="popis"><?= S::e($v('popis')) ?></textarea></p>
  <p class="siroke"><button type="submit"><?= T::t('jadro.tlacidlo.ulozit') ?></button> <span class="drobne" role="status" data-stav-ulozenia></span></p>
</form>
</details>

<?php if ($data === null): ?>
<p class="drobne"><?= T::t('stolove_hry.najprv_ulozit') ?></p>
<?php return; endif; ?>

<details class="blok" id="komponenty"<?= $otvorena('komponenty') ?>>
<summary><h2><?= T::t('stolove_hry.obsah') ?></h2></summary>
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
    <label class="volba"><input type="checkbox" name="viac" value="1"<?= (int)($k['viac_nez'] ?? 0) === 1 ? ' checked' : '' ?>> <?= T::t('stolove_hry.viac_nez') ?></label>
    <button type="submit"><?= T::t($k === null ? 'jadro.akcia.pridat' : 'jadro.tlacidlo.ulozit') ?></button>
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
    <?= $d['csrf_pole'] ?>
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
      <button type="submit" name="akcia" value="vloz_zoznam"><?= T::t('stolove_hry.vlozit') ?></button>
<?php endif; ?>
    </p>
  </form>
</details>
</details>

<details class="blok" id="prilohy"<?= $otvorena('prilohy') ?>>
<summary><h2><?= T::t('stolove_hry.prilohy') ?></h2></summary>
<p class="drobne"><?= T::t('stolove_hry.prilohy_popis') ?> <?= T::t('stolove_hry.skupina_popis') ?></p>
<datalist id="sh-skupiny">
<?php foreach (\array_unique(\array_filter(\array_column($data['prilohy'], 'skupina'))) as $skupina): ?>
  <option value="<?= S::e($skupina) ?>"></option>
<?php endforeach; ?>
</datalist>
<?php $priloha = static function (?array $r) use ($skryte, $adresa): void { ?>
  <form method="post" action="<?= S::e($adresa) ?>" class="sh-riadkovy">
    <?= $skryte('priloha', 'prilohy', $r === null ? null : (int)$r['id']) ?>
    <select name="druh" aria-label="<?= T::t('stolove_hry.pole.druh') ?>">
<?php foreach (Hra::DRUHY_PRILOH as $kod => $kluc): ?>
      <option value="<?= $kod ?>"<?= ($r['druh'] ?? 'obrazok') === $kod ? ' selected' : '' ?>><?= T::t($kluc) ?></option>
<?php endforeach; ?>
    </select>
    <input name="nazov" type="text" required maxlength="150" value="<?= S::e($r['nazov'] ?? '') ?>" placeholder="<?= T::t('role.nazov') ?>" aria-label="<?= T::t('role.nazov') ?>">
    <input name="cesta" type="text" required maxlength="500" value="<?= S::e($r['cesta'] ?? '') ?>" placeholder="<?= T::t('stolove_hry.pole.adresa') ?>" aria-label="<?= T::t('stolove_hry.pole.adresa') ?>">
    <input name="jazyk" type="text" maxlength="10" class="pocet" value="<?= S::e($r['jazyk'] ?? '') ?>" placeholder="<?= T::t('stolove_hry.pole.jazyk') ?>" aria-label="<?= T::t('stolove_hry.pole.jazyk') ?>">
    <input name="skupina" type="text" maxlength="150" list="sh-skupiny" value="<?= S::e($r['skupina'] ?? '') ?>" placeholder="<?= T::t('stolove_hry.pole.skupina') ?>" aria-label="<?= T::t('stolove_hry.pole.skupina') ?>">
    <label class="volba"><input type="checkbox" name="hlavny" value="1"<?= (int)($r['hlavny'] ?? 0) === 1 ? ' checked' : '' ?>> <?= T::t('stolove_hry.hlavny_obrazok') ?></label>
    <button type="submit"><?= T::t($r === null ? 'jadro.akcia.pridat' : 'jadro.tlacidlo.ulozit') ?></button>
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

<details class="blok" id="sekcie"<?= $d['cast'] === 'sekcie' || $d['cast'] === 'polozky' ? ' open' : '' ?>>
<summary><h2><?= T::t('stolove_hry.sekcie') ?></h2></summary>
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
    <button type="submit"><?= T::t($s === null ? 'jadro.akcia.pridat' : 'jadro.tlacidlo.ulozit') ?></button>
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
    <button type="submit"><?= T::t($i === null ? 'jadro.akcia.pridat' : 'jadro.tlacidlo.ulozit') ?></button>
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
  <details><summary><?= T::t('stolove_hry.pridat_polozku') ?></summary><?php $polozka((int)$s['id'], null); ?></details>
</div>
<?php endforeach; ?>
<p class="drobne"><?= T::t('stolove_hry.nova_sekcia') ?></p>
<?php $sekcia(null); ?>
</details>

<details class="blok" id="vazby"<?= $otvorena('vazby') ?>>
<summary><h2><?= T::t('stolove_hry.rozsirenia') ?></h2></summary>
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
  <button type="submit"><?= T::t('jadro.akcia.pridat') ?></button>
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
</section>