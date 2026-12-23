<?php
declare(strict_types=1);

namespace Hsh\Jadro;

/** Vykresľovanie šablón. Všetok výstup sa escapuje cez Sablona::e(). */
final class Sablona
{
    public static function e(string|int|float|null $hodnota): string
    {
        return \htmlspecialchars((string)($hodnota ?? ''), ENT_QUOTES | ENT_SUBSTITUTE, 'UTF-8');
    }

    /** @param array<string,mixed> $d */
    public static function vykresli(string $nazov, array $d = [], int $stav = 200): void
    {
        if (\preg_match('/^[a-z0-9_]+$/', $nazov) !== 1) {
            throw new \InvalidArgumentException('Neplatny nazov sablony');
        }
        \http_response_code($stav);
        $d['prihlaseny'] = Relacia::id() !== null;
        if ($d['prihlaseny']) {
            try {
                $prava = \Hsh\Pouzivatelia\Prava::moje((int)Relacia::id());
                $d['len_2fa'] = \Hsh\Pouzivatelia\StavOverenia::zablokovany((int)Relacia::id());
            } catch (\Throwable) {
                $prava = [];
            }
            $d['moze_zobrazit'] = \in_array('pouzivatelia.zobrazit', $prava, true);
            $d['moze_nastavenia'] = \in_array('nastavenia.zobrazit', $prava, true);
            $d['moze_pozyvat'] = \array_intersect(['pouzivatelia.pozyvat', 'pouzivatelia.spravovat'], $prava) !== [];
        }
        $d['csrf_pole'] = \session_status() === PHP_SESSION_ACTIVE ? Csrf::pole() : '';
        \ob_start();
        require HSH_DATA . '/sablony/' . $nazov . '.php';
        $obsah = (string)\ob_get_clean();
        require HSH_DATA . '/sablony/zaklad.php';
    }

    public static function presmeruj(string $cesta): never
    {
        // len interné cesty
        if (\preg_match('#^/HRAME_STOLOVE_HRY/[A-Za-z0-9_./-]*(\?id=[0-9]{1,10})?$#', $cesta) !== 1) {
            $cesta = '/HRAME_STOLOVE_HRY/index.php';
        }
        \header('Location: ' . $cesta, true, 303);
        exit;
    }
}
