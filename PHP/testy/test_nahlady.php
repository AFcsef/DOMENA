<?php
declare(strict_types=1);
// priehľadné pozadie náhľadov: biele od okrajov zmizne, biele vnútri obsahu ostane, fotka bez bieleho okraja sa nemení
require __DIR__ . '/../data/HRAME_STOLOVE_HRY/src/stolovehry/Subory.php';

if (!\function_exists('imagecreatetruecolor')) {
    echo "PRESKOCENE: chyba rozsirenie gd\n";
    exit(0);
}
$chyby = 0;
$t = static function (string $popis, bool $ok) use (&$chyby): void {
    echo ($ok ? 'OK   : ' : 'CHYBA: ') . $popis . PHP_EOL;
    $chyby += $ok ? 0 : 1;
};
$uprav = new ReflectionMethod(\Hsh\StoloveHry\Subory::class, 'priehladnePozadie');
$priehladny = static fn(GdImage $o, int $x, int $y): bool => (imagecolorat($o, $x, $y) >> 24) > 100;
$obraz = static function (array $pozadie): GdImage {
    $o = imagecreatetruecolor(100, 100);
    imagealphablending($o, false);
    imagefill($o, 0, 0, imagecolorallocate($o, ...$pozadie));
    imagefilledrectangle($o, 20, 20, 79, 79, imagecolorallocate($o, 200, 0, 0));
    imagefilledrectangle($o, 40, 40, 59, 59, imagecolorallocate($o, 255, 255, 255));
    return $o;
};

$o = $obraz([255, 255, 255]);
$uprav->invoke(null, $o);
$t('biele pozadie od okraja je priehladne', $priehladny($o, 0, 0) && $priehladny($o, 10, 50) && $priehladny($o, 99, 99));
$t('obsah ostal', !$priehladny($o, 30, 30));
$t('biele miesto vnutri obsahu ostalo', !$priehladny($o, 50, 50));

$o = $obraz([30, 60, 120]);
$uprav->invoke(null, $o);
$t('tmavy okraj sa nemeni', !$priehladny($o, 0, 0));

exit($chyby === 0 ? 0 : 1);
