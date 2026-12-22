<?php
declare(strict_types=1);
use Hsh\Jadro\Sablona as S;
/** @var array<string,mixed> $d */
?>
<h1>Zapnutie dvojfaktorového overenia</h1>
<p>Dvojfaktorové overenie chráni účet aj vtedy, keď niekto zistí vaše heslo. Potrebujete overovaciu aplikáciu v telefóne (napríklad Google Authenticator, Microsoft Authenticator, Aegis alebo FreeOTP).</p>
<ol>
  <li>V aplikácii pridajte nový účet a zvoľte ručné zadanie kľúča (QR kód pribudne neskôr).</li>
  <li>Zadajte tento kľúč (typ: časový, 6 číslic, 30 sekúnd):
    <p class="kluc"><code><?= S::e($d['tajomstvo']['formatovane']) ?></code></p>
    <p class="drobne">Kľúč nikomu nehovorte a nikam ho neposielajte. Ak aplikácia chce adresu, použite: <code><?= S::e($d['tajomstvo']['uri']) ?></code></p>
  </li>
  <li>Prepíšte sem šesťmiestny kód, ktorý aplikácia ukazuje. Dvojfaktor sa zapne až po správnom kóde.</li>
</ol>
<?php if (!empty($d['chyba'])): ?>
<p class="chyba" role="alert"><?= S::e($d['chyba']) ?></p>
<?php endif; ?>
<form method="post" action="/HRAME_STOLOVE_HRY/nastavenie_2fa.php" autocomplete="off">
  <?= $d['csrf_pole'] ?>
  <p>
    <label for="kod">Kód z aplikácie</label>
    <input id="kod" name="kod" type="text" inputmode="numeric" pattern="[0-9 ]{6,7}" maxlength="7" required autocomplete="one-time-code">
  </p>
  <p><button type="submit">Zapnúť dvojfaktorové overenie</button></p>
</form>