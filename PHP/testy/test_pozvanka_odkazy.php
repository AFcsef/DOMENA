<?php
declare(strict_types=1);

// Vlastný text pozvánky: odkazy a adresy sa odmietnu, bežný slovenský text prejde. Bez databázy.
require __DIR__ . '/../data/HRAME_STOLOVE_HRY/src/pouzivatelia/Pozvanky.php';

use Hsh\Pouzivatelia\Pozvanky;

$zakazane = [
    'http://example.com', 'HTTPS://EXAMPLE.COM/a', 'hxxp://zly.test', 'ftp://server', 'pozri www.example.sk', 'WWW. nieco',
    'example.com', 'Klikni na zly-web.sk/prihlasenie', 'bit.ly/abc', 'napíš na janko@example.sk', 'mailto:janko',
    'javascript:alert(1)', 'data:text/html,x', 'tel:+421900000000', 'http:zly', 'http://192.168.1.1', 'na 10.0.0.1/admin',
    'xn--e1afmkfd.xn--p1ai', 'domena.рф', 'example。com', 'example．com', 'example․com', 'čučoriedka.sk', '<a href=//zly.sk>',
];
$dovolene = [
    "Ahoj Janko,\n\npozývame vás na web Hráme stolové hry.", 'Hráme o 18.30 v piatok 24.12.2026.', 'Pravidlá na str. 5, t. j. nabudúce.',
    'Cena je 3,50 €. Prídeš?', 'Kontakt: tel: 0900 123 456', 'Vyhrali sme 3:1. Super!', 'Verzia 2.0 hry.', 'atď. a pod.', '{odkaz} a <b>x</b>',
];
$ok = 0;
$chyb = 0;
foreach ([[$zakazane, true], [$dovolene, false]] as [$vzorky, $caka]) {
    foreach ($vzorky as $text) {
        if (Pozvanky::obsahujeOdkaz($text) === $caka) {
            $ok++;
        } else {
            $chyb++;
            echo 'CHYBA ', $caka ? 'preslo: ' : 'odmietnute: ', \str_replace("\n", ' ', $text), "\n";
        }
    }
}
echo "Vysledok: $ok OK, $chyb chyb\n";
exit($chyb === 0 ? 0 : 1);
