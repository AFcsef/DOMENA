<?php
declare(strict_types=1);

namespace Hsh\Jadro;

/** Zloženie stránky modulu podľa nastavenia zobrazenia: záložky a moduly zobrazené na tej istej stránke. */
final class ModulyStranka
{
    /**
     * @param list<array<string,mixed>> $menu moduly, ktoré používateľ vidí (src/<modul>/menu.php)
     * @param string $skript cesta práve zobrazenej stránky
     * @return array{zalozky: list<array>, pred: list<array>, za: list<array>}
     */
    public static function zloz(array $menu, string $skript, ?int $id): array
    {
        $vysledok = ['zalozky' => [], 'pred' => [], 'za' => []];
        $podlaKodu = \array_column($menu, null, 'kod');
        // modul, na ktorého stránke práve sme (podľa priečinka jeho domovskej adresy)
        $tu = null;
        foreach ($podlaKodu as $kod => $m) {
            if (\str_contains($skript, '/HRAME_STOLOVE_HRY/' . \dirname((string)$m['cesta']) . '/')) {
                $tu = $kod;
            }
        }
        if ($tu === null) {
            return $vysledok;
        }
        $naHlavnej = \str_ends_with($skript, '/' . $podlaKodu[$tu]['cesta']);
        foreach (Db::vola('sp_komponenty_zalozky') as $r) {
            $m = $podlaKodu[$r['kod']] ?? null;
            if ($m === null) {
                continue;
            }
            if ($r['zobrazenie'] === 'zalozka') {
                $vysledok['zalozky'][] = ['kod' => $r['kod'], 'nazov' => $r['nazov'], 'cesta' => $m['cesta'], 'aktivna' => $r['kod'] === $tu];
            } elseif ($naHlavnej && $r['hostitel'] === $tu && isset($m['blok'])) {
                // modul ponúkne svoj blok cez 'blok' => [šablóna, procedúra]; súčasť sa radí pred obsah
                [$sablona, $procedura] = $m['blok'];
                $vysledok[$r['zobrazenie'] === 'za' ? 'za' : 'pred'][] = ['sablona' => $sablona, 'riadky' => Db::vola($procedura, [$id])];
            }
        }
        return $vysledok;
    }
}
