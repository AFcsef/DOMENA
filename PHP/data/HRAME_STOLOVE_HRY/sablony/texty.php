<?php
declare(strict_types=1);
use Hsh\Jadro\Riadok as R;
use Hsh\Jadro\Sablona as S;
use Hsh\Jadro\Texty as T;
/** @var array<string,mixed> $d */
$filter = $d['filter'];
// názvy typov sú vypísané, aby sa dali kľúče textov skontrolovať
$typy = [
    'text' => 'sprava_textov.typ_text',
    'hlaska' => 'sprava_textov.typ_hlaska',
    'chyba' => 'sprava_textov.typ_chyba',
    'bublina' => 'sprava_textov.typ_bublina',
    'email' => 'sprava_textov.typ_email',
];
$odkaz = static function (string $komponent, string $typ) use ($d, $filter): string {
    $dotaz = \http_build_query(\array_filter(['k' => $komponent, 't' => $typ, 'q' => $filter['q'], 'z' => $filter['z']], static fn(string $v): bool => $v !== ''));
    return S::e($d['adresa'] . ($dotaz !== '' ? '?' . $dotaz : ''));
};
$spolu = \array_sum(\array_column($d['pocty'], 'pocet'));
$emaily = (int)\array_sum(\array_column($d['pocty'], 'emaily'));
$prava = [T::text('sprava_textov.pravo_vidi')];
if ($d['moze_upravit']) {
    $prava[] = T::text('sprava_textov.pravo_upravit');
}
if ($d['moze_email']) {
    $prava[] = T::text('sprava_textov.pravo_email');
}
$celkom = (int)($d['texty'][0]['celkom'] ?? 0);
$strana = (int)$d['strana'];
?>
<h1><?= T::t('jadro.menu.texty') ?></h1>
<p class="drobne"><?= T::t('sprava_textov.prava', ['prava' => \implode(' · ', $prava)]) ?></p>
<?php if (!empty($d['hlaska'])): ?>
<p class="hlaska" role="status"><?= S::e($d['hlaska']) ?></p>
<?php endif; ?>
<?php if (!empty($d['chyba'])): ?>
<p class="chyba" role="alert"><?= S::e($d['chyba']) ?></p>
<?php endif; ?>
<form method="get" action="<?= S::e($d['adresa']) ?>" class="texty-hladanie" role="search">
<?php if ($filter['k'] !== ''): ?>
  <input type="hidden" name="k" value="<?= S::e($filter['k']) ?>">
<?php endif; ?>
  <input type="text" name="q" maxlength="100" value="<?= S::e($filter['q']) ?>" placeholder="<?= T::t('sprava_textov.hladat') ?>" aria-label="<?= T::t('sprava_textov.hladat') ?>">
  <select name="t" aria-label="<?= T::t('sprava_textov.typ_vsetky') ?>">
    <option value=""><?= T::t('sprava_textov.typ_vsetky') ?></option>
<?php foreach ($typy as $kod => $kluc): ?>
    <option value="<?= $kod ?>"<?= $filter['t'] === $kod ? ' selected' : '' ?>><?= T::t($kluc) ?></option>
<?php endforeach; ?>
  </select>
  <label class="texty-zmenene"><input type="checkbox" name="z" value="1"<?= $filter['z'] === '1' ? ' checked' : '' ?>> <?= T::t('sprava_textov.len_zmenene') ?></label>
  <button type="submit"><?= T::t('sprava_textov.tlacidlo_hladat') ?></button>
</form>
<div class="texty-obal">
  <nav class="texty-skupiny" aria-label="<?= T::t('sprava_textov.komponenty') ?>">
    <a href="<?= $odkaz('', '') ?>"<?= $filter['k'] === '' && $filter['t'] !== 'email' ? ' aria-current="true"' : '' ?>><span><?= T::t('sprava_textov.vsetko') ?></span> <span class="pocet"><?= (int)$spolu ?></span></a>
<?php foreach ($d['pocty'] as $p): ?>
    <a href="<?= $odkaz((string)$p['komponent'], '') ?>"<?= $filter['k'] === $p['komponent'] ? ' aria-current="true"' : '' ?>><span><?= S::e($p['nazov']) ?></span> <span class="pocet"><?= (int)$p['pocet'] ?></span></a>
<?php endforeach; ?>
<?php if ($emaily > 0): ?>
    <a href="<?= $odkaz('', 'email') ?>"<?= $filter['k'] === '' && $filter['t'] === 'email' ? ' aria-current="true"' : '' ?>><span><?= T::t('sprava_textov.emaily') ?></span> <span class="pocet"><?= $emaily ?></span></a>
