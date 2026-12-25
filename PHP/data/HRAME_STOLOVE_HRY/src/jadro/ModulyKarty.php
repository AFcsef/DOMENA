<?php
declare(strict_types=1);

namespace Hsh\Jadro;

use Hsh\Pouzivatelia\Prava;

/** Karty odoberateľných modulov v správe modulov: stav (zapnutý/vypnutý) a nastavenia priamo v karte. */
final class ModulyKarty
{
    /**
     * Modul ponúkne nastavenia do karty cez 'sprava' => ['karta' => [šablóna, procedúra]] v menu.php.
     *
     * @return array{moduly: array, karty: array<string, array{sablona: string, riadky: array}>, rozlozenie: array}
     */
    public static function data(int $id): array
    {
        $moduly = Db::vola('sp_komponenty_moduly', [$id]);
        $zapnute = \array_column(\array_filter($moduly, static fn(array $m): bool => (int)$m['aktivny'] === 1), 'kod');
        $prava = Prava::moje($id);
        $karty = [];
        foreach (\glob(HSH_DATA . '/src/*/menu.php') ?: [] as $subor) {
            $m = require $subor;
            $sprava = $m['sprava'] ?? [];
            if (isset($sprava['karta']) && \in_array($m['kod'], $zapnute, true) && \in_array($sprava['pravo'], $prava, true)) {
                [$sablona, $procedura] = $sprava['karta'];
                $karty[$m['kod']] = ['sablona' => $sablona, 'riadky' => Db::vola($procedura, [$id])];
            }
        }
        // rozloženie hlavnej stránky ukazuje všetky moduly, ale len tomu, kto ho smie meniť
        return ['moduly' => $moduly, 'karty' => $karty, 'rozlozenie' => \in_array('nastavenia.rozlozenie', $prava, true) ? $moduly : []];
    }
}
