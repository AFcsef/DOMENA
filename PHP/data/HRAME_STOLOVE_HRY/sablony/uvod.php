<?php
declare(strict_types=1);
use Hsh\Jadro\Sablona as S;
/** @var array<string,mixed> $d */
?>
<h1>Vitajte</h1>
<p>Ste prihlásený. Toto je úvodná stránka internej vývojovej verzie.</p>
<p class="drobne">
<?php if ($d['predchadzajuce_prihlasenie'] !== null): ?>
  Naposledy ste sa prihlásili: <strong><?= S::e($d['predchadzajuce_prihlasenie']) ?></strong> (čas servera). Ak to nebolo vaše prihlásenie, ihneď zmeňte heslo a upovedomte správcu.
<?php else: ?>
  Toto je vaše prvé prihlásenie.
<?php endif; ?>
</p>
<?php if (empty($d['dvojfaktor_zapnuty'])): ?>
<p class="upozornenie" role="status">Váš účet zatiaľ nemá zapnuté dvojfaktorové overenie. <a href="/HRAME_STOLOVE_HRY/nastavenie_2fa.php">Zapnúť dvojfaktorové overenie</a></p>
<?php endif; ?>
<?php if (!empty($d['prava'])): ?>
<h2>Vaše oprávnenia</h2>
<ul>
<?php foreach ($d['prava'] as $pravo): ?>
  <li><?= S::e($pravo) ?></li>
<?php endforeach; ?>
</ul>
<?php endif; ?>