<?php
declare(strict_types=1);
use Hsh\Jadro\Sablona as S;
use Hsh\Jadro\Texty as T;
use Hsh\Jadro\Vzhlad;
/** @var array<string,mixed> $d */
$h = $d['hodnoty'];
$farby = ['farba' => 'vzhlad.pole_farba', 'pozadie' => 'vzhlad.pole_pozadie'];
$volby = ['rezim' => 'vzhlad.pole_rezim', 'pismo' => 'vzhlad.pole_pismo', 'velkost' => 'vzhlad.pole_velkost', 'zaoblenie' => 'vzhlad.pole_zaoblenie', 'hustota' => 'vzhlad.pole_hustota'];
$logo = '/HRAME_STOLOVE_HRY/logo.php?v=' . (int)$h['verzia'];
?>
<h1><?= T::t('jadro.menu.vzhlad') ?></h1>
<?php if (!empty($d['hlaska'])): ?>
<p class="hlaska" role="status"><?= S::e($d['hlaska']) ?></p>
<?php endif; ?>
<?php if (!empty($d['chyba'])): ?>
<p class="chyba" role="alert"><?= S::e($d['chyba']) ?></p>
<?php endif; ?>
<section class="blok">
<p><?= T::t('vzhlad.popis') ?></p>
<?php if (!$d['upravit']): ?>
<dl class="udaje">
  <dt><?= T::t('vzhlad.pole_nazov') ?></dt><dd><?= S::e($d['nazov_webu']) ?></dd>
  <dt><?= T::t('vzhlad.pole_logo') ?></dt>
  <dd><?php if ($h['ma_logo']): ?><img class="logo-nahlad" src="<?= S::e($logo) ?>" alt=""><?php else: ?><?= T::t('vzhlad.logo_ziadne') ?><?php endif; ?></dd>
<?php foreach ($farby as $pole => $kluc): ?>
  <dt><?= T::t($kluc) ?></dt>
  <dd><input type="color" value="<?= S::e($h[$pole]) ?>" disabled aria-label="<?= T::t($kluc) ?>"> <code><?= S::e($h[$pole]) ?></code></dd>
<?php endforeach; ?>
<?php foreach ($volby as $pole => $kluc): ?>
  <dt><?= T::t($kluc) ?></dt><dd><?= T::t(Vzhlad::VOLBY[$pole][$h[$pole]]) ?></dd>
<?php endforeach; ?>
  <dt><?= T::t('vzhlad.pole_povolene') ?></dt>
  <dd class="farby"><?php foreach ($h['povolene_farby'] as $kod): ?><span class="vzorka vzorka-<?= $kod ?>"><?= T::t(Vzhlad::PALETA_TEXT[$kod]) ?></span><?php endforeach; ?></dd>
</dl>
<p><a class="tlacidlo" href="/HRAME_STOLOVE_HRY/vzhlad/index.php?upravit=1"><?= T::t('jadro.akcia.upravit') ?></a></p>
<?php else: ?>
<form id="vzhlad-formular" method="post" action="/HRAME_STOLOVE_HRY/vzhlad/index.php" enctype="multipart/form-data" autocomplete="off">
  <?= $d['csrf_pole'] ?>
  <input type="hidden" name="verzia" value="<?= (int)$h['verzia'] ?>">
  <p>
    <label for="nazov"><?= T::t('vzhlad.pole_nazov') ?></label>
    <input id="nazov" name="nazov" type="text" required minlength="2" maxlength="60" value="<?= S::e($d['nazov_webu']) ?>">
  </p>
  <p>
    <label for="logo"><?= T::t('vzhlad.pole_logo') ?></label>
    <input id="logo" name="logo" type="file" accept="image/png">
  </p>
<?php if ($h['ma_logo']): ?>
  <p>
    <img class="logo-nahlad" src="<?= S::e($logo) ?>" alt="">
    <label class="volba"><input type="checkbox" name="logo_odstranit" value="1"> <?= T::t('vzhlad.logo_odstranit') ?></label>
  </p>
<?php endif; ?>
<?php foreach ($farby as $pole => $kluc): ?>
  <p>
    <label for="<?= $pole ?>"><?= T::t($kluc) ?></label>
    <input id="<?= $pole ?>" name="<?= $pole ?>" type="color" value="<?= S::e($h[$pole]) ?>">
  </p>
<?php endforeach; ?>
<?php foreach ($volby as $pole => $kluc): ?>
  <p>
    <label for="<?= $pole ?>"><?= T::t($kluc) ?></label>
    <select id="<?= $pole ?>" name="<?= $pole ?>">
<?php foreach (Vzhlad::VOLBY[$pole] as $hodnota => $text): ?>
      <option value="<?= $hodnota ?>"<?= $h[$pole] === $hodnota ? ' selected' : '' ?>><?= T::t($text) ?></option>
<?php endforeach; ?>
    </select>
  </p>
<?php endforeach; ?>
  <fieldset class="farby">
    <legend><?= T::t('vzhlad.pole_povolene') ?></legend>
<?php foreach (array_keys(Vzhlad::PALETA) as $kod): ?>
    <label class="volba"><input type="checkbox" name="povolene[]" value="<?= $kod ?>"<?= in_array($kod, $h['povolene_farby'], true) ? ' checked' : '' ?>> <span class="vzorka vzorka-<?= $kod ?>"><?= T::t(Vzhlad::PALETA_TEXT[$kod]) ?></span></label>
<?php endforeach; ?>
  </fieldset>
  <p class="akcie-formulara">
    <button type="submit"><?= T::t('jadro.tlacidlo.ulozit') ?></button>
    <a class="tlacidlo druhe" href="/HRAME_STOLOVE_HRY/vzhlad/index.php"><?= T::t('jadro.tlacidlo.zrusit') ?></a>
    <button type="submit" name="povodne" value="1" class="druhe" formnovalidate><?= T::t('vzhlad.povodna') ?></button>
  </p>
</form>
<?php endif; ?>
</section>
