<?php
declare(strict_types=1);

require __DIR__ . '/../../../data/HRAME_STOLOVE_HRY/src/zaklad.php';

use Hsh\Jadro\Csrf;
use Hsh\Jadro\Db;
use Hsh\Jadro\DbChyba;
use Hsh\Jadro\Hlaska;
use Hsh\Jadro\Relacia;
use Hsh\Jadro\Sablona;
use Hsh\Jadro\Texty;
use Hsh\Pouzivatelia\Cerstve2fa;
use Hsh\Pouzivatelia\Prava;

$id = Relacia::vyzadujPrihlasenie();
$get = static fn(string $k): string => \is_string($_GET[$k] ?? null) ? \trim($_GET[$k]) : '';
$post = static fn(string $k): string => \is_string($_POST[$k] ?? null) ? $_POST[$k] : '';

// filter zo zoznamu povolených hodnôt; všetko ostatné sa zahodí
$filter = [
    'k' => \preg_match('/^[a-z_]{1,40}$/', $get('k')) === 1 ? $get('k') : '',
    't' => \in_array($get('t'), ['text', 'hlaska', 'chyba', 'bublina', 'email'], true) ? $get('t') : '',
    'q' => \mb_substr($get('q'), 0, 100),
    'z' => $get('z') === '1' ? '1' : '',
];
$strana = \preg_match('/^[1-9][0-9]{0,3}$/', $get('s')) === 1 ? (int)$get('s') : 1;
$adresa = '/HRAME_STOLOVE_HRY/texty/index.php';
$dotaz = \http_build_query(\array_filter($filter, static fn(string $v): bool => $v !== '') + ($strana > 1 ? ['s' => $strana] : []));
$spat = $adresa . ($dotaz !== '' ? '?' . $dotaz : '');

$naStranu = \Hsh\Jadro\Strankovanie::naStranu($id);
$zaklad = \http_build_query(\array_filter($filter, static fn(string $v): bool => $v !== ''));
\Hsh\Jadro\Strankovanie::spracuj($id, $adresa . ($zaklad !== '' ? '?' . $zaklad : ''));

$chyba = null;
$stav = 200;
$otvorene = 0;
$zadane = null;
if (($_SERVER['REQUEST_METHOD'] ?? '') === 'POST') {
    $otvorene = \preg_match('/^[0-9]{1,10}$/', $post('id')) === 1 ? (int)$post('id') : 0;
    $verzia = \preg_match('/^[0-9]{1,10}$/', $post('verzia')) === 1 ? (int)$post('verzia') : 0;
    $zadane = \trim(\str_replace("\r\n", "\n", $post('hodnota')));
    if ($post('jeden') === '1') { // jednoriadkový text v roztiahnuteľnom poli: konce riadkov sa zmenia na medzery
        $zadane = (string)\preg_replace('/[ \t]*\n\s*/', ' ', $zadane);
    }
    if (!Csrf::over()) {
        $chyba = Texty::text('jadro.chyba.csrf');
        $stav = 400;
    } else {
        try {
            // právo, dĺžku, znaky, premenné, súbeh aj čerstvý kód 2FA pri e-mailoch overuje databáza
            $krok = Cerstve2fa::krok($id, \trim($post('kod2fa')));
            if ($post('akcia') === 'obnov') {
                Db::zmena('sp_texty_obnov_predvoleny', [$id, $otvorene, $verzia, $krok]);
            } else {
                Db::zmena('sp_texty_uloz', [$id, $otvorene, $zadane, $verzia, $krok]);
            }
            Hlaska::nastav('role.ulozene');
            Sablona::presmeruj($spat);
        } catch (DbChyba $e) {
            $chyba = Texty::text(match ($e->kod()) {
                'PRISTUP_ZAMIETNUTY' => 'jadro.chyba.bez_opravnenia_sprava',
                'NEPLATNA_HODNOTA', 'TEXT_NEEXISTUJE' => 'sprava_textov.chyba_neplatne',
                'KONFLIKT_ZMENY' => 'sprava_textov.chyba_konflikt',
                'DVOJFAKTOR_POTREBNY' => 'role.chyba_2fa_potrebne',
                'OVERENIE_2FA' => 'nastavenie_2fa.chyba_kod',
                default => 'jadro.chyba.server_sprava',
            });
            if ($e->kod() === 'KONFLIKT_ZMENY') {
                $zadane = null;
            }
        }
    }
}

try {
    $pocty = Db::vola('sp_texty_pocty', [$id]);
    $texty = Db::vola('sp_texty_zoznam', [
        $id,
        $filter['k'] !== '' ? $filter['k'] : null,
        $filter['t'] !== '' ? $filter['t'] : null,
        $filter['q'] !== '' ? $filter['q'] : null,
        $filter['z'] === '1' ? 1 : 0,
        $strana,
        $naStranu,
    ]);
} catch (DbChyba) {
    Sablona::vykresli('chyba', ['nadpis' => Texty::text('jadro.chyba.bez_opravnenia_nadpis'), 'sprava' => Texty::text('jadro.chyba.bez_opravnenia_sprava')], 403);
    exit;
}
if ($texty === [] && $strana > 1) {
    Sablona::presmeruj($adresa . ($zaklad !== '' ? '?' . $zaklad : ''));
}
$prava = Prava::moje($id);
Sablona::vykresli('texty', [
    'nadpis' => Texty::text('jadro.menu.texty'),
    'texty' => $texty,
    'pocty' => $pocty,
    'filter' => $filter,
    'strana' => $strana,
    'str' => ['celkom' => (int)($texty[0]['celkom'] ?? 0), 'strana' => $strana, 'na_stranu' => $naStranu, 'adresa' => $adresa, 'filter' => $filter, 'param' => 's'],
    'adresa' => $adresa,
    'spat' => $spat,
    'moze_upravit' => \in_array('texty.upravit', $prava, true),
    'moze_email' => \in_array('texty.upravit_email', $prava, true),
    'otvorene' => $chyba !== null ? $otvorene : 0,
    'zadane' => $zadane,
    'chyba' => $chyba,
    'hlaska' => $chyba === null ? Hlaska::vezmi() : null,
], $stav);
