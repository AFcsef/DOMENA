<?php
declare(strict_types=1);
use Hsh\Jadro\Sablona as S;
/**
 * Mriežka obálok rozšírení. Pred vložením sa nastaví $zoznam (riadky s id_hry, nazov, rok, obrazok),
 * $nazovZakladu (z názvov sa vypúšťa) a $teraz (id zvýraznenej hry alebo 0).
 * @var list<array<string,mixed>> $zoznam
 */
?>
    <ul class="sh-rozsirenia">
<?php foreach ($zoznam as $r): ?>
<?php
// názov bez opakovaného názvu základnej hry; „N.rozšírenie“ ide do druhého riadku
$nazov = (string)$r['nazov'];
if (\str_starts_with($nazov, $nazovZakladu)) {
    $nazov = (string)\preg_replace('/^[\s:–—-]+/u', '', \substr($nazov, \strlen($nazovZakladu))) ?: (string)$r['nazov'];
}
$poradie = '';
if (\preg_match('/^(\d+\.\s*rozšírenie)\s+(.+)$/u', $nazov, $m) === 1) {
    [$poradie, $nazov] = [$m[1], $m[2]];
}
?>
      <li>
        <a href="/HRAME_STOLOVE_HRY/stolove_hry/hra.php?id=<?= (int)$r['id_hry'] ?>"<?= (int)$r['id_hry'] === $teraz ? ' aria-current="page"' : '' ?>>
          <span class="sh-obalka">
<?php $typ = 2; require __DIR__ . '/stolove_hry_znacka.php'; ?>
<?php if (\str_starts_with((string)$r['obrazok'], '/')): ?>
          <img src="<?= S::e($r['obrazok']) ?>" alt="" loading="lazy">
<?php else: ?>
          <span class="sh-mini sh-farba<?= (int)$r['id_hry'] % 6 ?>" aria-hidden="true"><?= S::e(\mb_strtoupper(\mb_substr($nazov, 0, 1))) ?></span>
<?php endif; ?>
          </span>
<?php if ($poradie !== ''): ?>
          <span><?= S::e($poradie) ?></span>
<?php endif; ?>
          <strong><?= S::e($nazov) ?></strong>
<?php if ($r['rok'] !== null): ?>
          <span class="drobne">(<?= (int)$r['rok'] ?>)</span>
<?php endif; ?>
        </a>
      </li>
<?php endforeach; ?>
    </ul>
