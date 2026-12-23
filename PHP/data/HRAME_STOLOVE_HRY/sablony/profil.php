<?php
declare(strict_types=1);
use Hsh\Jadro\Sablona as S;
use Hsh\Jadro\Texty as T;
/** @var array<string,mixed> $d */
$p = $d['profil'];
$ma2fa = (int)$p['dvojfaktor_zapnuty'] === 1;
$adresa = '/HRAME_STOLOVE_HRY/profil.php';
?>
<h1><?= T::t('profil.nadpis') ?></h1>
<?php if (!empty($d['hlaska'])): ?>
<p class="hlaska" role="status"><?= S::e($d['hlaska']) ?></p>
<?php endif; ?>
<?php if (!empty($d['chyba'])): ?>
<p class="chyba" role="alert"><?= S::e($d['chyba']) ?></p>
<?php endif; ?>
<section class="blok">
<dl class="udaje">
  <dt><?= T::t('registracia.pole_meno') ?></dt><dd><?= S::e($p['prihlasovacie_meno']) ?></dd>
  <dt><?= T::t('zoznam.stlpec_email') ?></dt><dd><?= S::e($p['email']) ?></dd>
</dl>
<form method="post" action="<?= $adresa ?>">
  <?= $d['csrf_pole'] ?>
  <input type="hidden" name="akcia" value="meno">
  <p>
    <label for="zobrazene_meno"><?= T::t('zoznam.stlpec_zobrazene') ?></label>
    <input id="zobrazene_meno" name="zobrazene_meno" type="text" maxlength="80" autocomplete="nickname" value="<?= S::e($p['zobrazene_meno']) ?>" aria-describedby="meno_napoveda">
  </p>
  <p class="drobne" id="meno_napoveda"><?= T::t('profil.meno_napoveda') ?></p>
  <p><button type="submit"><?= T::t('jadro.tlacidlo.ulozit') ?></button></p>
</form>

</section>
<section class="blok">
<h2><?= T::t('prihlasenie.pole_heslo') ?></h2>
<p><a href="/HRAME_STOLOVE_HRY/zmena_hesla.php"><?= T::t('heslo.zmenit') ?></a></p>

</section>
<section class="blok">
<h2><?= T::t('nastavenie_2fa.nadpis_uz_zapnute') ?></h2>
<?php if (!$ma2fa): ?>
<?php if ($d['cakajuce_roly'] !== ''): ?>
<p class="upozornenie"><?= T::t('profil.rola_obmedzena', ['rola' => $d['cakajuce_roly']]) ?></p>
<?php endif; ?>
<p><a href="/HRAME_STOLOVE_HRY/nastavenie_2fa.php"><?= T::t('nastavenie_2fa.tlacidlo') ?></a></p>
<?php elseif ($p['vyzadovane_overenie'] === 'aplikacia'): ?>
<p><?= T::t('zalozne_kody.nadpis') ?>. <?= T::t('nastavenie_2fa.chyba_povinne') ?></p>
<?php else: ?>
<p><?= T::t('zalozne_kody.nadpis') ?>.</p>
<details>
  <summary><?= T::t('nastavenie_2fa.vypnut') ?></summary>
  <form method="post" action="<?= $adresa ?>" autocomplete="off">
    <?= $d['csrf_pole'] ?>
    <input type="hidden" name="akcia" value="vypni2fa">
    <p class="upozornenie"><?= T::t('nastavenie_2fa.vypnut_upozornenie') ?></p>
    <p>
      <label for="heslo_2fa"><?= T::t('heslo.pole_sucasne') ?></label>
      <input id="heslo_2fa" name="sucasne" type="password" maxlength="1024" required autocomplete="current-password">
    </p>
    <p>
      <label for="kod_2fa"><?= T::t('dvojfaktor.pole_kod') ?></label>
      <input id="kod_2fa" name="kod" type="text" maxlength="20" required autocomplete="one-time-code">
    </p>
    <p><button type="submit"><?= T::t('nastavenie_2fa.vypnut') ?></button></p>
  </form>
