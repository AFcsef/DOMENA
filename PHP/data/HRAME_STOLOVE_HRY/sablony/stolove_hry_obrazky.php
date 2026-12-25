<?php
declare(strict_types=1);
use Hsh\Jadro\Sablona as S;
/** @var array<string,mixed> $data */
// obrázky hry vedľa seba; priradené položkám sekcií sa tu neopakujú
$vSekciach = \array_column($data['polozky'], 'obrazok');
$obrazky = \array_values(\array_filter($data['prilohy'], static fn(array $r): bool => $r['druh'] === 'obrazok' && !\in_array($r['cesta'], $vSekciach, true)));
\usort($obrazky, static fn(array $a, array $b): int => (int)$b['hlavny'] <=> (int)$a['hlavny']);
?>
<?php if ($obrazky !== []): ?>
<div class="sh-obrazky">
<?php foreach ($obrazky as $o): ?>
<?php if (\str_starts_with((string)$o['cesta'], '/')): ?>
  <img src="<?= S::e(\Hsh\StoloveHry\Subory::nahladAdresa((string)$o['cesta'])) ?>" alt="<?= S::e($o['nazov']) ?>" loading="lazy">
<?php else: ?>
  <p><?= S::externyOdkaz((string)$o['cesta'], S::e($o['nazov'])) ?></p>
<?php endif; ?>
<?php endforeach; ?>
</div>
<?php endif; ?>
