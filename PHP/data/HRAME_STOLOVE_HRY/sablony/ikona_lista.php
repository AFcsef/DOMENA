<?php
declare(strict_types=1);
/** Ikonka ľavej lišty a ponuky zo spoločnej sady; volajúci nastaví $ikona (neznáma = modul). */
echo \Hsh\Jadro\Ikona::svg($ikona, 'ikona li-ikona li-' . $ikona) ?: \Hsh\Jadro\Ikona::svg('moduly', 'ikona li-ikona li-moduly');