</details>
<?php endif; ?>

</section>
<section class="blok">
<h2><?= T::t('profil.email_zmenit') ?></h2>
<form method="post" action="<?= $adresa ?>">
  <?= $d['csrf_pole'] ?>
  <input type="hidden" name="akcia" value="email">
  <p>
    <label for="email"><?= T::t('profil.email_novy') ?></label>
    <input id="email" name="email" type="email" maxlength="190" required autocomplete="email">
  </p>
  <p>
    <label for="heslo_email"><?= T::t('heslo.pole_sucasne') ?></label>
    <input id="heslo_email" name="sucasne" type="password" maxlength="1024" required autocomplete="current-password">
  </p>
<?php if ($ma2fa): ?>
  <p>
    <label for="kod_email"><?= T::t('nastavenie_2fa.pole_kod') ?></label>
    <input id="kod_email" name="kod" type="text" inputmode="numeric" maxlength="7" required autocomplete="one-time-code">
  </p>
<?php endif; ?>
  <p><button type="submit"><?= T::t('profil.email_zmenit') ?></button></p>
</form>
</section>
<?php if (!empty($d['moze_zalozny']) || $d['zalozny'] !== ''): ?>
<section class="blok">
<h2><?= T::t('profil.zalozny_nadpis') ?></h2>
<p><?= T::t('profil.zalozny_popis') ?></p>
<?php if ($d['zalozny'] !== ''): ?>
<p><strong><?= S::e($d['zalozny']) ?></strong></p>
<?php endif; ?>
<?php if (!empty($d['moze_zalozny'])): ?>
<form method="post" action="<?= $adresa ?>">
  <?= $d['csrf_pole'] ?>
  <input type="hidden" name="akcia" value="zalozny">
  <p>
    <label for="zalozny"><?= T::t('profil.zalozny_pole') ?></label>
    <input id="zalozny" name="email" type="email" maxlength="190" required autocomplete="email">
  </p>
  <p>
    <label for="heslo_zalozny"><?= T::t('heslo.pole_sucasne') ?></label>
    <input id="heslo_zalozny" name="sucasne" type="password" maxlength="1024" required autocomplete="current-password">
  </p>
<?php if ($ma2fa): ?>
  <p>
    <label for="kod_zalozny"><?= T::t('nastavenie_2fa.pole_kod') ?></label>
    <input id="kod_zalozny" name="kod" type="text" inputmode="numeric" maxlength="7" required autocomplete="one-time-code">
  </p>
<?php endif; ?>
  <p><button type="submit"><?= T::t('profil.zalozny_poslat') ?></button></p>
</form>
<?php endif; ?>
<?php if ($d['zalozny'] !== ''): ?>
<details>
  <summary><?= T::t('profil.zalozny_odstranit') ?></summary>
  <form method="post" action="<?= $adresa ?>" autocomplete="off">
    <?= $d['csrf_pole'] ?>
    <input type="hidden" name="akcia" value="zalozny_odstran">
    <p>
      <label for="heslo_zalozny_o"><?= T::t('heslo.pole_sucasne') ?></label>
      <input id="heslo_zalozny_o" name="sucasne" type="password" maxlength="1024" required autocomplete="current-password">
    </p>
<?php if ($ma2fa): ?>
    <p>
      <label for="kod_zalozny_o"><?= T::t('nastavenie_2fa.pole_kod') ?></label>
      <input id="kod_zalozny_o" name="kod" type="text" inputmode="numeric" maxlength="7" required autocomplete="one-time-code">
    </p>
<?php endif; ?>
    <p><button type="submit"><?= T::t('profil.zalozny_odstranit') ?></button></p>
  </form>
</details>
<?php endif; ?>
</section>
<?php endif; ?>
<section class="blok">
<h2><?= T::t('jadro.menu.vzhlad') ?></h2>
<p><?= T::t('vzhlad.osobny_popis') ?></p>
<p><a href="/HRAME_STOLOVE_HRY/vzhlad/moj.php"><?= T::t('jadro.akcia.upravit') ?></a></p>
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
