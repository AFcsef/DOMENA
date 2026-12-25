<?php
declare(strict_types=1);
use Hsh\Jadro\Ikona;
use Hsh\Jadro\Sablona as S;
use Hsh\Jadro\Texty as T;
/** @var array<string,mixed> $d */
// čakajúce veci v hornej ponuke (kľúč 'upozornenia' v menu.php modulu)
foreach ($d['upozornenia'] ?? [] as $u): ?>
<div class="upozornenia u-<?= S::e($u['druh']) ?>">
  <p class="u-nadpis"><?= Ikona::svg($u['ikona']) ?><span><?= T::t($u['nadpis']) ?></span><span class="pocet"><?= (int)$u['spolu'] ?></span></p>
  <ul>
<?php foreach ($u['riadky'] as $r):
    $popis = \array_filter([(string)$r['autor'], \date('j. n.', (int)\strtotime((string)$r['kedy']))]); ?>
    <li><a href="/HRAME_STOLOVE_HRY/<?= $u['cesta'] . (int)$r['id'] ?>"><?= Ikona::svg($u['ikona_riadku']) ?><span><strong><?= S::e($r['nazov']) ?></strong><small><?= S::e(\implode(' · ', $popis)) ?></small></span><span aria-hidden="true">&#8250;</span></a></li>
<?php endforeach; ?>
  </ul>
<?php if ($u['spolu'] > \count($u['riadky'])  || $u['druh'] === 'schvalit'): ?>
  <a class="u-vsetky" href="/HRAME_STOLOVE_HRY/<?= $u['vsetky'] ?>"><?= T::t($u['text_vsetky']) ?> <span aria-hidden="true">&#8250;</span></a>
<?php endif; ?>
</div>
<?php endforeach; ?>