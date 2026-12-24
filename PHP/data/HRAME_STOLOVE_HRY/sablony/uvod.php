<?php
declare(strict_types=1);
use Hsh\Jadro\Texty as T;
/** @var array<string,mixed> $d */
?>
<section class="uvitanie blok">
  <h1><?= T::t('uvod.nadpis') ?></h1>
  <p><?= T::t('uvod.text') ?></p>
</section>
<?php require __DIR__ . '/uvod_oznamy.php'; ?>
