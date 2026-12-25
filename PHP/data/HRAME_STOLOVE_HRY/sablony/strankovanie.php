<?php
declare(strict_types=1);
use Hsh\Jadro\Sablona as S;
use Hsh\Jadro\Strankovanie;
use Hsh\Jadro\Texty as T;
/**
 * Spoločná lišta stránkovania. Šablóna pred ňou nastaví $str:
 * celkom, strana, na_stranu, adresa (cesta zoznamu), filter (pole parametrov), param (názov parametra strany).
 * @var array<string,mixed> $d
 */
$celkom = (int)$str['celkom'];
$strana = (int)$str['strana'];
$naStranu = (int)$str['na_stranu'];
$posledna = \max(1, (int)\ceil($celkom / $naStranu));
$filter = \array_filter($str['filter'], static fn($v): bool => \is_array($v) ? $v !== [] : (string)$v !== '');
$odkaz = static function (int $s) use ($str, $filter): string {
    $dotaz = \http_build_query($filter + ($s > 1 ? [$str['param'] => $s] : []));
    return S::e($str['adresa'] . ($dotaz !== '' ? '?' . $dotaz : ''));
};
$akcia = $odkaz(1);
// čísla strán: prvá, posledná a dve okolo aktuálnej; medzery ako …
$cisla = [];
for ($s = 1; $s <= $posledna; $s++) {
    if ($s === 1 || $s === $posledna || \abs($s - $strana) <= 2) {
        $cisla[] = $s;
    } elseif (\end($cisla) !== 0) {
        $cisla[] = 0;
    }
}
if ($celkom <= \min(Strankovanie::PONUKA)) {
    return;
}
$sipkaVlavo = '<svg class="ikona" viewBox="0 0 24 24" aria-hidden="true" focusable="false"><path d="M15 5l-7 7 7 7"/></svg>';
$sipkaVpravo = '<svg class="ikona" viewBox="0 0 24 24" aria-hidden="true" focusable="false"><path d="M9 5l7 7-7 7"/></svg>';
?>
<div class="strankovanie">
  <p class="str-rozsah"><?= T::t('strankovanie.zobrazene', ['od' => \min($celkom, ($strana - 1) * $naStranu + 1), 'do' => \min($celkom, $strana * $naStranu), 'spolu' => $celkom]) ?></p>
<?php if ($posledna > 1): ?>
  <nav aria-label="<?= T::t('zoznam.strankovanie') ?>" class="str-strany">
<?php if ($strana > 1): ?>
    <a class="str-krok" rel="prev" title="<?= T::t('zoznam.predchadzajuca') ?>" href="<?= $odkaz(\min($strana - 1, $posledna)) ?>"><?= $sipkaVlavo ?><span><?= T::t('zoznam.predchadzajuca') ?></span></a>
<?php else: ?>
    <span class="str-krok neaktivna" aria-disabled="true"><?= $sipkaVlavo ?><span><?= T::t('zoznam.predchadzajuca') ?></span></span>
<?php endif; ?>
    <span class="str-cisla">
<?php foreach ($cisla as $s): ?>
<?php if ($s === 0): ?>
      <span class="str-medzera">…</span>
<?php else: ?>
      <a href="<?= $odkaz($s) ?>"<?= $s === $strana ? ' aria-current="page"' : '' ?> aria-label="<?= T::t('zoznam.strana', ['strana' => $s, 'spolu' => $posledna]) ?>"><?= $s ?></a>
<?php endif; ?>
<?php endforeach; ?>
    </span>
    <span class="str-z"><?= T::t('zoznam.strana', ['strana' => $strana, 'spolu' => $posledna]) ?></span>
<?php if ($strana < $posledna): ?>
    <a class="str-krok" rel="next" title="<?= T::t('zoznam.dalsia') ?>" href="<?= $odkaz($strana + 1) ?>"><span><?= T::t('zoznam.dalsia') ?></span><?= $sipkaVpravo ?></a>
<?php else: ?>
    <span class="str-krok neaktivna" aria-disabled="true"><span><?= T::t('zoznam.dalsia') ?></span><?= $sipkaVpravo ?></span>
<?php endif; ?>
  </nav>
<?php endif; ?>
<?php if (empty($str['bez_volby'])): // počet na stranu je osobná voľba prihláseného ?>
  <div class="str-pocet">
    <span aria-hidden="true"><?= T::t('strankovanie.na_stranu') ?></span>
    <details class="str-volba">
      <summary aria-label="<?= T::t('strankovanie.nadpis') ?>: <?= $naStranu ?>"><?= $naStranu ?></summary>
      <div class="str-ponuka">
        <p class="str-nadpis"><?= T::t('strankovanie.nadpis') ?></p>
        <form method="post" action="<?= $akcia ?>" class="str-moznosti">
          <?= $d['csrf_pole'] ?>
          <input type="hidden" name="akcia" value="na_stranu">
<?php foreach (Strankovanie::PONUKA as $p): ?>
          <button type="submit" name="pocet" value="<?= $p ?>"<?= $p === $naStranu ? ' aria-current="true"' : '' ?>><?= $p ?></button>
<?php endforeach; ?>
        </form>
        <form method="post" action="<?= $akcia ?>" class="str-vlastny">
          <?= $d['csrf_pole'] ?>
          <input type="hidden" name="akcia" value="na_stranu">
          <label><?= T::t('strankovanie.vlastny') ?>
            <input type="number" name="pocet" min="1" max="<?= Strankovanie::NAJVIAC ?>" step="1" required inputmode="numeric" value="<?= $naStranu ?>"></label>
          <button type="submit"><?= \Hsh\Jadro\Ikona::svg('aktivna') ?><?= T::t('strankovanie.pouzit') ?></button>
          <p class="str-chyba" hidden><?= T::t('strankovanie.chyba_rozsah') ?></p>
        </form>
        <p class="drobne"><?= T::t('strankovanie.napoveda') ?></p>
      </div>
    </details>
  </div>
<?php endif; ?>
</div>
