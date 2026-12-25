<?php
declare(strict_types=1);
use Hsh\Jadro\Ikona;
use Hsh\Jadro\Sablona as S;
use Hsh\Jadro\Texty as T;
/** @var array<string,mixed> $d */
// rozloženie hlavnej stránky: stĺpec je záložka, moduly v ňom sú na jednej stránke; presúva sa ťahaním (moduly.js) alebo šípkami
$moduly = \array_column($d['moduly'], null, 'kod');
$zalozky = \array_filter($moduly, static fn(array $m): bool => $m['zobrazenie'] === 'zalozka');
$poradie = \array_keys($zalozky);
$skryte = static function (array $m, string $zobrazenie, ?string $hostitel, int $posun) use ($d): string {
    $pole = ['modul' => $m['kod'], 'zobrazenie' => $zobrazenie, 'hostitel' => (string)$hostitel, 'nazov' => (string)$m['nazov_zalozky'], 'posun' => (string)$posun];
    $html = $d['csrf_pole'];
    foreach ($pole as $n => $v) {
        $html .= '<input type="hidden" name="' . $n . '" value="' . S::e($v) . '">';
    }
    return $html;
};
$sipka = static function (array $m, string $zobrazenie, ?string $hostitel, int $posun, string $znak, string $kluc, bool $mozne) use ($skryte): void {
    ?>
<form method="post" action="/HRAME_STOLOVE_HRY/moduly/zobrazenie.php"><?= $skryte($m, $zobrazenie, $hostitel, $posun) ?><button type="submit" class="ikonove" title="<?= T::t($kluc) ?>" aria-label="<?= T::t($kluc) ?>: <?= S::e($m['nazov']) ?>"<?= $mozne ? '' : ' disabled' ?>><?= $znak ?></button></form>
<?php
};
$karta = static function (array $m) use ($moduly, $poradie, $sipka): void {
    $moze = (int)$m['moze_rozlozenie'] === 1;
    $zapnuty = (int)$m['aktivny'] === 1;
    $host = $m['zobrazenie'] === 'zalozka' ? null : (string)$m['hostitel'];
    ?>
<li class="rm-karta<?= $zapnuty ? '' : ' vypnuty' ?>" data-modul="<?= S::e($m['kod']) ?>" data-nazov="<?= S::e($m['nazov']) ?>" data-zalozka="<?= S::e((string)$m['nazov_zalozky']) ?>" data-zobrazenie="<?= S::e($m['zobrazenie']) ?>" data-t-pred="<?= T::t('moduly.vlozit_pred', ['modul' => $m['nazov']]) ?>" data-t-za="<?= T::t('moduly.vlozit_za', ['modul' => $m['nazov']]) ?>" data-t-sucast="<?= T::t('moduly.sem_sucast', ['modul' => $m['nazov']]) ?>"<?= $moze ? ' data-presun' : '' ?>>
  <span class="rm-uchop" aria-hidden="true"><svg class="ikona" viewBox="0 0 24 24" focusable="false"><path d="M9 6h.01M9 12h.01M9 18h.01M15 6h.01M15 12h.01M15 18h.01"/></svg></span>
  <?= Ikona::svg($m['kod'] === 'stolove_hry' ? 'hra' : 'moduly', 'ikona') ?>
  <strong><?= S::e($m['nazov']) ?></strong>
<?php if ($host !== null): ?>
  <span class="stitok"><?= T::t('moduly.stitok_' . $m['zobrazenie'], ['modul' => $moduly[$host]['nazov'] ?? '']) ?></span>
<?php endif; ?>
<?php if (!$zapnuty): ?>
  <span class="stitok"><?= T::t('moduly.vypnuty') ?></span>
<?php endif; ?>
  <span class="rm-sipky">
<?php
    if ($host === null) {
        // záložka: šípky menia poradie záložiek
        $i = (int)\array_search($m['kod'], $poradie, true);
        $sipka($m, 'zalozka', null, -1, '&#8593;', 'moduly.hore', $moze && $i > 0);
        $sipka($m, 'zalozka', null, 1, '&#8595;', 'moduly.dole', $moze && $i < \count($poradie) - 1);
    } else {
        // modul na cudzej stránke: šípky ho dajú pred alebo za, ✕ z neho urobí vlastnú záložku
        $sipka($m, 'pred', $host, 0, '&#8593;', 'moduly.hore', $moze && $m['zobrazenie'] !== 'pred');
        $sipka($m, 'za', $host, 0, '&#8595;', 'moduly.dole', $moze && $m['zobrazenie'] !== 'za');
        $sipka($m, 'zalozka', null, 0, '&#10005;', 'moduly.nova_zalozka', $moze);
    }
?>
  </span>
</li>
<?php
};
?>
<h1><?= T::t('jadro.menu.rozlozenie') ?></h1>
<?php if (!empty($d['hlaska'])): ?>
<p class="hlaska" role="status"><?= S::e($d['hlaska']) ?></p>
<?php endif; ?>
<section class="blok rozlozenie" data-rozlozenie>
  <p class="drobne"><?= T::t('moduly.rozlozenie_popis') ?> <?= T::t('moduly.rozlozenie_navod') ?></p>
  <div class="rm-stlpce">
<?php foreach ($zalozky as $kod => $hlavny): ?>
    <div class="rm-stlpec" data-host="<?= S::e($kod) ?>">
      <h3 data-cil="stlpec" data-t="<?= T::t('moduly.zalozka_pred', ['nazov' => (string)($hlavny['nazov_zalozky'] ?? '') ?: $hlavny['nazov']]) ?>"><?= T::t('moduly.zalozka_nadpis', ['nazov' => (string)($hlavny['nazov_zalozky'] ?? '') ?: $hlavny['nazov']]) ?></h3>
      <ul>
<?php foreach ($moduly as $m) { if ($m['hostitel'] === $kod && $m['zobrazenie'] === 'pred') { $karta($m); } } ?>
<?php $karta($hlavny); ?>
<?php foreach ($moduly as $m) { if ($m['hostitel'] === $kod && ($m['zobrazenie'] === 'sucast' || $m['zobrazenie'] === 'za')) { $karta($m); } } ?>
      </ul>
    </div>
<?php endforeach; ?>
    <div class="rm-nova" data-cil="zalozka" data-t="<?= T::t('moduly.nova_zalozka') ?>"><span aria-hidden="true">+</span> <?= T::t('moduly.nova_zalozka') ?></div>
  </div>
  <form method="post" action="/HRAME_STOLOVE_HRY/moduly/zobrazenie.php" data-presun-form hidden>
    <?= $d['csrf_pole'] ?>
    <input type="hidden" name="modul"><input type="hidden" name="zobrazenie"><input type="hidden" name="hostitel"><input type="hidden" name="nazov"><input type="hidden" name="posun" value="0"><input type="hidden" name="pred">
  </form>
</section>
<script src="/HRAME_STOLOVE_HRY/assets/js/moduly.js" defer></script>