<?php endif; ?>
  </nav>
  <div class="texty-zoznam blok">
<?php if ($d['texty'] === []): ?>
    <p><?= T::t('sprava_textov.nic') ?></p>
<?php endif; ?>
<?php foreach ($d['texty'] as $r):
    $email = \in_array($r['typ'], ['email_predmet', 'email_telo'], true);
    $typ = $email ? 'email' : (string)$r['typ'];
    $moze = $email ? $d['moze_email'] : $d['moze_upravit'];
    $otvorene = $d['otvorene'] === (int)$r['id'];
    $nazov = (string)($r['popis'] ?: $r['kluc']);
    $hodnota = $otvorene && $d['zadane'] !== null ? $d['zadane'] : (string)$r['text'];
?>
    <div class="riadok text-riadok<?= $email ? ' email' : '' ?>">
      <div class="riadok-nazov"><span class="stitok typ-<?= S::e($typ) ?>"><?= T::t($typy[$typ] ?? 'sprava_textov.typ_text') ?></span> <span class="drobne"><?= S::e($r['komponent_nazov']) ?></span><br><strong><?= S::e($nazov) ?></strong></div>
      <div class="riadok-hodnota"><?= S::e($r['text']) ?></div>
      <?= R::ceruzka(S::e($nazov), $moze, $otvorene) ?>
<?php if ($moze): ?>
        <form method="post" action="<?= S::e($d['spat']) ?>" autocomplete="off">
          <?= $d['csrf_pole'] ?>
          <input type="hidden" name="id" value="<?= (int)$r['id'] ?>">
          <input type="hidden" name="verzia" value="<?= (int)$r['verzia'] ?>">
<?php if ($r['typ'] === 'email_telo'): ?>
          <textarea name="hodnota" rows="6" required maxlength="<?= (int)$r['max_dlzka'] ?>" data-pocitadlo aria-label="<?= S::e($nazov) ?>"><?= S::e($hodnota) ?></textarea>
<?php else: ?>
          <input type="text" name="hodnota" required maxlength="<?= (int)$r['max_dlzka'] ?>" value="<?= S::e($hodnota) ?>" data-pocitadlo aria-label="<?= S::e($nazov) ?>">
<?php endif; ?>
          <p class="drobne"><span data-limit><?= T::t('sprava_textov.znakov', ['pocet' => $r['max_dlzka']]) ?>.</span><?php if ((string)$r['povinne_parametre'] !== '' || (string)$r['parametre'] !== ''): ?> <?= T::t('sprava_textov.nechat_symboly', ['zatvorky' => '{' . \str_replace(',', '} {', (string)($r['parametre'] ?: $r['povinne_parametre'])) . '}']) ?><?php endif; ?></p>
<?php if ((int)$r['zmeneny'] === 1): ?>
          <p class="drobne"><?= T::t('sprava_textov.povodny', ['text' => $r['predvoleny_text']]) ?></p>
          <button type="submit" name="akcia" value="obnov" class="druhotne" formnovalidate><?= T::t('sprava_textov.obnovit') ?></button>
<?php endif; ?>
<?php if ($email): ?>
          <p class="upozornenie"><?= T::t('sprava_textov.zamok') ?></p>
          <input name="kod2fa" type="text" inputmode="numeric" maxlength="7" autocomplete="one-time-code" placeholder="<?= T::t('nastavenie_2fa.pole_kod') ?>" aria-label="<?= T::t('nastavenie_2fa.pole_kod') ?>">
<?php endif; ?>
          <?= R::tlacidla($d['spat']) ?>
        </form>
      <?= R::koniec() ?>
<?php endif; ?>
    </div>
<?php endforeach; ?>
<?php if ($strana > 1 || $celkom > $strana * 100):
    $dalsia = static fn(int $s): string => S::e($d['adresa'] . '?' . \http_build_query(\array_filter($filter, static fn(string $v): bool => $v !== '') + ['s' => $s]));
?>
    <p class="strankovanie">
<?php if ($strana > 1): ?>
      <a class="tlacidlo" href="<?= $dalsia($strana - 1) ?>"><?= T::t('sprava_textov.predosla') ?></a>
<?php endif; ?>
<?php if ($celkom > $strana * 100): ?>
      <a class="tlacidlo" href="<?= $dalsia($strana + 1) ?>"><?= T::t('sprava_textov.dalsia') ?></a>
<?php endif; ?>
    </p>
<?php endif; ?>
  </div>
</div>
