<?php
// Vytvori MD\HRAME_STOLOVE_HRY_modul_<kod>.md z aktualnej databazy (len cita). Spustenie: php SQL\metadata_modulov.php
// Jadro = vsetky komponenty so systemovy = 1; kazdy dalsi komponent je samostatny odoberatelny modul.
require __DIR__ . '/testy/spolocne.php';
$koren = dirname(__DIR__);
$komponenty = rows('SELECT id, kod, nazov, popis, verzia, systemovy, aktivny FROM komponenty ORDER BY poradie, kod');
$moduly = [];
foreach ($komponenty as $k) {
    $moduly[(int)$k['systemovy'] === 1 ? 'jadro' : $k['kod']][] = $k;
}
$tab = function (array $riadky): string {
    if ($riadky === []) {
        return "Žiadne.\n";
    }
    $h = array_keys($riadky[0]);
    $s = '| ' . implode(' | ', $h) . " |\n|" . str_repeat('---|', count($h)) . "\n";
    foreach ($riadky as $r) {
        $s .= '| ' . implode(' | ', array_map(fn($v) => str_replace('|', '/', (string)$v), $r)) . " |\n";
    }
    return $s;
};
$mena = fn(array $r): string => $r === [] ? "Žiadne.\n" : '`' . implode('`, `', array_map(fn($x) => array_values($x)[0], $r)) . "`\n";
foreach ($moduly as $kod => $casti) {
    $ids = implode(',', array_map(fn($c) => (int)$c['id'], $casti));
    $md = "# HRAME_STOLOVE_HRY – metadáta modulu `$kod`\nAktualizované: " . date('j. n. Y H:i') . ' (' . gethostname() . "). Vytvorené automaticky z databázy (`SQL\\metadata_modulov.php`), neupravovať ručne.\n\n";
    $md .= ($kod === 'jadro' ? 'Hlavný modul (jadro): nedá sa vypnúť ani odobrať, ostatné moduly na ňom stoja.' : 'Odoberateľný modul, závisí od jadra.') . "\n\n";
    $md .= "## Časti\n" . $tab(array_map(fn($c) => ['kod' => $c['kod'], 'nazov' => $c['nazov'], 'verzia' => $c['verzia'], 'aktivny' => $c['aktivny']], $casti));
    $md .= "\n## Oprávnenia\n" . $tab(rows("SELECT kod, nazov, akcia, vyzaduje_2fa FROM prava WHERE id_komponenty IN ($ids) ORDER BY kod"));
    $md .= "\n## Roly, ktoré modul priniesol\n" . $tab(rows("SELECT kod, nazov, overenie FROM role WHERE id_komponenty IN ($ids) ORDER BY kod"));
    $md .= "\n## Nastavenia\n" . $tab(rows("SELECT kod, hodnota, predvolena, min_hodnota, max_hodnota, jednotka FROM nastavenia WHERE id_komponenty IN ($ids) ORDER BY kod"));
    $md .= "\n## Texty (počet podľa skupiny kľúčov)\n" . $tab(rows("SELECT SUBSTRING_INDEX(kluc,'.',1) AS skupina, COUNT(*) AS pocet FROM texty WHERE id_komponenty IN ($ids) GROUP BY skupina ORDER BY skupina"));
    // tabulky a procedury: jadro = vsetko, co nema predponu niektoreho odoberatelneho modulu
    $ine = array_values(array_diff(array_keys($moduly), ['jadro']));
    $patri = function (string $nazov, bool $rutina) use ($kod, $ine): bool {
        foreach ($ine as $m) {
            if (str_starts_with($nazov, ($rutina ? 'sp_' . $m . '_' : $m . '_')) || ($rutina && str_starts_with($nazov, 'fn_' . $m . '_')) || $nazov === $m) {
                return $kod === $m;
            }
        }
        return $kod === 'jadro';
    };
    $tabulky = array_filter(rows('SELECT TABLE_NAME AS n FROM information_schema.TABLES WHERE TABLE_SCHEMA = DATABASE() ORDER BY n'), fn($r) => $patri($r['n'], false) && $r['n'] !== 'test');
    $rutiny = array_filter(rows('SELECT ROUTINE_NAME AS n FROM information_schema.ROUTINES WHERE ROUTINE_SCHEMA = DATABASE() ORDER BY n'), fn($r) => $patri($r['n'], true));
    $md .= "\n## Tabuľky\n" . $mena(array_values($tabulky));
    $md .= "\n## Procedúry a funkcie\n" . $mena(array_values($rutiny));
    file_put_contents("$koren/MD/HRAME_STOLOVE_HRY_modul_$kod.md", $md);
    echo "modul $kod: " . strlen($md) . " B\n";
}
