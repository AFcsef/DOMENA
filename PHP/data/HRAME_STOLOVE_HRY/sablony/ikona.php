<?php
declare(strict_types=1);
/** Malá ikonka z pevného zoznamu; volajúci nastaví $ikona ('osoba' alebo 'stit'). */
$ikonyCesty = [
    'osoba' => 'M12 12a4 4 0 1 0 0-8 4 4 0 0 0 0 8zM5 20c0-3.9 3.1-6 7-6s7 2.1 7 6',
    'stit' => 'M12 3l7 3v5.5c0 4.6-3 7.8-7 9.5-4-1.7-7-4.9-7-9.5V6zM9 11.8l2.2 2.2L15 10.2',
];
?><svg class="ikona" viewBox="0 0 24 24" aria-hidden="true" focusable="false"><path d="<?= $ikonyCesty[$ikona] ?? '' ?>"/></svg>