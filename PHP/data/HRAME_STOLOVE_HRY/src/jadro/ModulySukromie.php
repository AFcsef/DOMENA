<?php
declare(strict_types=1);

namespace Hsh\Jadro;

use Hsh\Pouzivatelia\Prava;

/** Prepínače súkromia v profile. Modul ich ponúkne cez 'sukromie' => [pravo, citaj, uloz, nadpis, text, popis] v menu.php. */
final class ModulySukromie
{
    /** @return array<string, array<string, mixed>> len zapnuté moduly, na ktoré má prihlásený právo */
    public static function zoznam(int $id): array
    {
        $zapnute = \array_column(\array_filter(Db::vola('sp_komponenty_aktivne', []), static fn(array $m): bool => !isset($m['aktivny']) || (int)$m['aktivny'] === 1), 'kod');
        $prava = Prava::moje($id);
        $vysledok = [];
        foreach (\glob(HSH_DATA . '/src/*/menu.php') ?: [] as $subor) {
            $m = require $subor;
            if (isset($m['sukromie']) && \in_array($m['kod'], $zapnute, true) && \in_array($m['sukromie']['pravo'], $prava, true)) {
                $vysledok[$m['kod']] = $m['sukromie'];
            }
        }
        return $vysledok;
    }
}