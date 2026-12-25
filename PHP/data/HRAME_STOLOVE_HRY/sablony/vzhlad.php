<?php
declare(strict_types=1);
use Hsh\Jadro\Riadok as R;
use Hsh\Jadro\Sablona as S;
use Hsh\Jadro\Texty as T;
use Hsh\Jadro\Vzhlad;
/** @var array<string,mixed> $d */
$u = $d['ulozene'];   // platné hodnoty (zobrazenie)
$h = $d['hodnoty'];   // hodnoty vo formulári (pri chybe zadané)
$farby = ['farba' => 'vzhlad.pole_farba', 'pozadie' => 'vzhlad.pole_pozadie'];
$volby = ['rezim' => 'vzhlad.pole_rezim', 'pismo' => 'vzhlad.pole_pismo', 'velkost' => 'vzhlad.pole_velkost', 'zaoblenie' => 'vzhlad.pole_zaoblenie', 'hustota' => 'vzhlad.pole_hustota'];
$logo = '/HRAME_STOLOVE_HRY/logo.php?v=' . (int)$u['verzia'];
$adresa = '/HRAME_STOLOVE_HRY/vzhlad/index.php';
$zaciatok = static fn(string $pole, string $dalsie = ''): string => '<form method="post" action="' . $adresa . '" autocomplete="off"' . $dalsie . '>'
    . $d['csrf_pole'] . '<input type="hidden" name="verzia" value="' . (int)$u['verzia'] . '"><input type="hidden" name="pole" value="' . $pole . '">';
?>
<h1><?= T::t('jadro.menu.vzhlad') ?></h1>
<?php if (!empty($d['hlaska'])): ?>
<p class="hlaska" role="status"><?= S::e($d['hlaska']) ?></p>
<?php endif; ?>
<?php if (!empty($d['chyba'])): ?>
<p class="chyba" role="alert"><?= S::e($d['chyba']) ?></p>
<?php endif; ?>
<section class="blok" data-nahlad="web">
<p><?= T::t('vzhlad.popis') ?></p>
<div class="riadky">
  <div class="riadok">
    <div class="riadok-nazov"><?= \Hsh\Jadro\Ikona::svg('pismo') ?><?= T::t('vzhlad.pole_nazov') ?></div>
    <div class="riadok-hodnota"><?= S::e($d['nazov_webu']) ?></div>
    <?= R::ceruzka(T::t('vzhlad.pole_nazov'), true, $d['otvorene'] === 'nazov') ?>
      <?= $zaciatok('nazov') ?>
        <input name="nazov" type="text" required minlength="2" maxlength="60" value="<?= S::e($d['nazov_zadany']) ?>" aria-label="<?= T::t('vzhlad.pole_nazov') ?>">
        <?= R::tlacidla($adresa) ?>
      </form>
    <?= R::koniec() ?>
  </div>
  <div class="riadok">
    <div class="riadok-nazov"><?= \Hsh\Jadro\Ikona::svg('obrazok') ?><?= T::t('vzhlad.pole_logo') ?></div>
    <div class="riadok-hodnota"><?php if ($u['ma_logo']): ?><img class="logo-nahlad" src="<?= S::e($logo) ?>" alt=""><?php else: ?><?= T::t('vzhlad.logo_ziadne') ?><?php endif; ?></div>
    <?= R::ceruzka(T::t('vzhlad.pole_logo'), true, $d['otvorene'] === 'logo') ?>
      <?= $zaciatok('logo', ' enctype="multipart/form-data"') ?>
        <input name="logo" type="file" accept="image/png" aria-label="<?= T::t('vzhlad.pole_logo') ?>">
<?php if ($u['ma_logo']): ?>
        <label class="volba"><input type="checkbox" name="logo_odstranit" value="1"> <?= T::t('vzhlad.logo_odstranit') ?></label>
<?php endif; ?>
        <?= R::tlacidla($adresa) ?>
      </form>
    <?= R::koniec() ?>
  </div>
