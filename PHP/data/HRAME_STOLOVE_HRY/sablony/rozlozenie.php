<?php
declare(strict_types=1);
use Hsh\Jadro\Ikona;
use Hsh\Jadro\Riadok as R;
use Hsh\Jadro\Sablona as S;
use Hsh\Jadro\Texty as T;
/** @var array<string,mixed> $d */
// rozloženie hlavnej stránky: stĺpec je záložka, moduly v ňom sú na jednej stránke; presúva sa ťahaním (moduly.js); ceruzka premenuje záložku, „Pridať modul“ presunie modul bez ťahania
$moduly = \array_column($d['moduly'], null, 'kod');
$zalozky = \array_filter($moduly, static fn(array $m): bool => $m['zobrazenie'] === 'zalozka');
$skryte = static function (array $m, string $zobrazenie, ?string $hostitel, int $posun) use ($d): string {
    $pole = ['modul' => $m['kod'], 'zobrazenie' => $zobrazenie, 'hostitel' => (string)$hostitel, 'nazov' => (string)$m['nazov_zalozky'], 'posun' => (string)$posun];
    $html = $d['csrf_pole'];
    foreach ($pole as $n => $v) {
        $html .= '<input type="hidden" name="' . $n . '" value="' . S::e($v) . '">';
    }
    return $html;
};
// tlačidlo alebo ceruzka, ktorá rovno presunie modul (hodnoty stráži procedúra)
$presun = static function (array $m, string $zobrazenie, ?string $hostitel, string $trieda, string $obsah, string $popis = '') use ($skryte): void {
    ?>
<form method="post" action="/HRAME_STOLOVE_HRY/moduly/zobrazenie.php"><?= $skryte($m, $zobrazenie, $hostitel, 0) ?><input type="hidden" name="pred" value="*"><button type="submit" class="<?= $trieda ?>"<?= $popis !== '' ? ' title="' . $popis . '" aria-label="' . $popis . ': ' . S::e($m['nazov']) . '"' : '' ?>><?= $obsah ?></button></form>
<?php
};
// „Pridať modul“: ponuka modulov, ktoré sa dajú presunúť sem (modul, na ktorom sú iné moduly, sa nevnára)
$pridat = static function (array $zoznam, string $zobrazenie, ?string $hostitel) use ($presun): void {
    if ($zoznam === []) {
        return;
    }
    ?>
<details class="rm-pridat">
  <summary><span aria-hidden="true">+</span> <?= T::t('moduly.pridat_modul') ?></summary>
<?php foreach ($zoznam as $m) { $presun($m, $zobrazenie, $hostitel, 'druhe', Ikona::svg($m['kod'] === 'stolove_hry' ? 'hra' : 'moduly', 'ikona') . ' ' . S::e($m['nazov'])); } ?>
</details>
<?php
};
$maDalsie = \array_filter(\array_column($d['moduly'], 'hostitel'));
$karta = static function (array $m) use ($moduly, $presun): void {
    $moze = (int)$m['moze_rozlozenie'] === 1;
    $zapnuty = (int)$m['aktivny'] === 1;
    $host = $m['zobrazenie'] === 'zalozka' ? null : (string)$m['hostitel'];
    ?>
<li class="rm-karta<?= $zapnuty ? '' : ' vypnuty' ?>" data-hostitel="<?= S::e((string)$host) ?>" data-modul="<?= S::e($m['kod']) ?>" data-nazov="<?= S::e($m['nazov']) ?>" data-zalozka="<?= S::e((string)$m['nazov_zalozky']) ?>" data-zobrazenie="<?= S::e($m['zobrazenie']) ?>" data-t-pred="<?= T::t('moduly.vlozit_pred', ['modul' => $m['nazov']]) ?>" data-t-za="<?= T::t('moduly.vlozit_za', ['modul' => $m['nazov']]) ?>" data-t-sucast="<?= T::t('moduly.sem_sucast', ['modul' => $m['nazov']]) ?>"<?= $moze ? ' data-presun' : '' ?>>
  <span class="rm-uchop" aria-hidden="true"><svg class="ikona" viewBox="0 0 24 24" focusable="false"><path d="M9 6h.01M9 12h.01M9 18h.01M15 6h.01M15 12h.01M15 18h.01"/></svg></span>
  <?= Ikona::svg($m['kod'] === 'stolove_hry' ? 'hra' : 'moduly', 'ikona') ?>
  <strong><?= S::e($m['nazov']) ?></strong>
<?php if ($host !== null): ?>
  <span class="stitok rm-host"><?= T::t('moduly.stitok_' . $m['zobrazenie'], ['modul' => $moduly[$host]['nazov'] ?? '']) ?></span>
<?php endif; ?>
<?php if (!$zapnuty): ?>
  <span class="stitok"><?= T::t('moduly.vypnuty') ?></span>
<?php endif; ?>
<?php if ($host !== null && $moze): // ✕ z modulu na cudzej stránke urobí vlastnú záložku ?>
  <span class="rm-sipky"><?php $presun($m, 'zalozka', null, 'ikonove', '&#10005;', T::t('moduly.nova_zalozka')); ?></span>
<?php endif; ?>
</li>
<?php
};
?>
<h1><?= T::t('jadro.menu.rozlozenie') ?></h1>
<?php if (!empty($d['hlaska'])): ?>
<p class="hlaska" role="status"><?= S::e($d['hlaska']) ?></p>
<?php endif; ?>
<section class="blok rozlozenie" data-rozlozenie data-t-sucast="<?= T::t('moduly.stitok_sucast', ['modul' => '{modul}']) ?>" data-t-pred="<?= T::t('moduly.stitok_pred', ['modul' => '{modul}']) ?>" data-t-za="<?= T::t('moduly.stitok_za', ['modul' => '{modul}']) ?>" data-t-vlastna="<?= T::t('moduly.nova_zalozka') ?>" data-t-potvrdit="<?= T::t('moduly.odobrat_potvrdenie', ['nazov' => '{nazov}', 'ciel' => '{ciel}']) ?>" data-t-nemozno="<?= T::t('moduly.zalozku_nemozno_odobrat') ?>" data-prazdne="<?= S::e((string)\json_encode($d['prazdne'], JSON_UNESCAPED_UNICODE)) ?>">
  <p class="drobne"><?= T::t('moduly.rozlozenie_popis') ?> <?= T::t('moduly.rozlozenie_navod') ?></p>
  <div class="rm-stlpce">
