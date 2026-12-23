<?php
// Stranky Spravy modulov: vykreslenie sablon s udajmi z databazy (len cita). Kontroluje texty, polia a escapovanie.
declare(strict_types=1);

$koren = dirname(__DIR__);
putenv('HRAME_KONFIGURACIA=' . $koren . '/conf/HRAME_STOLOVE_HRY/konfiguracia.lokalna_db.php');
define('HSH_DATA', $koren . '/data/HRAME_STOLOVE_HRY');
spl_autoload_register(static function (string $trieda): void {
    $casti = explode('\\', $trieda);
    array_shift($casti);
    $nazov = array_pop($casti);
    $cesta = HSH_DATA . '/src/' . ($casti === [] ? '' : strtolower(implode('/', $casti)) . '/') . $nazov . '.php';
    if (is_file($cesta)) {
        require $cesta;
    }
});
require __DIR__ . '/../../SQL/testy/spolocne.php';

use Hsh\Jadro\Db;
use Hsh\Jadro\DbChyba;
use Hsh\Jadro\Sablona;

$vykresli = static function (string $nazov, array $d): string {
    ob_start();
    Sablona::vykresli($nazov, $d);
    return (string)ob_get_clean();
};
$spravca = (int)z("SELECT ur.id_pouzivatelia FROM pouzivatelia_role ur JOIN role r ON r.id = ur.id_role AND r.kod = 'admin' ORDER BY ur.id_pouzivatelia LIMIT 1");
$nastavenia = Db::vola('sp_nastavenia_zoznam', [$spravca]);
t('spravca dostane vsetky nastavenia', count($nastavenia) === (int)z('SELECT COUNT(*) FROM nastavenia'));
$odmietnute = false;
try {
    Db::vola('sp_nastavenia_zoznam', [0]);
} catch (DbChyba $e) {
    $odmietnute = $e->kod() === 'PRISTUP_ZAMIETNUTY';
}
t('bez prava je zoznam odmietnuty', $odmietnute);

$zoznam = $vykresli('moduly', ['nadpis' => 'x', 'nastavenia' => $nastavenia, 'hlaska' => null, 'moze_menit' => true]);
t('zoznam: nadpisy z textov', str_contains($zoznam, '<h1>Správa modulov</h1>') && str_contains($zoznam, '<h2>Hlavný modul</h2>') && str_contains($zoznam, '>Nastavenie</th>'));
t('zoznam: odkaz na upravu pri kazdom nastaveni', substr_count($zoznam, 'moduly/nastavenie.php?id=') === count($nastavenia));
t('zoznam: ziadny prazdny nadpis stlpca s textom', !str_contains($zoznam, 'data-label=""'));
t('zoznam bez prava menit: ziadne tlacidla', !str_contains($vykresli('moduly', ['nadpis' => 'x', 'nastavenia' => $nastavenia, 'hlaska' => null, 'moze_menit' => false]), 'nastavenie.php?id='));

foreach ($nastavenia as $n) {
    $s = $vykresli('nastavenie', ['nadpis' => 'x', 'nastavenie' => $n, 'chyba' => null]);
    $anoNie = $n['jednotka'] === 'áno/nie';
    t("uprava {$n['kod']}: pole, verzia, kod 2FA", str_contains($s, 'name="hodnota"') && str_contains($s, 'name="verzia"') && str_contains($s, 'name="kod2fa"') === ((int)$n['citlive'] === 1)
        && ($anoNie ? str_contains($s, '<select') : str_contains($s, 'Povolený rozsah je ' . $n['min_hodnota'] . ' až ' . $n['max_hodnota'])));
}
$zly = ['nazov' => '<script>a</script>', 'popis' => '"><b>'] + $nastavenia[0];
$s = $vykresli('nastavenie', ['nadpis' => 'x', 'nastavenie' => $zly, 'chyba' => '<i>']);
t('udaje z databazy su escapovane', !str_contains($s, '<script>') && !str_contains($s, '<b>') && !str_contains($s, '<i>'));
use Hsh\Jadro\Jednotka;

t('sklonovanie: 1 / 2 az 4 / 0 a 5+', Jednotka::tvar(1, 'dni') === 'deň' && Jednotka::tvar(4, 'dni') === 'dni' && Jednotka::tvar(5, 'dni') === 'dní' && Jednotka::tvar(0, 'hodiny') === 'hodín');
t('sklonovanie: vsetky skupiny', Jednotka::tvar(15, 'minúty') === 'minút' && Jednotka::tvar(20, 'pokusy') === 'pokusov' && Jednotka::tvar(15, 'znaky') === 'znakov' && Jednotka::tvar(24, 'hodiny') === 'hodín' && Jednotka::tvar(2, 'minúty') === 'minúty');
t('neznama jednotka a skratka ostavaju', Jednotka::tvar(5, 'ks') === 'ks' && Jednotka::tvar(5, 'xy') === 'xy');
t('zoznam pouziva spravne tvary', !preg_match('/>(1[0-9]|[5-9]|[2-9][0-9]) (minúty|pokusy|znaky|hodiny|dni)</u', $zoznam));
file_put_contents(sys_get_temp_dir() . '/hsh_moduly.html', $zoznam);
echo "Vysledok: $ok OK, $zle chyb\n";
exit($zle > 0 ? 1 : 0);
