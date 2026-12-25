<?php
declare(strict_types=1);
// Sprievodca pridaním 2FA: 1. aplikácia v telefóne, 2. pridanie účtu, 3. overenie kódu (4. záložné kódy = zalozne_kody.php).
use Hsh\Jadro\Sablona as S;
use Hsh\Jadro\Texty as T;
/** @var array<string,mixed> $d */
$krok = (int)$d['krok'];
$adresa = '/HRAME_STOLOVE_HRY/nastavenie_2fa.php';
// odkaz sa zobrazí len na oficiálny obchod, nech je v tabuľke textov čokoľvek
$odkaz = static function (string $klucAdresy, string $klucTextu): string {
    $url = T::text($klucAdresy);
    if (\preg_match('#^https://(play\.google\.com|apps\.apple\.com)/#', $url) !== 1) {
        return '';
    }
    return S::externyOdkaz($url, T::t($klucTextu));
};
?>
<h1><?= T::t('nastavenie_2fa.nadpis') ?></h1>
<?php if (!empty($d['vyzva'])): ?>
<p class="upozornenie" role="status"><?= S::e($d['vyzva']) ?></p>
<?php endif; ?>
<p class="drobne"><?= T::t('sprievodca.krok', ['krok' => $krok, 'spolu' => 4]) ?></p>
<?php if (!empty($d['chyba'])): ?>
<p class="chyba" role="alert"><?= S::e($d['chyba']) ?></p>
<?php endif; ?>
<section class="blok">
<?php if ($krok === 1): ?>
<h2><?= T::t('nastavenie_2fa.krok_aplikacia') ?></h2>
<p><?= T::t('nastavenie_2fa.uvod') ?></p>
<p><?= T::t('nastavenie_2fa.instalacia') ?></p>
<ul>
<?php foreach ([
    ['nastavenie_2fa.app_google', 'nastavenie_2fa.url_google_android', 'nastavenie_2fa.url_google_iphone'],
    ['nastavenie_2fa.app_microsoft', 'nastavenie_2fa.url_microsoft_android', 'nastavenie_2fa.url_microsoft_iphone'],
] as [$nazov, $android, $iphone]): ?>
  <li><strong><?= T::t($nazov) ?></strong><br>
    <?= $odkaz($android, 'nastavenie_2fa.obchod_android') ?><br>
    <?= $odkaz($iphone, 'nastavenie_2fa.obchod_iphone') ?></li>
<?php endforeach; ?>
</ul>
<?php elseif ($krok === 2): ?>
<h2><?= T::t('nastavenie_2fa.krok_ucet') ?></h2>
<p><?= T::t('nastavenie_2fa.qr') ?></p>
<p><?= \Hsh\Jadro\QrKod::svg($d['tajomstvo']['uri'], T::text('nastavenie_2fa.qr_popis')) ?></p>
<p><strong><?= T::t('nastavenie_2fa.qr_rucne') ?></strong></p>
<p><?= T::t('nastavenie_2fa.krok1') ?></p>
<p><?= T::t('nastavenie_2fa.krok2') ?></p>
<p class="kluc"><code><?= S::e($d['tajomstvo']['formatovane']) ?></code></p>
<p class="drobne"><?= T::t('nastavenie_2fa.kluc_upozornenie') ?> <code><?= S::e($d['tajomstvo']['uri']) ?></code></p>
<?php else: ?>
<h2><?= T::t('nastavenie_2fa.krok_overenie') ?></h2>
<p><?= T::t('nastavenie_2fa.krok3') ?></p>
<form method="post" action="<?= $adresa ?>?krok=3" autocomplete="off">
  <?= $d['csrf_pole'] ?>
  <p>
    <label for="kod"><?= T::t('nastavenie_2fa.pole_kod') ?></label>
    <input id="kod" name="kod" type="text" inputmode="numeric" pattern="[0-9 ]{6,7}" maxlength="7" required autocomplete="one-time-code">
  </p>
  <p><button type="submit"><?= \Hsh\Jadro\Ikona::svg('dvojfaktor') ?><?= T::t('nastavenie_2fa.tlacidlo') ?></button></p>
</form>
<?php endif; ?>
<p>
<?php if ($krok > 1): ?>
  <a class="spat" href="<?= $adresa ?>?krok=<?= $krok - 1 ?>" title="<?= T::t('jadro.spat.krok_bublina') ?>"><span aria-hidden="true">&#8592;</span> <?= T::t('sprievodca.spat') ?></a>
<?php endif; ?>
<?php if ($krok < 3): ?>
  <a class="tlacidlo" href="<?= $adresa ?>?krok=<?= $krok + 1 ?>"><?= T::t('sprievodca.dalej') ?></a>
<?php endif; ?>
</p>
<?php if (!empty($d['mozno_odlozit'])): ?>
<p><a href="/HRAME_STOLOVE_HRY/index.php"><?= T::t('nastavenie_2fa.neskor') ?></a></p>
<?php endif; ?>
</section>