<?php foreach ($zalozky as $kod => $hlavny): ?>
    <div class="rm-stlpec" data-host="<?= S::e($kod) ?>" data-zalozka="<?= S::e((string)$hlavny['nazov_zalozky']) ?>">
<?php $nazov = (string)($hlavny['nazov_zalozky'] ?? '') ?: $hlavny['nazov']; $moze = (int)$hlavny['moze_rozlozenie'] === 1; ?>
      <div class="rm-hlavicka"<?= $moze && \count($zalozky) > 1 ? ' data-presun-zalozky' : '' ?>>
<?php if ($moze && \count($zalozky) > 1): // za bodky alebo nadpis sa presúva celá záložka ?>
        <span class="rm-uchop" aria-hidden="true"><svg class="ikona" viewBox="0 0 24 24" focusable="false"><path d="M9 6h.01M9 12h.01M9 18h.01M15 6h.01M15 12h.01M15 18h.01"/></svg></span>
<?php endif; ?>
        <h3 data-cil="stlpec" data-t="<?= T::t('moduly.zalozka_pred', ['nazov' => $nazov]) ?>"><?= T::t('moduly.zalozka_nadpis', ['nazov' => $nazov]) ?></h3>
<?php if ($moze): ?>
        <?= R::ceruzka(S::e($nazov)) ?>
          <form method="post" action="/HRAME_STOLOVE_HRY/moduly/zobrazenie.php" autocomplete="off">
            <?= $d['csrf_pole'] ?>
            <input type="hidden" name="modul" value="<?= S::e($kod) ?>"><input type="hidden" name="zobrazenie" value="zalozka">
            <input type="text" name="nazov" maxlength="40" value="<?= S::e($nazov) ?>" aria-label="<?= T::t('moduly.nazov_zalozky') ?>">
            <?= R::tlacidla('/HRAME_STOLOVE_HRY/moduly/rozlozenie.php') ?>
          </form>
        <?= R::koniec() ?>
