<?php
declare(strict_types=1);
use Hsh\Jadro\Sablona as S;
/** @var array<string,mixed> $d */
$riadky = $d['riadky'];
$celkom = $d['celkom'];
$strana = $d['strana'];
$naStranu = $d['na_stranu'];
$poslednaStrana = \max(1, (int)\ceil($celkom / $naStranu));
$dopyt = static fn(int $s): string => \http_build_query(['hladaj' => $d['hladaj'], 'aktivny' => $d['aktivny_text'], 'strana' => $s]);
?>
<h1>Používatelia</h1>
<form method="get" action="/HRAME_STOLOVE_HRY/pouzivatelia/zoznam.php" class="filter">
  <p>
    <label for="hladaj">Hľadať (meno, email)</label>
    <input id="hladaj" name="hladaj" type="search" maxlength="100" value="<?= S::e($d['hladaj']) ?>">
  </p>
  <p>
    <label for="aktivny">Stav</label>
    <select id="aktivny" name="aktivny">
      <option value=""<?= $d['aktivny_text'] === '' ? ' selected' : '' ?>>Všetci</option>
      <option value="1"<?= $d['aktivny_text'] === '1' ? ' selected' : '' ?>>Aktívni</option>
      <option value="0"<?= $d['aktivny_text'] === '0' ? ' selected' : '' ?>>Neaktívni</option>
    </select>
  </p>
  <p><button type="submit">Filtrovať</button></p>
</form>
<p>Nájdených: <?= S::e($celkom) ?></p>
<?php if ($riadky === []): ?>
<p>Žiadni používatelia.</p>
<?php else: ?>
<div class="tabulka">
<table>
  <caption class="skryte">Zoznam používateľov</caption>
  <thead><tr><th scope="col">Meno</th><th scope="col">Email</th><th scope="col">Zobrazené meno</th><th scope="col">Aktívny</th><th scope="col">2FA</th><th scope="col">Posledné prihlásenie</th></tr></thead>
  <tbody>
<?php foreach ($riadky as $r): ?>
    <tr>
      <td><?= S::e($r['prihlasovacie_meno']) ?></td>
      <td><?= S::e($r['email']) ?></td>
      <td><?= S::e($r['zobrazene_meno']) ?></td>
      <td><?= (int)$r['aktivny'] === 1 ? 'áno' : 'nie' ?></td>
      <td><?= (int)$r['dvojfaktor_zapnuty'] === 1 ? 'áno' : 'nie' ?></td>
      <td><?= S::e($r['posledne_prihlasenie']) ?></td>
    </tr>
<?php endforeach; ?>
  </tbody>
</table>
</div>
<nav aria-label="Stránkovanie" class="strankovanie">
<?php if ($strana > 1): ?><a href="?<?= S::e($dopyt($strana - 1)) ?>">Predchádzajúca</a><?php endif; ?>
  <span>Strana <?= S::e($strana) ?> z <?= S::e($poslednaStrana) ?></span>
<?php if ($strana < $poslednaStrana): ?><a href="?<?= S::e($dopyt($strana + 1)) ?>">Ďalšia</a><?php endif; ?>
</nav>
<?php endif; ?>