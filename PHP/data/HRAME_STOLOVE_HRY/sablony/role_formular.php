<?php
declare(strict_types=1);
use Hsh\Jadro\Riadok as R;
use Hsh\Jadro\Sablona as S;
use Hsh\Jadro\Texty as T;
/** @var array<string,mixed> $d */
$nova = $d['rola'] === null;
$r = $d['rola'] ?? [];
$akcia = '/HRAME_STOLOVE_HRY/pouzivatelia/rola.php' . ($nova ? '' : '?id=' . (int)$r['id']);
?>
<h1><?= T::t($nova ? 'role.formular_nova' : 'role.formular_uprava') ?></h1>
<?= \Hsh\Jadro\Sablona::spat('/HRAME_STOLOVE_HRY/pouzivatelia/role.php', 'jadro.spat.roly') ?>
<?php if (!empty($d['hlaska'])): ?>
<p class="hlaska" role="status"><?= S::e($d['hlaska']) ?></p>
<?php endif; ?>
<?php if (!empty($d['chyba'])): ?>
<p class="chyba" role="alert"><?= S::e($d['chyba']) ?></p>
<?php endif; ?>
<?php if ($nova): ?>
<section class="blok">
<form method="post" action="<?= S::e($akcia) ?>" autocomplete="off">
  <?= $d['csrf_pole'] ?>
  <input type="hidden" name="akcia" value="uloz">
  <div class="pole">
    <label for="kod"><?= T::t('role.kod') ?></label>
    <input id="kod" name="kod" type="text" maxlength="40" required pattern="[a-z][a-z0-9_]{2,39}" value="<?= S::e($d['hodnoty']['kod'] ?? '') ?>" autocapitalize="none" spellcheck="false">
    <details class="bublina"><summary data-vysvetlenie="<?= T::t('jadro.bublina.napoveda') ?>" title="<?= T::t('jadro.napoveda') ?>" aria-label="<?= T::t('jadro.napoveda') ?>">?</summary><p><?= T::t('role.kod_napoveda') ?></p></details>
  </div>
  <p>
    <label for="nazov"><?= T::t('role.nazov') ?></label>
    <input id="nazov" name="nazov" type="text" maxlength="80" required value="<?= S::e($d['hodnoty']['nazov'] ?? '') ?>">
  </p>
  <p>
    <label for="popis"><?= T::t('role.popis') ?></label>
    <textarea id="popis" name="popis" rows="2" maxlength="255" data-jeden-riadok><?= S::e($d['hodnoty']['popis'] ?? '') ?></textarea>
  </p>
  <p>
    <button type="submit"><?= \Hsh\Jadro\Ikona::svg('ulozit') ?><?= T::t('jadro.tlacidlo.ulozit') ?></button>
    <a href="/HRAME_STOLOVE_HRY/pouzivatelia/role.php"><?= \Hsh\Jadro\Ikona::svg('zrusit') ?><?= T::t('jadro.tlacidlo.zrusit') ?></a>
  </p>
</form>
</section>
<?php else:
    $moze = !empty($d['moze_spravovat']);
    $zaciatok = static fn(string $co): string => '<form method="post" action="' . S::e($akcia) . '" autocomplete="off">' . $d['csrf_pole']
        . '<input type="hidden" name="akcia" value="' . $co . '"><input type="hidden" name="verzia" value="' . (int)$r['verzia'] . '">';
    $overenia = ['ziadne' => 'role.overenie_ziadne', 'aplikacia' => 'role.overenie_aplikacia'];
?>
<section class="blok">
<div class="riadky">
  <div class="riadok">
    <div class="riadok-nazov"><?= \Hsh\Jadro\Ikona::svg('systemova') ?><?= T::t('role.kod') ?></div>
    <div class="riadok-hodnota"><code><?= S::e($r['kod']) ?></code></div>
  </div>
<?php foreach (['nazov' => ['role.nazov', 'uloz', 80], 'popis' => ['role.popis', 'uloz_popis', 255]] as $pole => [$kluc, $otvor, $dlzka]): $iny = $pole === 'nazov' ? 'popis' : 'nazov'; ?>
  <div class="riadok">
    <div class="riadok-nazov"><?= \Hsh\Jadro\Ikona::svg($pole === 'nazov' ? 'pismo' : 'popis_hry') ?><?= T::t($kluc) ?></div>
    <div class="riadok-hodnota"><?= S::e($r[$pole]) ?></div>
    <?= R::ceruzka(T::t($kluc), $moze, $d['otvorene'] === $otvor) ?>
<?php if ($moze): ?>
      <?= $zaciatok('uloz') ?>
        <input type="hidden" name="pole" value="<?= $pole ?>">
        <input type="hidden" name="<?= $iny ?>" value="<?= S::e($r[$iny]) ?>">