<?php endif; ?>
      </div>
      <ul>
<?php foreach ($moduly as $m) { if ($m['hostitel'] === $kod && $m['zobrazenie'] === 'pred') { $karta($m); } } ?>
<?php $karta($hlavny); ?>
<?php foreach ($moduly as $m) { if ($m['hostitel'] === $kod && ($m['zobrazenie'] === 'sucast' || $m['zobrazenie'] === 'za')) { $karta($m); } } ?>
      </ul>
<?php if ($moze) { $pridat(\array_filter($moduly, static fn(array $m): bool => $m['kod'] !== $kod && $m['hostitel'] !== $kod && !\in_array($m['kod'], $maDalsie, true)), 'sucast', $kod); } ?>
    </div>
<?php endforeach; ?>
    <div class="rm-nova" data-cil="zalozka" data-t="<?= T::t('moduly.nova_zalozka') ?>">
      <p><span aria-hidden="true">+</span> <?= T::t('moduly.nova_zalozka') ?></p>
<?php $pridat(\array_filter($moduly, static fn(array $m): bool => $m['zobrazenie'] !== 'zalozka' && (int)$m['moze_rozlozenie'] === 1), 'zalozka', null); ?>
    </div>
  </div>
  <form method="post" action="/HRAME_STOLOVE_HRY/moduly/zobrazenie.php" data-presun-form hidden>
    <?= $d['csrf_pole'] ?>
    <input type="hidden" name="rozlozenie"><input type="hidden" name="prazdne">
    <p class="rm-neulozene" role="status"><?= T::t('moduly.neulozene') ?></p>
    <button type="button" class="druhe" data-zrusit><?= T::t('jadro.tlacidlo.zrusit') ?></button>
    <button type="submit"><?= T::t('jadro.tlacidlo.ulozit') ?></button>
  </form>
  <?php // vzor stĺpca záložky: moduly.js z neho skladá rozloženie bez obnovenia stránky ?>
  <template data-vzor-stlpca>
    <div class="rm-stlpec">
      <div class="rm-hlavicka">
        <span class="rm-uchop" aria-hidden="true"><svg class="ikona" viewBox="0 0 24 24" focusable="false"><path d="M9 6h.01M9 12h.01M9 18h.01M15 6h.01M15 12h.01M15 18h.01"/></svg></span>
        <h3 data-cil="stlpec" data-t="<?= T::t('moduly.zalozka_pred', ['nazov' => '{nazov}']) ?>"><?= T::t('moduly.zalozka_nadpis', ['nazov' => '{nazov}']) ?></h3>
        <?= R::ceruzka('{nazov}') ?>
          <form data-premenovat autocomplete="off">
            <input type="text" name="nazov" maxlength="40" aria-label="<?= T::t('moduly.nazov_zalozky') ?>">
            <span class="drobne pocitadlo"></span>
            <?= R::tlacidla('/HRAME_STOLOVE_HRY/moduly/rozlozenie.php') ?>
          </form>
        <?= R::koniec() ?>
        <button type="button" class="ikonove rm-odobrat" data-odobrat title="<?= T::t('moduly.odobrat_zalozku') ?>" aria-label="<?= T::t('moduly.odobrat_zalozku') ?>: {nazov}">&#10005;</button>
      </div>
      <ul></ul>
    </div>
  </template>
  <template data-vzor-pridat>
    <details class="rm-pridat"><summary><span aria-hidden="true">+</span> <?= T::t('moduly.pridat_modul') ?></summary></details>
  </template>
</section>
<script src="/HRAME_STOLOVE_HRY/assets/js/moduly.js" defer></script>
