<?php
declare(strict_types=1);
use Hsh\Jadro\Sablona as S;
use Hsh\Jadro\Texty as T;
/** @var array<string,mixed> $d */
/** @var string $obsah */
?><!DOCTYPE html>
<html lang="sk">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<meta name="robots" content="noindex, nofollow">
<title><?= S::e(($d['nadpis'] ?? '') !== '' ? $d['nadpis'] . ' – ' : '') ?><?= T::t('jadro.web.nazov') ?></title>
<link rel="stylesheet" href="/HRAME_STOLOVE_HRY/assets/css/styl.css">
</head>
<body>
<a class="preskocit" href="#obsah"><?= T::t('jadro.zaklad.preskocit') ?></a>
<header class="hlavicka">
  <p class="znacka"><a href="/HRAME_STOLOVE_HRY/index.php"><?= T::t('jadro.web.nazov') ?></a></p>
  <?php if (!empty($d['prihlaseny'])): ?>
  <nav aria-label="<?= T::t('jadro.zaklad.menu_popis') ?>">
    <ul>
      <?php if (empty($d['len_2fa'])): ?>
      <li><a href="/HRAME_STOLOVE_HRY/index.php"><?= T::t('jadro.menu.uvod') ?></a></li>
      <?php endif; ?>
      <?php if (!empty($d['moze_zobrazit'])): ?>
      <li><a href="/HRAME_STOLOVE_HRY/pouzivatelia/zoznam.php"><?= T::t('jadro.menu.pouzivatelia') ?></a></li>
      <li><a href="/HRAME_STOLOVE_HRY/pouzivatelia/role.php"><?= T::t('jadro.menu.roly') ?></a></li>
      <?php endif; ?>
      <?php if (!empty($d['moze_pozyvat'])): ?>
      <li><a href="/HRAME_STOLOVE_HRY/pouzivatelia/pozvanky.php"><?= T::t('jadro.menu.pozvanky') ?></a></li>
      <?php endif; ?>
      <?php if (!empty($d['moze_nastavenia'])): ?>
      <li><a href="/HRAME_STOLOVE_HRY/moduly/index.php"><?= T::t('jadro.menu.moduly') ?></a></li>
      <?php endif; ?>
      <?php if (empty($d['len_2fa'])): ?>
      <li><a href="/HRAME_STOLOVE_HRY/profil.php"><?= T::t('profil.nadpis') ?></a></li>
      <?php endif; ?>
      <li>
        <form method="post" action="/HRAME_STOLOVE_HRY/odhlasenie.php" class="v-riadku">
          <?= $d['csrf_pole'] ?>
          <button type="submit" class="odkaz"><?= T::t('jadro.menu.odhlasit') ?></button>
        </form>
      </li>
    </ul>
  </nav>
  <?php endif; ?>
</header>
<main id="obsah">
<?= $obsah ?>
</main>
<footer class="pata">
  <p><?= T::t('jadro.zaklad.pata') ?></p>
</footer>
</body>
</html>