<?php if ($pole === 'popis'): ?>
        <textarea name="popis" rows="2" maxlength="<?= $dlzka ?>" data-jeden-riadok aria-label="<?= T::t($kluc) ?>"><?= S::e($d['otvorene'] === $otvor ? $d['hodnoty'][$pole] : $r[$pole]) ?></textarea>
<?php else: ?>
        <input name="nazov" type="text" maxlength="<?= $dlzka ?>" required value="<?= S::e($d['otvorene'] === $otvor ? $d['hodnoty'][$pole] : $r[$pole]) ?>" aria-label="<?= T::t($kluc) ?>">
<?php endif; ?>
        <?= R::tlacidla($akcia) ?>
      </form>
    <?= R::koniec() ?>
<?php endif; ?>
  </div>
<?php endforeach; ?>
  <div class="riadok">
    <div class="riadok-nazov"><?= \Hsh\Jadro\Ikona::svg('dvojfaktor') ?><?= T::t('role.overenie') ?></div>
    <div class="riadok-hodnota"><?= T::t($overenia[$r['overenie']] ?? 'role.overenie_ziadne') ?></div>
<?php $mozeOverenie = $moze && $r['kod'] !== 'admin'; ?>
    <?= R::ceruzka(T::t('role.overenie'), $mozeOverenie, $d['otvorene'] === 'overenie') ?>
<?php if ($mozeOverenie): ?>
      <?= $zaciatok('overenie') ?>
        <select name="overenie" aria-label="<?= T::t('role.overenie') ?>">
<?php foreach ($overenia as $o => $kluc): ?>
          <option value="<?= $o ?>"<?= $r['overenie'] === $o ? ' selected' : '' ?>><?= T::t($kluc) ?></option>
<?php endforeach; ?>
        </select>
        <input name="kod2fa" type="text" inputmode="numeric" maxlength="7" autocomplete="one-time-code" placeholder="<?= T::t('nastavenie_2fa.pole_kod') ?>" aria-label="<?= T::t('nastavenie_2fa.pole_kod') ?>">
        <?= R::tlacidla($akcia) ?>
      </form>
    <?= R::koniec() ?>
<?php endif; ?>
  </div>
</div>
</section>
<?php if ($d['prava_roly'] !== null): ?>
<h2><?= T::t('matica.nadpis', ['rola' => $r['nazov']]) ?></h2>
<p><a href="/HRAME_STOLOVE_HRY/pouzivatelia/rola_prava.php?id=<?= (int)$r['id'] ?>"><?= T::t('role.prava_odkaz') ?></a></p>
<?php if ($d['prava_roly'] === []): ?>
<p><?= T::t('detail.ziadne_opravnenia') ?></p>
<?php else:
    (static function (array $d): void { require __DIR__ . '/opravnenia.php'; })(['prava_rady' => $d['prava_roly'], 'role_nazvy' => '', 'cudzie' => true]);
endif; ?>
<?php endif; ?>
<?php if ($moze && $r['kod'] !== 'admin'): ?>
<section class="blok">
<form method="post" action="<?= S::e($akcia) ?>" autocomplete="off">
  <?= $d['csrf_pole'] ?>
  <input type="hidden" name="verzia" value="<?= (int)$r['verzia'] ?>">
  <div class="pole">
    <label for="kod2fa"><?= T::t('nastavenie_2fa.pole_kod') ?></label>
    <input id="kod2fa" name="kod2fa" type="text" inputmode="numeric" maxlength="7" autocomplete="one-time-code">
    <details class="bublina"><summary data-vysvetlenie="<?= T::t('jadro.bublina.napoveda') ?>" title="<?= T::t('jadro.napoveda') ?>" aria-label="<?= T::t('jadro.napoveda') ?>">?</summary><p><?= T::t('matica.2fa_napoveda') ?></p></details>
  </div>
  <?php if ((int)$r['aktivna'] === 1): ?>
  <p><button type="submit" name="akcia" value="deaktivuj"><?= \Hsh\Jadro\Ikona::svg('nevyzaduje') ?><?= T::t('role.deaktivovat') ?></button></p>
  <?php else: ?>
  <p><button type="submit" name="akcia" value="aktivuj"><?= \Hsh\Jadro\Ikona::svg('aktivna') ?><?= T::t('role.aktivovat') ?></button></p>
  <?php endif; ?>
  <?php if ((int)$r['systemova'] !== 1 && (int)$r['pocet_pouzivatelov'] === 0): ?>
  <p><?= T::t('role.potvrdenie_zmazania', ['rola' => $r['nazov']]) ?></p>
  <p><button type="submit" name="akcia" value="zmaz"><?= \Hsh\Jadro\Ikona::svg('kos') ?><?= T::t('jadro.akcia.zmazat') ?></button></p>
  <?php endif; ?>
</form>
</section>
<?php endif; ?>
<?php endif; ?>
