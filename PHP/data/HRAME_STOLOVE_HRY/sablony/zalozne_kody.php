<?php
declare(strict_types=1);
use Hsh\Jadro\Sablona as S;
/** @var array<string,mixed> $d */
?>
<h1>Dvojfaktorové overenie je zapnuté</h1>
<p><strong>Uložte si tieto záložné kódy na bezpečné miesto.</strong> Každý sa dá použiť raz, keď nemáte telefón. Zobrazia sa len teraz a potom ich už nikto nevie zistiť (v databáze je len ich odtlačok).</p>
<ul class="zalozne-kody">
<?php foreach ($d['kody'] as $kod): ?>
  <li><code><?= S::e($kod) ?></code></li>
<?php endforeach; ?>
</ul>
<p><a href="/HRAME_STOLOVE_HRY/index.php">Pokračovať na úvod</a></p>