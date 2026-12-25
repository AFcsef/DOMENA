<?php
declare(strict_types=1);
use Hsh\Jadro\Sablona as S;
use Hsh\Jadro\Texty as T;
/** @var array<string,mixed> $d */
/** @var string $obsah */
$sprava = !empty($d['prihlaseny']) && empty($d['len_2fa'])
    && \in_array($d['sablona'], ['zoznam', 'detail', 'pozvanky', 'role_zoznam', 'role_formular', 'matica', 'moduly', 'nastavenie', 'vzhlad', 'texty', 'rozlozenie'], true);
$profil = !empty($d['prihlaseny']) && empty($d['len_2fa']) && \in_array($d['sablona'], ['profil', 'vzhlad_moj'], true);
// stránky odoberateľného modulu: bočný panel a vlastný štýl
$modul = null;
foreach ($d['moduly_menu'] ?? [] as $m) {
    if (\str_starts_with((string)$d['sablona'], $m['kod'] . '_')) {
        $modul = $m;
    }
}
$sprava = $sprava || ($modul !== null && !empty($d['prihlaseny']) && empty($d['len_2fa']));
$v = $d['vzhlad'];
$logo = $v['ma_logo'] ? '/HRAME_STOLOVE_HRY/logo.php?v=' . (int)$v['verzia'] : null;
?><!DOCTYPE html>
<html lang="sk" data-rezim="<?= S::e($v['rezim']) ?>" data-pismo="<?= S::e($v['pismo']) ?>" data-velkost="<?= S::e($v['velkost']) ?>" data-zaoblenie="<?= S::e($v['zaoblenie']) ?>" data-hustota="<?= S::e($v['hustota']) ?>"<?= $v['osobna_farba'] !== null ? ' data-farba="' . S::e($v['osobna_farba']) . '"' : '' ?><?= $v['animacie'] ? '' : ' data-animacie="nie"' ?> data-bublina="<?= (int)$d['bublina_ms'] ?>">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<meta name="robots" content="noindex, nofollow">
<title><?= S::e(($d['nadpis'] ?? '') !== '' ? $d['nadpis'] . ' – ' : '') ?><?= T::t('jadro.web.nazov') ?></title>
<link rel="stylesheet" href="/HRAME_STOLOVE_HRY/assets/css/styl.css">
<link rel="stylesheet" href="/HRAME_STOLOVE_HRY/farby.php">
<?php if ($modul !== null): ?>
<link rel="stylesheet" href="/HRAME_STOLOVE_HRY/assets/css/<?= S::e($modul['kod']) ?>.css">
<script src="/HRAME_STOLOVE_HRY/assets/js/<?= S::e($modul['kod']) ?>.js" defer></script>
<?php endif; ?>
<?php if ($logo !== null): ?>
<link rel="icon" type="image/png" href="<?= S::e($logo) ?>">
<?php endif; ?>
<script src="/HRAME_STOLOVE_HRY/assets/js/ponuka.js" defer></script>
<script src="/HRAME_STOLOVE_HRY/assets/js/heslo.js" defer></script>
</head>
<body class="<?= $sprava || $profil ? 'sprava' : (\in_array($d['sablona'], ['prihlasenie', 'dvojfaktor', 'registracia', 'zabudnute_heslo', 'overenie', 'nove_heslo', 'chyba', 'nastavenie_2fa', 'zalozne_kody'], true) ? 'uzke' : '') ?>">
<a class="preskocit" href="#obsah"><?= T::t('jadro.zaklad.preskocit') ?></a>
<header class="hlavicka<?= empty($d['simulacia']) ? '' : ' simuluje' ?>">
  <p class="znacka"><a href="/HRAME_STOLOVE_HRY/index.php"><?php if ($logo !== null): ?><img class="logo" src="<?= S::e($logo) ?>" alt=""><?php else: ?><span title="<?= T::t('jadro.web.nazov') ?>" aria-hidden="true" class="znacka-ikona"><?= \Hsh\Jadro\Ikona::svg('logo_webu', 'ikona') ?></span><?php endif; ?> <?= T::t('jadro.web.nazov') ?></a></p>
<?php if (empty($d['prihlaseny'])): ?>
<?php if ($d['sablona'] !== 'prihlasenie'): ?>
  <a class="tlacidlo" href="/HRAME_STOLOVE_HRY/prihlasenie.php"><?= \Hsh\Jadro\Ikona::svg('prihlasit') ?><?= T::t('prihlasenie.tlacidlo') ?></a>
<?php endif; ?>
<?php else: ?>
<?php if (!empty($d['simulacia'])): ?>
  <form method="post" action="/HRAME_STOLOVE_HRY/pouzivatelia/simulacia.php" class="simulacia">
    <?= $d['csrf_pole'] ?>
    <input type="hidden" name="akcia" value="ukonci">
    <button type="submit" title="<?= T::t('simulacia.ukoncit') ?>" data-vysvetlenie="<?= T::t('simulacia.bublina_ukoncit') ?>" aria-label="<?= T::t('simulacia.stitok', ['rola' => $d['simulacia']['nazov']]) ?> – <?= T::t('simulacia.ukoncit') ?>"><?php require __DIR__ . '/maska.php'; ?><span class="nazov"><?= T::t('simulacia.stitok', ['rola' => $d['simulacia']['nazov']]) ?></span><span class="krizik" aria-hidden="true">&#10005;</span></button>
  </form>
