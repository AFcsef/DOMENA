<?php
declare(strict_types=1);

namespace Hsh\Jadro;

/** Chybový log mimo verejného priečinka. Bez hesiel, tokenov a osobných údajov. */
final class Zaznam
{
    public static function chyba(\Throwable $e): void
    {
        $priecinok = HSH_DATA . '/logy';
        if (!\is_dir($priecinok)) {
            @\mkdir($priecinok, 0700, true);
        }
        $riadok = \sprintf(
            "%s %s %s:%d\n",
            \gmdate('c'),
            $e::class,
            \basename($e->getFile()),
            $e->getLine()
        );
        @\file_put_contents($priecinok . '/chyby.log', $riadok, FILE_APPEND | LOCK_EX);
    }

    public static function udalost(string $druh): void
    {
        $priecinok = HSH_DATA . '/logy';
        if (!\is_dir($priecinok)) {
            @\mkdir($priecinok, 0700, true);
        }
        @\file_put_contents($priecinok . '/udalosti.log', \gmdate('c') . ' ' . \preg_replace('/[^A-Za-z0-9_.-]/', '_', $druh) . "\n", FILE_APPEND | LOCK_EX);
    }
}
