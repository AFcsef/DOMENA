<?php
declare(strict_types=1);
use Hsh\Jadro\Riadok as R;
use Hsh\Jadro\Sablona as S;
use Hsh\Jadro\Texty as T;
/** @var array<string,mixed> $d */
$p = $d['profil'];
$ma2fa = (int)$p['dvojfaktor_zapnuty'] === 1;
$adresa = '/HRAME_STOLOVE_HRY/profil.php';
$o = $d['otvorene'];
$zaciatok = static fn(string $akcia): string => '<form method="post" action="' . $adresa . '">' . $d['csrf_pole']
    . '<input type="hidden" name="akcia" value="' . $akcia . '">';
// súčasné heslo a pri zapnutej 2FA aj kód z aplikácie
$overenie = static function (string $pripona, bool $sKodom): void { ?>
        <input id="heslo_<?= $pripona ?>" name="sucasne" type="password" maxlength="1024" required autocomplete="current-password" placeholder="<?= T::t('heslo.pole_sucasne') ?>" aria-label="<?= T::t('heslo.pole_sucasne') ?>">
<?php if ($sKodom): ?>
        <input id="kod_<?= $pripona ?>" name="kod" type="text" inputmode="numeric" maxlength="7" required autocomplete="one-time-code" placeholder="<?= T::t('nastavenie_2fa.pole_kod') ?>" aria-label="<?= T::t('nastavenie_2fa.pole_kod') ?>">
<?php endif;
};
?>
<h1><?= T::t('profil.nadpis') ?></h1>
<?php if (!empty($d['hlaska'])): ?>
<p class="hlaska" role="status"><?= S::e($d['hlaska']) ?></p>
<?php endif; ?>
<?php if (!empty($d['chyba'])): ?>
<p class="chyba" role="alert"><?= S::e($d['chyba']) ?></p>
<?php endif; ?>
<section class="blok">
<div class="riadky">
  <div class="riadok">
    <div class="riadok-nazov"><?= T::t('registracia.pole_meno') ?></div>
    <div class="riadok-hodnota"><?= S::e($p['prihlasovacie_meno']) ?></div>
  </div>
  <div class="riadok">
    <div class="riadok-nazov"><?= T::t('zoznam.stlpec_zobrazene') ?></div>
    <div class="riadok-hodnota"><?= S::e($p['zobrazene_meno']) ?></div>
    <?= R::ceruzka(T::t('zoznam.stlpec_zobrazene'), true, $o === 'meno') ?>
      <?= $zaciatok('meno') ?>
        <input id="zobrazene_meno" name="zobrazene_meno" type="text" maxlength="80" autocomplete="nickname" value="<?= S::e($p['zobrazene_meno']) ?>" aria-label="<?= T::t('zoznam.stlpec_zobrazene') ?>">
        <?= R::tlacidla($adresa) ?>
        <p class="drobne"><?= T::t('profil.meno_napoveda') ?></p>
      </form>
    <?= R::koniec() ?>
  </div>
  <div class="riadok">
    <div class="riadok-nazov"><?= T::t('zoznam.stlpec_email') ?></div>
    <div class="riadok-hodnota"><?= S::e($p['email']) ?></div>
    <?= R::ceruzka(T::t('zoznam.stlpec_email'), true, $o === 'email') ?>
      <?= $zaciatok('email') ?>
        <input id="email" name="email" type="email" maxlength="190" required autocomplete="email" placeholder="<?= T::t('profil.email_novy') ?>" aria-label="<?= T::t('profil.email_novy') ?>">
<?php $overenie('email', $ma2fa); ?>
        <?= R::tlacidla($adresa) ?>
      </form>
    <?= R::koniec() ?>
  </div>
<?php if (!empty($d['moze_zalozny']) || $d['zalozny'] !== ''): ?>
  <div class="riadok">
    <div class="riadok-nazov"><?= T::t('profil.zalozny_nadpis') ?></div>
    <div class="riadok-hodnota"><?= S::e($d['zalozny']) ?></div>
    <?= R::ceruzka(T::t('profil.zalozny_nadpis'), true, $o === 'zalozny' || $o === 'zalozny_odstran') ?>
<?php if (!empty($d['moze_zalozny'])): ?>
      <?= $zaciatok('zalozny') ?>
        <p class="drobne"><?= T::t('profil.zalozny_popis') ?></p>
        <input id="zalozny" name="email" type="email" maxlength="190" required autocomplete="email" placeholder="<?= T::t('profil.zalozny_pole') ?>" aria-label="<?= T::t('profil.zalozny_pole') ?>">
<?php $overenie('zalozny', $ma2fa); ?>
        <?= R::tlacidla($adresa) ?>
      </form>
