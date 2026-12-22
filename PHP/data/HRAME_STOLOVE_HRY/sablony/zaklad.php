<?php
declare(strict_types=1);
use Hsh\Jadro\Sablona as S;
/** @var array<string,mixed> $d */
/** @var string $obsah */
?><!DOCTYPE html>
<html lang="sk">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<meta name="robots" content="noindex, nofollow">
<title><?= S::e($d['nadpis'] ?? 'Hrame stolové hry') ?> – Hráme stolové hry</title>
<link rel="stylesheet" href="/HRAME_STOLOVE_HRY/assets/css/styl.css">
</head>
<body>
<a class="preskocit" href="#obsah">Preskočiť na obsah</a>
<header class="hlavicka">
  <p class="znacka"><a href="/HRAME_STOLOVE_HRY/index.php">Hráme stolové hry</a></p>
  <?php if (!empty($d['prihlaseny'])): ?>
  <nav aria-label="Hlavná ponuka">
    <ul>
      <li><a href="/HRAME_STOLOVE_HRY/index.php">Úvod</a></li>
      <?php if (!empty($d['moze_zobrazit'])): ?>
      <li><a href="/HRAME_STOLOVE_HRY/pouzivatelia/zoznam.php">Používatelia</a></li>
      <?php endif; ?>
      <li>
        <form method="post" action="/HRAME_STOLOVE_HRY/odhlasenie.php" class="v-riadku">
          <?= $d['csrf_pole'] ?>
          <button type="submit" class="odkaz">Odhlásiť</button>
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
  <p>Interná vývojová verzia.</p>
</footer>
</body>
</html>