<?php foreach ($farby as $pole => $kluc): ?>
  <div class="riadok">
    <div class="riadok-nazov"><?= \Hsh\Jadro\Ikona::svg(['rezim' => 'rezim', 'pismo' => 'pismo', 'velkost' => 'velkost_pisma', 'zaoblenie' => 'zaoblenie', 'hustota' => 'hustota', 'farba' => 'moj_vzhlad', 'pozadie' => 'moj_vzhlad'][$pole]) ?><?= T::t($kluc) ?></div>
    <div class="riadok-hodnota"><input type="color" class="vzorka-pole" value="<?= S::e($u[$pole]) ?>" disabled aria-label="<?= T::t($kluc) ?>"> <code><?= S::e($u[$pole]) ?></code></div>
    <?= R::ceruzka(T::t($kluc), true, $d['otvorene'] === $pole) ?>
      <?= $zaciatok($pole) ?>
        <input name="<?= $pole ?>" type="color" value="<?= S::e($h[$pole]) ?>" aria-label="<?= T::t($kluc) ?>">
<?php if ($pole === 'farba'): ?>
        <span class="paleta" data-len-js hidden><?php foreach (Vzhlad::PALETA as $kod => $hex): ?><button type="button" class="bodka vzorka-<?= $kod ?>" data-nastav="<?= $hex ?>" title="<?= T::t(Vzhlad::PALETA_TEXT[$kod]) ?>" aria-label="<?= T::t(Vzhlad::PALETA_TEXT[$kod]) ?>"></button><?php endforeach; ?></span>
<?php endif; ?>
        <?= R::tlacidla($adresa) ?>
      </form>
    <?= R::koniec() ?>
  </div>
<?php endforeach; ?>
<?php foreach ($volby as $pole => $kluc): ?>
  <div class="riadok">
    <div class="riadok-nazov"><?= \Hsh\Jadro\Ikona::svg(['rezim' => 'rezim', 'pismo' => 'pismo', 'velkost' => 'velkost_pisma', 'zaoblenie' => 'zaoblenie', 'hustota' => 'hustota', 'farba' => 'moj_vzhlad', 'pozadie' => 'moj_vzhlad'][$pole]) ?><?= T::t($kluc) ?></div>
    <div class="riadok-hodnota"><?= T::t(Vzhlad::VOLBY[$pole][$u[$pole]]) ?></div>
    <?= R::ceruzka(T::t($kluc), true, $d['otvorene'] === $pole) ?>
      <?= $zaciatok($pole) ?>
        <select name="<?= $pole ?>" aria-label="<?= T::t($kluc) ?>">
<?php foreach (Vzhlad::VOLBY[$pole] as $hodnota => $text): ?>
          <option value="<?= $hodnota ?>"<?= $h[$pole] === $hodnota ? ' selected' : '' ?>><?= T::t($text) ?></option>
<?php endforeach; ?>
        </select>
        <?= R::tlacidla($adresa) ?>
      </form>
    <?= R::koniec() ?>
  </div>
<?php endforeach; ?>
  <div class="riadok">
    <div class="riadok-nazov"><?= \Hsh\Jadro\Ikona::svg('moj_vzhlad') ?><?= T::t('vzhlad.pole_povolene') ?></div>
    <div class="riadok-hodnota"><?php foreach ($u['povolene_farby'] as $kod): ?><span class="vzorka vzorka-<?= $kod ?>"><?= T::t(Vzhlad::PALETA_TEXT[$kod]) ?></span><?php endforeach; ?></div>
    <?= R::ceruzka(T::t('vzhlad.pole_povolene'), true, $d['otvorene'] === 'povolene') ?>
      <?= $zaciatok('povolene') ?>
        <fieldset class="farby">
          <legend class="skryte"><?= T::t('vzhlad.pole_povolene') ?></legend>
<?php foreach (array_keys(Vzhlad::PALETA) as $kod): ?>
          <label class="volba"><input type="checkbox" name="povolene[]" value="<?= $kod ?>"<?= in_array($kod, $h['povolene_farby'], true) ? ' checked' : '' ?>> <span class="vzorka vzorka-<?= $kod ?>"><?= T::t(Vzhlad::PALETA_TEXT[$kod]) ?></span></label>
<?php endforeach; ?>
        </fieldset>
        <?= R::tlacidla($adresa) ?>
      </form>
    <?= R::koniec() ?>
  </div>
</div>
<form method="post" action="<?= $adresa ?>">
  <?= $d['csrf_pole'] ?>
  <input type="hidden" name="verzia" value="<?= (int)$u['verzia'] ?>">
  <p><button type="submit" name="povodne" value="1" class="druhe"><?= \Hsh\Jadro\Ikona::svg('predvolene') ?><?= T::t('vzhlad.povodna') ?></button></p>
</form>
</section>