<?php endif; ?>
<?php if ($d['zalozny'] !== ''): ?>
      <details<?= $o === 'zalozny_odstran' || empty($d['moze_zalozny']) ? ' open' : '' ?>>
        <summary><?= T::t('profil.zalozny_odstranit') ?></summary>
        <?= $zaciatok('zalozny_odstran') ?>
<?php $overenie('zalozny_o', $ma2fa); ?>
          <button type="submit" class="druhe"><?= T::t('profil.zalozny_odstranit') ?></button>
        </form>
      </details>
<?php endif; ?>
    <?= R::koniec() ?>
  </div>
<?php endif; ?>
  <div class="riadok">
    <div class="riadok-nazov"><?= T::t('prihlasenie.pole_heslo') ?></div>
    <div class="riadok-hodnota" aria-hidden="true">&#8226;&#8226;&#8226;&#8226;&#8226;&#8226;&#8226;&#8226;</div>
    <?= R::ceruzka(T::t('prihlasenie.pole_heslo'), true, $o === 'heslo') ?>
      <?= $zaciatok('heslo') ?>
<?php $overenie('nove', false); ?>
<?php require __DIR__ . '/polia_hesla.php'; ?>
        <?= R::tlacidla($adresa) ?>
      </form>
    <?= R::koniec() ?>
  </div>
  <div class="riadok">
    <div class="riadok-nazov"><?= T::t('nastavenie_2fa.nadpis_uz_zapnute') ?></div>
    <div class="riadok-hodnota"><?= T::t($ma2fa ? 'jadro.hodnota.ano' : 'jadro.hodnota.nie') ?><?php if ($ma2fa && $p['vyzadovane_overenie'] === 'aplikacia'): ?> <span class="drobne"><?= T::t('nastavenie_2fa.chyba_povinne') ?></span><?php endif; ?></div>
<?php if (!$ma2fa): ?>
    <a class="ceruzka" href="/HRAME_STOLOVE_HRY/nastavenie_2fa.php" title="<?= T::t('nastavenie_2fa.tlacidlo') ?>" aria-label="<?= T::t('nastavenie_2fa.tlacidlo') ?>"><svg class="ikona" viewBox="0 0 24 24" aria-hidden="true" focusable="false"><path d="M4 20h16M14.5 4.5l4 4L9 18l-5 1 1-5z"/></svg></a>
<?php elseif ($p['vyzadovane_overenie'] === 'aplikacia'): ?>
    <?= R::ceruzka(T::t('nastavenie_2fa.nadpis_uz_zapnute'), false) ?>
<?php else: ?>
    <?= R::ceruzka(T::t('nastavenie_2fa.nadpis_uz_zapnute'), true, $o === 'vypni2fa') ?>
      <?= $zaciatok('vypni2fa') ?>
        <p class="upozornenie"><?= T::t('nastavenie_2fa.vypnut_upozornenie') ?></p>
        <input id="heslo_2fa" name="sucasne" type="password" maxlength="1024" required autocomplete="current-password" placeholder="<?= T::t('heslo.pole_sucasne') ?>" aria-label="<?= T::t('heslo.pole_sucasne') ?>">
        <input id="kod_2fa" name="kod" type="text" maxlength="20" required autocomplete="one-time-code" placeholder="<?= T::t('dvojfaktor.pole_kod') ?>" aria-label="<?= T::t('dvojfaktor.pole_kod') ?>">
        <button type="submit"><?= T::t('nastavenie_2fa.vypnut') ?></button>
        <?= R::tlacidla($adresa) ?>
      </form>
    <?= R::koniec() ?>
<?php endif; ?>
  </div>
  <div class="riadok">
    <div class="riadok-nazov"><?= T::t('jadro.menu.vzhlad') ?></div>
    <div class="riadok-hodnota"><?= T::t('vzhlad.osobny_popis') ?></div>
    <a class="ceruzka" href="/HRAME_STOLOVE_HRY/vzhlad/moj.php" title="<?= T::t('jadro.akcia.upravit') ?>" aria-label="<?= T::t('jadro.akcia.upravit') ?>: <?= T::t('jadro.menu.vzhlad') ?>"><svg class="ikona" viewBox="0 0 24 24" aria-hidden="true" focusable="false"><path d="M4 20h16M14.5 4.5l4 4L9 18l-5 1 1-5z"/></svg></a>
  </div>
</div>
<?php if (!$ma2fa && $d['cakajuce_roly'] !== ''): ?>
<p class="upozornenie"><?= T::t('profil.rola_obmedzena', ['rola' => $d['cakajuce_roly']]) ?></p>
<?php endif; ?>
</section>
<?php if (!empty($d['prava'])): ?>
<section class="blok">
<h2><?= T::t('uvod.prava_nadpis') ?></h2>
<ul>
<?php foreach ($d['prava'] as $pravo): ?>
  <li><?= S::e($pravo) ?></li>
<?php endforeach; ?>
</ul>
</section>
<?php endif; ?>
