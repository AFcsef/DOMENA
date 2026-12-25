<?php
declare(strict_types=1);
use Hsh\Jadro\Texty as T;
use Hsh\StoloveHry\Hra;
/**
 * Ikonka druhu položky (variant 6): krabica, pri rozšírení a doplnku s odznakom puzzle.
 * Pred vložením sa nastaví $typ (stĺpec typ hry).
 * @var int $typ
 */
// iný text bubliny (nadpis rozšírení) platí len pre toto jedno vloženie
$popis = $popisZnacky ?? Hra::TYPY[$typ];
unset($popisZnacky);
?><span class="sh-znacka" title="<?= T::t($popis) ?>" role="img" aria-label="<?= T::t($popis) ?>"><svg viewBox="0 0 40 40" aria-hidden="true" focusable="false"><circle class="pozadie" cx="20" cy="20" r="20"/><g class="krabica" transform="translate(9.5 9.5) scale(.8)"><path d="M3 7.5 12 3l9 4.5v9L12 21l-9-4.5z"/><path d="M3 7.5 12 12l9-4.5M12 12v9"/></g><?php if (\in_array($typ, [2, 4], true)): ?><circle class="odznak" cx="27.5" cy="27.5" r="11"/><g class="puzzle" transform="translate(20.68 20.68) scale(.5683)"><path d="M10 4a2 2 0 1 1 4 0v2h4a1 1 0 0 1 1 1v4h-2a2 2 0 1 0 0 4h2v4a1 1 0 0 1-1 1h-4v-2a2 2 0 1 0-4 0v2H6a1 1 0 0 1-1-1v-4h2a2 2 0 1 0 0-4H5V7a1 1 0 0 1 1-1h4z"/></g><?php endif; ?></svg></span>