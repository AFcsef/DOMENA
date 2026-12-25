<?php
declare(strict_types=1);
use Hsh\Jadro\Riadok as R;
use Hsh\Jadro\Sablona as S;
use Hsh\Jadro\Texty as T;
use Hsh\Jadro\Vzhlad;
/** @var array<string,mixed> $d */
$o = $d['osobne'];
$web = $d['web'];
$volby = ['rezim' => 'vzhlad.pole_rezim', 'velkost' => 'vzhlad.pole_velkost', 'hustota' => 'vzhlad.pole_hustota'];
$farba = in_array($o['farba'], $web['povolene_farby'], true) ? $o['farba'] : null;
$animacie = [1 => 'vzhlad.animacie.zapnute', 0 => 'vzhlad.animacie.vypnute'];
$odkazy = [1 => 'vzhlad.odkazy.nova', 0 => 'vzhlad.odkazy.tato'];
$adresa = '/HRAME_STOLOVE_HRY/vzhlad/moj.php';
$zaciatok = static fn(string $pole): string => '<form method="post" action="' . $adresa . '" autocomplete="off">'
    . $d['csrf_pole'] . '<input type="hidden" name="pole" value="' . $pole . '">';
?>
<h1><?= T::t('profil.menu_vzhlad') ?></h1>
<?= \Hsh\Jadro\Sablona::spat('/HRAME_STOLOVE_HRY/profil.php', 'jadro.spat.profil') ?>
<?php if (!empty($d['hlaska'])): ?>
<p class="hlaska" role="status"><?= S::e($d['hlaska']) ?></p>
<?php endif; ?>
<?php if (!empty($d['chyba'])): ?>
<p class="chyba" role="alert"><?= S::e($d['chyba']) ?></p>
<?php endif; ?>
<section class="blok" data-nahlad="osobny" data-rezim="<?= S::e($web['rezim']) ?>" data-velkost="<?= S::e($web['velkost']) ?>" data-hustota="<?= S::e($web['hustota']) ?>">
<p><?= T::t('vzhlad.osobny_popis') ?></p>
<div class="riadky">
<?php foreach ($volby as $pole => $kluc): ?>
  <div class="riadok">
    <div class="riadok-nazov"><?= \Hsh\Jadro\Ikona::svg(['rezim' => 'rezim', 'pismo' => 'pismo', 'velkost' => 'velkost_pisma', 'zaoblenie' => 'zaoblenie', 'hustota' => 'hustota', 'farba' => 'moj_vzhlad', 'pozadie' => 'moj_vzhlad'][$pole]) ?><?= T::t($kluc) ?></div>
    <div class="riadok-hodnota"><?= T::t($o[$pole] === null ? 'vzhlad.podla_webu' : Vzhlad::VOLBY[$pole][$o[$pole]]) ?></div>
    <?= R::ceruzka(T::t($kluc), true, $d['otvorene'] === $pole) ?>
      <?= $zaciatok($pole) ?>
        <select name="<?= $pole ?>" aria-label="<?= T::t($kluc) ?>">
          <option value=""><?= T::t('vzhlad.podla_webu') ?></option>
<?php foreach (Vzhlad::VOLBY[$pole] as $hodnota => $text): ?>
          <option value="<?= $hodnota ?>"<?= $o[$pole] === $hodnota ? ' selected' : '' ?>><?= T::t($text) ?></option>
<?php endforeach; ?>
        </select>
        <?= R::tlacidla($adresa) ?>
      </form>
    <?= R::koniec() ?>
  </div>
<?php endforeach; ?>
  <div class="riadok">
    <div class="riadok-nazov"><?= \Hsh\Jadro\Ikona::svg('moj_vzhlad') ?><?= T::t('vzhlad.pole_farba') ?></div>
    <div class="riadok-hodnota"><?php if ($farba === null): ?><?= T::t('vzhlad.podla_webu') ?><?php else: ?><span class="vzorka vzorka-<?= $farba ?>"><?= T::t(Vzhlad::PALETA_TEXT[$farba]) ?></span><?php endif; ?></div>
    <?= R::ceruzka(T::t('vzhlad.pole_farba'), true, $d['otvorene'] === 'farba') ?>
      <?= $zaciatok('farba') ?>
        <fieldset class="farby">
          <legend class="skryte"><?= T::t('vzhlad.pole_farba') ?></legend>
          <label class="volba"><input type="radio" name="farba" value=""<?= $farba === null ? ' checked' : '' ?>> <?= T::t('vzhlad.podla_webu') ?></label>
<?php foreach ($web['povolene_farby'] as $kod): ?>
          <label class="volba"><input type="radio" name="farba" value="<?= $kod ?>"<?= $farba === $kod ? ' checked' : '' ?>> <span class="vzorka vzorka-<?= $kod ?>"><?= T::t(Vzhlad::PALETA_TEXT[$kod]) ?></span></label>
<?php endforeach; ?>
        </fieldset>
        <?= R::tlacidla($adresa) ?>
      </form>
    <?= R::koniec() ?>
  </div>
  <div class="riadok">
    <div class="riadok-nazov"><?= \Hsh\Jadro\Ikona::svg('animacie') ?><?= T::t('vzhlad.pole_animacie') ?></div>
    <div class="riadok-hodnota"><?= T::t($animacie[(int)$o['animacie']]) ?></div>
    <?= R::ceruzka(T::t('vzhlad.pole_animacie'), true, $d['otvorene'] === 'animacie') ?>
      <?= $zaciatok('animacie') ?>
        <select name="animacie" aria-label="<?= T::t('vzhlad.pole_animacie') ?>">
<?php foreach ($animacie as $hodnota => $text): ?>
          <option value="<?= $hodnota ?>"<?= (int)$o['animacie'] === $hodnota ? ' selected' : '' ?>><?= T::t($text) ?></option>
<?php endforeach; ?>
        </select>
        <?= R::tlacidla($adresa) ?>
      </form>
    <?= R::koniec() ?>
  </div>
  <div class="riadok">
    <div class="riadok-nazov"><?= \Hsh\Jadro\Ikona::svg('externy') ?><?= T::t('vzhlad.pole_odkazy') ?></div>
    <div class="riadok-hodnota"><?= T::t($odkazy[(int)$o['odkazy_nova_karta']]) ?></div>
    <?= R::ceruzka(T::t('vzhlad.pole_odkazy'), true, $d['otvorene'] === 'odkazy') ?>
      <?= $zaciatok('odkazy') ?>
        <select name="odkazy" aria-label="<?= T::t('vzhlad.pole_odkazy') ?>">
<?php foreach ($odkazy as $hodnota => $text): ?>
          <option value="<?= $hodnota ?>"<?= (int)$o['odkazy_nova_karta'] === $hodnota ? ' selected' : '' ?>><?= T::t($text) ?></option>
<?php endforeach; ?>
        </select>
        <?= R::tlacidla($adresa) ?>
      </form>
    <?= R::koniec() ?>
  </div>
</div>
<form method="post" action="<?= $adresa ?>">
  <?= $d['csrf_pole'] ?>
  <p><button type="submit" name="povodne" value="1" class="druhe"><?= \Hsh\Jadro\Ikona::svg('predvolene') ?><?= T::t('vzhlad.povodna') ?></button></p>
</form>
</section>
