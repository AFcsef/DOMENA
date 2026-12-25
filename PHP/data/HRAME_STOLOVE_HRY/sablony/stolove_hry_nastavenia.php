<?php
declare(strict_types=1);
use Hsh\Jadro\Sablona as S;
use Hsh\Jadro\Texty as T;
/** @var array<string,mixed> $d */
$rozsahy = $d['rozsahy'];
$zModulov = false;
?>
<h1><?= T::t('stolove_hry.nastavenia') ?></h1>
<p class="drobne"><?= T::t('stolove_hry.nastavenia_popis') ?></p>
<?php if (!empty($d['hlaska'])): ?>
<p class="hlaska" role="status"><?= S::e($d['hlaska']) ?></p>
<?php endif; ?>
<?php if (!empty($d['chyba'])): ?>
<p class="chyba" role="alert"><?= S::e($d['chyba']) ?></p>
<?php endif; ?>
<div class="blok">
<?php require __DIR__ . '/stolove_hry_rozsahy.php'; ?>
</div>
