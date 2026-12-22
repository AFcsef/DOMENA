<?php
declare(strict_types=1);
use Hsh\Jadro\Sablona as S;
/** @var array<string,mixed> $d */
?>
<h1>Prihlásenie</h1>
<?php if (!empty($d['chyba'])): ?>
<p class="chyba" role="alert"><?= S::e($d['chyba']) ?></p>
<?php endif; ?>
<form method="post" action="/HRAME_STOLOVE_HRY/prihlasenie.php" autocomplete="on">
  <?= $d['csrf_pole'] ?>
  <p>
    <label for="meno">Prihlasovacie meno alebo email</label>
    <input id="meno" name="meno" type="text" maxlength="190" required autocomplete="username" autocapitalize="none" spellcheck="false">
  </p>
  <p>
    <label for="heslo">Heslo</label>
    <input id="heslo" name="heslo" type="password" maxlength="1024" required autocomplete="current-password">
  </p>
  <p><button type="submit">Prihlásiť</button></p>
</form>