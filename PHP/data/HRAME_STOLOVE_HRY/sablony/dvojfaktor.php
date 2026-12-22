<?php
declare(strict_types=1);
use Hsh\Jadro\Sablona as S;
/** @var array<string,mixed> $d */
?>
<h1>Overenie kódom</h1>
<p>Zadajte šesťmiestny kód z overovacej aplikácie alebo jeden zo záložných kódov.</p>
<?php if (!empty($d['chyba'])): ?>
<p class="chyba" role="alert"><?= S::e($d['chyba']) ?></p>
<?php endif; ?>
<form method="post" action="/HRAME_STOLOVE_HRY/dvojfaktor.php">
  <?= $d['csrf_pole'] ?>
  <p>
    <label for="kod">Kód z aplikácie alebo záložný kód</label>
    <input id="kod" name="kod" type="text" maxlength="16" required autocomplete="one-time-code" autocapitalize="none" spellcheck="false">
  </p>
  <p>
    <label><input type="checkbox" name="zapamataj" value="1"> Zapamätať toto zariadenie (kód sa na ňom nebude pýtať niekoľko dní)</label>
  </p>
  <p><button type="submit">Overiť</button></p>
</form>