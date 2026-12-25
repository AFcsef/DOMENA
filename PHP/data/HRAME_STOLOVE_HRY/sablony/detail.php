<?php
declare(strict_types=1);
use Hsh\Jadro\Riadok as R;
use Hsh\Jadro\Sablona as S;
use Hsh\Jadro\Texty as T;
/** @var array<string,mixed> $d */
$p = $d['profil'];
$akcia = '/HRAME_STOLOVE_HRY/pouzivatelia/detail.php?id=' . (int)$p['id'];
?>
<h1><?= S::e($p['prihlasovacie_meno']) ?></h1>
<?= \Hsh\Jadro\Sablona::spat('/HRAME_STOLOVE_HRY/pouzivatelia/zoznam.php', 'jadro.spat.pouzivatelia') ?>
<?php if (!empty($d['hlaska'])): ?>
<p class="hlaska" role="status"><?= S::e($d['hlaska']) ?></p>
<?php endif; ?>
<?php if (!empty($d['chyba'])): ?>
<p class="chyba" role="alert"><?= S::e($d['chyba']) ?></p>
<?php endif; ?>
<section class="blok">
<div class="riadky">
  <div class="riadok">
    <div class="riadok-nazov"><?= \Hsh\Jadro\Ikona::svg('email') ?><?= T::t('zoznam.stlpec_email') ?></div>
    <div class="riadok-hodnota"><?= S::e($p['email']) ?></div>
    <?= R::ceruzka(T::t('zoznam.stlpec_email'), !empty($d['moze_email']), $d['otvorene'] === 'email') ?>
<?php if (!empty($d['moze_email'])): ?>
      <form method="post" action="<?= S::e($akcia) ?>" autocomplete="off">
        <?= $d['csrf_pole'] ?>
        <input type="hidden" name="akcia" value="email">
        <p class="drobne"><?= T::t('detail.email_popis') ?></p>
        <input id="email" name="email" type="email" maxlength="190" required autocomplete="off" placeholder="<?= T::t('profil.email_novy') ?>" aria-label="<?= T::t('profil.email_novy') ?>">
        <input id="kod_email" name="kod2fa" type="text" inputmode="numeric" maxlength="7" required autocomplete="one-time-code" placeholder="<?= T::t('nastavenie_2fa.pole_kod') ?>" aria-label="<?= T::t('nastavenie_2fa.pole_kod') ?>">
        <?= R::tlacidla($akcia) ?>
      </form>
    <?= R::koniec() ?>
<?php endif; ?>
  </div>
  <div class="riadok">
    <div class="riadok-nazov"><?= \Hsh\Jadro\Ikona::svg('zobrazene_meno') ?><?= T::t('zoznam.stlpec_zobrazene') ?></div>
    <div class="riadok-hodnota"><?= S::e($p['zobrazene_meno']) ?></div>
  </div>
  <div class="riadok">
    <div class="riadok-nazov"><?= \Hsh\Jadro\Ikona::svg('aktivna') ?><?= T::t('zoznam.stlpec_aktivny') ?></div>
    <div class="riadok-hodnota"><?= T::t((int)$p['aktivny'] === 1 ? 'jadro.hodnota.ano' : 'jadro.hodnota.nie') ?></div>
  </div>
  <div class="riadok">
    <div class="riadok-nazov"><?= \Hsh\Jadro\Ikona::svg('dvojfaktor') ?><?= T::t('zoznam.stlpec_2fa') ?></div>
    <div class="riadok-hodnota"><?= T::t((int)$p['dvojfaktor_zapnuty'] === 1 ? 'jadro.hodnota.ano' : 'jadro.hodnota.nie') ?></div>
<?php if (!empty($d['moze_2fa'])): ?>
    <?= R::ceruzka(T::t('zoznam.stlpec_2fa'), true, $d['otvorene'] === 'zrus2fa') ?>
      <form method="post" action="<?= S::e($akcia) ?>" autocomplete="off">
        <?= $d['csrf_pole'] ?>
        <input type="hidden" name="akcia" value="zrus2fa">
        <p class="upozornenie"><?= T::t('detail.dvojfaktor_popis') ?></p>
        <input id="kod_2fa_zrus" name="kod2fa" type="text" inputmode="numeric" maxlength="7" required autocomplete="one-time-code" placeholder="<?= T::t('nastavenie_2fa.pole_kod') ?>" aria-label="<?= T::t('nastavenie_2fa.pole_kod') ?>">
        <button type="submit"><?= \Hsh\Jadro\Ikona::svg('zrusit') ?><?= T::t('detail.dvojfaktor_zrusit') ?></button>
        <?= R::tlacidla($akcia) ?>
      </form>
    <?= R::koniec() ?>