<?php endif; ?>
  <details class="ponuka">
    <summary title="<?= T::t('jadro.zaklad.menu_popis') ?>" data-vysvetlenie="<?= T::t('jadro.bublina.menu') ?>"><span class="znak" aria-hidden="true"><?= S::e(mb_strtoupper(mb_substr((string)$d['meno'], 0, 1))) ?></span><?php if (!empty($d['upozornenia_pocet']) && empty($d['len_2fa'])): ?><span class="odznak" title="<?= T::t($d['upozornenia'][0]['pocet_nazov']) ?>"><?= (int)$d['upozornenia_pocet'] ?></span><?php endif; ?><span class="meno"><?= S::e($d['meno']) ?></span></summary>
    <nav aria-label="<?= T::t('jadro.zaklad.menu_popis') ?>">
      <p class="kto"><strong><?= S::e($d['meno']) ?></strong><?php if ($d['rola_text'] !== ''): ?><br><span><?= S::e($d['rola_text']) ?></span><?php endif; ?></p>
<?php if (empty($d['len_2fa'])): ?>
<?php require HSH_DATA . '/sablony/menu_upozornenia.php'; ?>
      <ul>
        <li><a href="/HRAME_STOLOVE_HRY/index.php"><?= \Hsh\Jadro\Ikona::svg('domov') ?><?= T::t('jadro.menu.uvod') ?></a></li>
      </ul>
<?php require HSH_DATA . '/sablony/menu_profil.php'; ?>
<?php endif; ?>
<?php require HSH_DATA . '/sablony/menu_odkazy.php'; ?>
      <form method="post" action="/HRAME_STOLOVE_HRY/odhlasenie.php" class="odhlasit">
        <?= $d['csrf_pole'] ?>
        <button type="submit" class="polozka"><?= \Hsh\Jadro\Ikona::svg('odhlasit') ?><?= T::t('jadro.menu.odhlasit') ?></button>
      </form>
    </nav>
  </details>
<?php endif; ?>
</header>
<?php // voľba z cookie: „z“ zbalená, „r“ rozbalená; bez voľby rozhodne šírka okna
$lista = \in_array($_COOKIE['lista'] ?? '', ['z', 'r'], true) ? $_COOKIE['lista'] : ''; ?>
<div class="obal" data-lista="<?= $lista ?>">
<?php if ($sprava || $profil): ?>
<aside class="bok">
<nav aria-label="<?= T::t('profil.nadpis') ?>">
<?php require HSH_DATA . '/sablony/menu_profil.php'; ?>
<?php require HSH_DATA . '/sablony/menu_odkazy.php'; ?>
</nav>
<button type="button" class="lista-prepinac"><?php foreach (['zbalit', 'rozbalit'] as $ikona) { require __DIR__ . '/ikona_lista.php'; } ?><span class="lista-text t-zbalit"><?= T::t('jadro.lista.zbalit') ?></span><span class="lista-text t-rozbalit"><?= T::t('jadro.lista.rozbalit') ?></span></button>
</aside>
<?php endif; ?>
<main id="obsah">
  <?php // záložky modulov: len na stránke modulu a keď sú aspoň dve ?>
  <?php if (\count($d['zalozky'] ?? []) > 1): ?>
  <nav class="zalozky" aria-label="<?= T::t('moduly.zalozky') ?>">
<?php foreach ($d['zalozky'] as $zalozka): ?>
    <a href="/HRAME_STOLOVE_HRY/<?= \Hsh\Jadro\Sablona::e($zalozka['cesta']) ?>"<?= $zalozka['aktivna'] ? ' aria-current="page"' : '' ?>><?= \Hsh\Jadro\Ikona::svg($zalozka['kod'] === 'stolove_hry' ? 'hra' : 'moduly') ?><?= \Hsh\Jadro\Sablona::e($zalozka['nazov']) ?></a>
<?php endforeach; ?>
  </nav>
  <?php endif; ?>
<?php if (!empty($d['inde'])): ?>
<section class="blok" role="status">
  <h2><?= T::t('prihlasenie.inde_nadpis') ?></h2>
<?php $zariadenia = $d['inde']; $sPonechat = true; require HSH_DATA . '/sablony/prihlasenia.php'; ?>
</section>
<?php endif; ?>
  <?php foreach ($d['pred'] ?? [] as $blok) { $riadky = $blok['riadky']; require __DIR__ . '/' . $blok['sablona'] . '.php'; } ?>
<?= $obsah ?>
  <?php foreach ($d['za'] ?? [] as $blok) { $riadky = $blok['riadky']; require __DIR__ . '/' . $blok['sablona'] . '.php'; } ?>
</main>
</div>
<footer class="pata">
  <p><?= T::t('jadro.zaklad.pata') ?></p>
</footer>
</body>
</html>