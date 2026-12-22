<?php
declare(strict_types=1);
use Hsh\Jadro\Sablona as S;
/** @var array<string,mixed> $d */
?>
<h1><?= S::e($d['nadpis']) ?></h1>
<p><?= S::e($d['sprava']) ?></p>