<?php
declare(strict_types=1);
use Hsh\Jadro\Sablona as S;
use Hsh\Jadro\Texty as T;
use Hsh\Jadro\Vzhlad;
/** @var array<string,mixed> $d */
$o = $d['osobne'];
$web = $d['web'];
$volby = ['rezim' => 'vzhlad.pole_rezim', 'velkost' => 'vzhlad.pole_velkost', 'hustota' => 'vzhlad.pole_hustota'];
$farba = in_array($o['farba'], $web['povolene_farby'], true) ? $o['farba'] : null;
$animacie = [1 => 'vzhlad.animacie.zapnute', 0 => 'vzhlad.animacie.vypnute'];
?>
<h1><?= T::t('jadro.menu.vzhlad') ?></h1>
<p><a href="/HRAME_STOLOVE_HRY/profil.php"><?= T::t('profil.nadpis') ?></a></p>
<?php if (!empty($d['hlaska'])): ?>
<p class="hlaska" role="status"><?= S::e($d['hlaska']) ?></p>
<?php endif; ?>
<?php if (!empty($d['chyba'])): ?>
<p class="chyba" role="alert"><?= S::e($d['chyba']) ?></p>
<?php endif; ?>
<section class="blok">
<p><?= T::t('vzhlad.osobny_popis') ?></p>
<?php if (!$d['upravit']): ?>
<dl class="udaje">
<?php foreach ($volby as $pole => $kluc): ?>
  <dt><?= T::t($kluc) ?></dt><dd><?= T::t($o[$pole] === null ? 'vzhlad.podla_webu' : Vzhlad::VOLBY[$pole][$o[$pole]]) ?></dd>
<?php endforeach; ?>
  <dt><?= T::t('vzhlad.pole_farba') ?></dt>
  <dd><?php if ($farba === null): ?><?= T::t('vzhlad.podla_webu') ?><?php else: ?><span class="vzorka vzorka-<?= $farba ?>"><?= T::t(Vzhlad::PALETA_TEXT[$farba]) ?></span><?php endif; ?></dd>
  <dt><?= T::t('vzhlad.pole_animacie') ?></dt><dd><?= T::t($animacie[(int)$o['animacie']]) ?></dd>
</dl>
<p><a class="tlacidlo" href="/HRAME_STOLOVE_HRY/vzhlad/moj.php?upravit=1"><?= T::t('jadro.akcia.upravit') ?></a></p>
<?php else: ?>
<form id="vzhlad-osobny" method="post" action="/HRAME_STOLOVE_HRY/vzhlad/moj.php" autocomplete="off" data-rezim="<?= S::e($web['rezim']) ?>" data-velkost="<?= S::e($web['velkost']) ?>" data-hustota="<?= S::e($web['hustota']) ?>">
  <?= $d['csrf_pole'] ?>
<?php foreach ($volby as $pole => $kluc): ?>
  <p>
    <label for="<?= $pole ?>"><?= T::t($kluc) ?></label>
    <select id="<?= $pole ?>" name="<?= $pole ?>">
      <option value=""><?= T::t('vzhlad.podla_webu') ?></option>
<?php foreach (Vzhlad::VOLBY[$pole] as $hodnota => $text): ?>
      <option value="<?= $hodnota ?>"<?= $o[$pole] === $hodnota ? ' selected' : '' ?>><?= T::t($text) ?></option>
<?php endforeach; ?>
    </select>
  </p>
<?php endforeach; ?>
  <fieldset class="farby">
    <legend><?= T::t('vzhlad.pole_farba') ?></legend>
    <label class="volba"><input type="radio" name="farba" value=""<?= $farba === null ? ' checked' : '' ?>> <?= T::t('vzhlad.podla_webu') ?></label>
<?php foreach ($web['povolene_farby'] as $kod): ?>
    <label class="volba"><input type="radio" name="farba" value="<?= $kod ?>"<?= $farba === $kod ? ' checked' : '' ?>> <span class="vzorka vzorka-<?= $kod ?>"><?= T::t(Vzhlad::PALETA_TEXT[$kod]) ?></span></label>
<?php endforeach; ?>
  </fieldset>
  <p>
    <label for="animacie"><?= T::t('vzhlad.pole_animacie') ?></label>
    <select id="animacie" name="animacie">
<?php foreach ($animacie as $hodnota => $text): ?>
      <option value="<?= $hodnota ?>"<?= (int)$o['animacie'] === $hodnota ? ' selected' : '' ?>><?= T::t($text) ?></option>
<?php endforeach; ?>
    </select>
  </p>
  <p class="akcie-formulara">
    <button type="submit"><?= T::t('jadro.tlacidlo.ulozit') ?></button>
    <a class="tlacidlo druhe" href="/HRAME_STOLOVE_HRY/vzhlad/moj.php"><?= T::t('jadro.tlacidlo.zrusit') ?></a>
    <button type="submit" name="povodne" value="1" class="druhe"><?= T::t('vzhlad.povodna') ?></button>
  </p>
</form>
<?php endif; ?>
</section>