<?php endif; ?>
  </div>
  <div class="riadok">
    <div class="riadok-nazov"><?= \Hsh\Jadro\Ikona::svg('prihlasenie_cas') ?><?= T::t('zoznam.stlpec_posledne') ?></div>
    <div class="riadok-hodnota"><?= S::e($p['posledne_prihlasenie']) ?></div>
  </div>
</div>
</section>
<section class="blok">
<h2><?= T::t('detail.roly_nadpis') ?></h2>
<?php $mozeRolu = !empty($d['moze_spravovat']) && !$d['vlastny'] && $d['potvrdenie'] === null; ?>
<div class="riadky">
  <div class="riadok">
    <div class="riadok-nazov"><?= \Hsh\Jadro\Ikona::svg('roly') ?><?= T::t('detail.roly_nadpis') ?></div>
    <div class="riadok-hodnota">
      <ul>
<?php foreach ($d['role_pouzivatela'] as $r): ?>
        <li><?= S::e($r['nazov']) ?> <code><?= S::e($r['kod']) ?></code><?php if ((int)$r['obmedzena'] === 1): ?> <span class="drobne">(<?= T::t('detail.rola_obmedzena') ?>)</span><?php endif; ?></li>
<?php endforeach; ?>
      </ul>
    </div>
    <?= R::ceruzka(T::t('detail.roly_nadpis'), $mozeRolu, $d['otvorene'] === 'vyber') ?>
<?php if ($mozeRolu): ?>
      <form method="post" action="<?= S::e($akcia) ?>" autocomplete="off">
        <?= $d['csrf_pole'] ?>
        <input type="hidden" name="akcia" value="vyber">
        <p>
          <label for="stara"><?= T::t('detail.rola_povodna') ?></label>
          <select id="stara" name="stara" required>
<?php foreach ($d['role_pouzivatela'] as $r): ?>
            <option value="<?= S::e($r['id']) ?>"><?= S::e($r['nazov']) ?></option>
<?php endforeach; ?>
          </select>
        </p>
        <p>
          <label for="nova"><?= T::t('role.formular_nova') ?></label>
          <select id="nova" name="nova" required>
<?php foreach ($d['volne_role'] as $r): ?>
            <option value="<?= S::e($r['id']) ?>"><?= S::e($r['nazov']) ?></option>
<?php endforeach; ?>
          </select>
        </p>
        <div class="pole">
          <label for="kod2fa"><?= T::t('nastavenie_2fa.pole_kod') ?></label>
          <input id="kod2fa" name="kod2fa" type="text" inputmode="numeric" maxlength="7" required autocomplete="one-time-code">
          <details class="bublina"><summary data-vysvetlenie="<?= T::t('jadro.bublina.napoveda') ?>" title="<?= T::t('jadro.napoveda') ?>" aria-label="<?= T::t('jadro.napoveda') ?>">?</summary><p><?= T::t('matica.2fa_napoveda') ?></p></details>
        </div>
        <?= R::tlacidla($akcia) ?>
      </form>
    <?= R::koniec() ?>
<?php endif; ?>
  </div>
</div>
<?php if ($d['potvrdenie'] !== null): ?>
<form method="post" action="<?= S::e($akcia) ?>" autocomplete="off">
  <?= $d['csrf_pole'] ?>
  <input type="hidden" name="akcia" value="vymen">
  <input type="hidden" name="stara" value="<?= S::e($d['potvrdenie']['stara']) ?>">
  <input type="hidden" name="nova" value="<?= S::e($d['potvrdenie']['nova']) ?>">
  <input type="hidden" name="kod2fa" value="<?= S::e($d['potvrdenie']['kod2fa']) ?>">
  <p><strong><?= S::e($d['potvrdenie']['stara_nazov']) ?> &rarr; <?= S::e($d['potvrdenie']['nova_nazov']) ?></strong></p>
  <p><?= T::t('detail.oznamit_otazka') ?></p>
  <p>
    <button type="submit" name="oznamit" value="ano"><?= \Hsh\Jadro\Ikona::svg('email') ?><?= T::t('detail.oznamit_ano') ?></button>
    <button type="submit" name="oznamit" value="nie"><?= T::t('detail.oznamit_nie') ?></button>
  </p>
</form>
<?php endif; ?>
</section>
<h2><?= T::t('detail.opravnenia_nadpis') ?></h2>
<?php if ($d['prava'] === []): ?>
<p><?= T::t('detail.ziadne_opravnenia') ?></p>
<?php else:
    // vlastný rozsah: $d patrí aj kostre stránky, nesmie sa prepísať
    (static function (array $d): void { require __DIR__ . '/opravnenia.php'; })(['prava_rady' => $d['prava'], 'role_nazvy' => '', 'cudzie' => true]);
endif; ?>
