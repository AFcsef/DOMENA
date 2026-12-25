<?php
declare(strict_types=1);
/** Ikonka ľavej lišty z pevného zoznamu (schválený návrh); volajúci nastaví $ikona. */
$kreslo = [
    'udaje' => '<rect x="3" y="4" width="18" height="16" rx="3"/><circle cx="9" cy="11" r="2.5"/><path d="M5.5 17c.5-1.8 1.9-2.8 3.5-2.8s3 1 3.5 2.8M15 9.5h3.5M15 13h3.5"/>',
    'zabezpecenie' => '<rect x="4" y="10" width="16" height="11" rx="3"/><path d="M8 10V7a4 4 0 0 1 8 0v3"/><circle cx="12" cy="15.5" r="1.2" fill="currentColor" stroke="none"/>',
    'vzhlad_moj' => '<path d="M12 3a9 9 0 1 0 0 18c1.3 0 2-.9 2-1.8 0-1.6-1.2-1.7-1.2-2.9 0-1 .8-1.6 1.8-1.6H17a4 4 0 0 0 4-4C21 6.5 17 3 12 3z"/><circle cx="7.5" cy="11.5" r="1" fill="currentColor" stroke="none"/><circle cx="10" cy="7.5" r="1" fill="currentColor" stroke="none"/><circle cx="14.5" cy="7.5" r="1" fill="currentColor" stroke="none"/>',
    'opravnenia' => '<path d="M12 3 4.5 6v5.5c0 4.5 3 8 7.5 9.5 4.5-1.5 7.5-5 7.5-9.5V6z"/><path d="m8.8 12 2.4 2.4 4-4.8"/>',
    'pouzivatelia' => '<circle cx="9" cy="8" r="3.5"/><path d="M2.5 20c0-3.6 2.9-6 6.5-6s6.5 2.4 6.5 6"/><path d="M16 4.6a3.5 3.5 0 0 1 0 6.8M18 14.4c2.1.7 3.5 2.6 3.5 5.6"/>',
    'pozvanky' => '<rect x="3" y="5" width="18" height="14" rx="3"/><path d="m4 7.5 8 6 8-6"/>',
    'roly' => '<rect x="3" y="4" width="18" height="16" rx="3"/><path d="M3 9h18"/><path d="M8 14.5h2.5M8 17h5"/><circle cx="17" cy="15.5" r="1.8"/>',
    'moduly' => '<rect x="3" y="3" width="8" height="8" rx="2"/><rect x="13" y="3" width="8" height="8" rx="2"/><rect x="3" y="13" width="8" height="8" rx="2"/><path d="M17 13v8M13 17h8"/>',
    'texty' => '<path d="M4 5.5A2.5 2.5 0 0 1 6.5 3h11A2.5 2.5 0 0 1 20 5.5v8a2.5 2.5 0 0 1-2.5 2.5H11l-4.5 4v-4A2.5 2.5 0 0 1 4 13.5z"/><path d="M8 8h8M8 11.5h5"/>',
    'vzhlad' => '<rect x="3" y="4" width="18" height="16" rx="3"/><path d="M3 9h18M9 9v11"/>',
    'nastavenia_hier' => '<rect x="3" y="3" width="13" height="13" rx="3.5"/><circle cx="7.5" cy="7.5" r="1" fill="currentColor" stroke="none"/><circle cx="11.5" cy="11.5" r="1" fill="currentColor" stroke="none"/><circle cx="18.5" cy="17.5" r="3"/><path d="M18.5 12.5v1M18.5 21.5v1M13.5 17.5h1M22.5 17.5h1"/>',
    'zbalit' => '<path d="m11 7-5 5 5 5M18 7l-5 5 5 5"/>',
    'rozbalit' => '<path d="m13 7 5 5-5 5M6 7l5 5-5 5"/>',
];
?><svg class="li-ikona li-<?= \htmlspecialchars($ikona, ENT_QUOTES) ?>" viewBox="0 0 24 24" width="22" height="22" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true" focusable="false"><?= $kreslo[$ikona] ?? $kreslo['moduly'] ?></svg>