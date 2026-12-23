<?php
declare(strict_types=1);
// „Vaše oprávnenia“: karty podľa komponentov, len povolené práva (rozhoduje databáza).
use Hsh\Jadro\Sablona as S;
use Hsh\Jadro\Texty as T;
/** @var array<string,mixed> $d */
$ikony = ['pouzivatelia' => '&#128101;', 'nastavenia' => '&#9881;&#65039;', 'vzhlad' => '&#127912;', 'texty' => '&#9999;&#65039;', 'hry' => '&#127922;'];
// práva, ktoré ešte nemajú obrazovku
$pripravujeme = ['pouzivatelia.deaktivovat', 'pouzivatelia.gdpr', 'hry.navrhnut', 'hry.schvalit'];
$karty = [];
foreach ($d['prava_rady'] as $r) {
    $karty[(string)$r['komponent_kod']][] = $r;
}
if ($karty === []) {
    return;
}
?>
<section class="opravnenia" id="opravnenia">
<h2><?= T::t('uvod.prava_nadpis') ?></h2>
<?php if ($d['role_nazvy'] !== ''): ?>
<p><span class="stitok"><?= T::t('profil.prava_rola', ['rola' => $d['role_nazvy']]) ?></span></p>
<?php endif; ?>
<p class="drobne"><?= T::t('profil.prava_suhrn', ['pocet' => \count($d['prava_rady']), 'komponenty' => \count($karty)]) ?> <?= T::t('profil.prava_popis') ?></p>
<div class="opravnenia-karty">
<?php foreach ($karty as $kod => $prava): ?>
  <div class="blok karta">
    <div class="karta-hlava">
      <span class="karta-ikona" aria-hidden="true"><?= $ikony[$kod] ?? '&#128273;' ?></span>
      <div><h3><?= S::e($prava[0]['komponent_nazov']) ?></h3><p class="drobne"><?= T::t('profil.prava_komponent', ['komponent' => $prava[0]['komponent_nazov']]) ?></p></div>
      <span class="stitok"><?= \count($prava) ?></span>
    </div>
    <ul>
<?php foreach ($prava as $r): ?>
      <li><span class="fajka" data-vysvetlenie="<?= T::t('profil.bublina_povolene') ?>" title="<?= T::t('profil.prava_povolene') ?>" aria-label="<?= T::t('profil.prava_povolene') ?>" role="img">&#10003;</span><div><strong><?= S::e($r['nazov']) ?></strong><?php if (\in_array($r['kod'], $pripravujeme, true)): ?> <span class="stitok caka"><?= T::t('jadro.pripravujeme') ?></span><?php endif; ?><br><span class="drobne"><?= S::e($r['popis']) ?></span></div></li>
<?php endforeach; ?>
    </ul>
  </div>
<?php endforeach; ?>
</div>
</section>
