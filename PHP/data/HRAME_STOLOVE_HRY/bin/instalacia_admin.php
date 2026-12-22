<?php
declare(strict_types=1);

// Jednorazová inštalácia prvého správcu. LEN z príkazového riadku, nikdy cez web.
// Vstup (JSON) príde cez stdin z instaluj_admina.ps1: {"meno": "...", "email": "...", "heslo": "..."}.
// Heslo sa zahashuje Argon2id a zavolá sa sp_instalacia_prvy_admin (ide len ak v DB ešte nie je žiadny používateľ).
// Skript nič nevypisuje o účte ani o hesle a nič neukladá na disk.

if (PHP_SAPI !== 'cli') {
    http_response_code(404);
    exit;
}

define('HSH_DATA', dirname(__DIR__));
require HSH_DATA . '/src/jadro/Konfiguracia.php';
require HSH_DATA . '/src/pouzivatelia/Heslo.php';

use Hsh\Jadro\Konfiguracia;
use Hsh\Pouzivatelia\Heslo;

function koniec(string $sprava, int $kod): never
{
    fwrite($kod === 0 ? STDOUT : STDERR, $sprava . "\n");
    exit($kod);
}

if (($argv[1] ?? '') === '--subor') {
    // vstup zo súboru D:\.env\spravca.env (riadky MENO=, EMAIL=, HESLO=; bez úvodzoviek). Súbor sa nemení ani nemaže.
    $cesta = 'D:\\.env\\spravca.env';
    if (!is_file($cesta)) {
        koniec('Chyba: subor spravca.env neexistuje.', 2);
    }
    $obsah = (string)file_get_contents($cesta);
    $obsah = ltrim($obsah, "\xEF\xBB\xBF");
    $vstup = [];
    // riadky KLUC=hodnota (MENO/NIK, EMAIL, HESLO) alebo bez kľúča: platný e-mail = e-mail, ostatný riadok = heslo
    foreach (preg_split('/\r\n|\n|\r/', $obsah) ?: [] as $riadok) {
        if ($riadok === '' || $riadok[0] === '#') {
            continue;
        }
        if (str_contains($riadok, '=')) {
            [$k, $v] = explode('=', $riadok, 2);
            $k = strtolower(trim($k));
            $k = in_array($k, ['nik', 'prihlasovacie_meno', 'meno'], true) ? 'meno' : $k;
            $vstup[$k] = $v;
        } elseif (!isset($vstup['email']) && filter_var(trim($riadok), FILTER_VALIDATE_EMAIL) !== false) {
            $vstup['email'] = $riadok;
        } elseif (!isset($vstup['heslo'])) {
            $vstup['heslo'] = $riadok;
        }
    }    unset($obsah);
    if ($vstup === []) {
        koniec('Chyba: subor je prazdny alebo nema ocakavany format (MENO=..., EMAIL=..., HESLO=...).', 2);
    }
    foreach (['meno', 'email', 'heslo'] as $povinny) {
        if (!isset($vstup[$povinny]) || $vstup[$povinny] === '') {
            koniec('Chyba: v subore chyba kluc ' . strtoupper($povinny) . '.', 2);
        }
    }
} else {
    $vstup = json_decode((string)file_get_contents('php://stdin'), true);
}
if (!is_array($vstup)) {
    koniec('Chyba: neplatny vstup.', 2);
}
$meno = is_string($vstup['meno'] ?? null) ? trim($vstup['meno']) : '';
$email = is_string($vstup['email'] ?? null) ? strtolower(trim($vstup['email'])) : '';
$heslo = is_string($vstup['heslo'] ?? null) ? $vstup['heslo'] : '';
unset($vstup);

if (preg_match('/^[A-Za-z0-9._-]{3,50}$/', $meno) !== 1) {
    koniec('Chyba: prihlasovacie meno ma mat 3 az 50 znakov (pismena bez diakritiky, cislice, . _ -).', 2);
}
if (strlen($email) > 190 || filter_var($email, FILTER_VALIDATE_EMAIL) === false) {
    koniec('Chyba: neplatny e-mail.', 2);
}
if (mb_strlen($heslo) < 15 || mb_strlen($heslo) > 200) {
    koniec('Chyba: heslo ma mat 15 az 200 znakov.', 2);
}
if (mb_strtolower($heslo) === mb_strtolower($meno) || mb_strtolower($heslo) === $email) {
    koniec('Chyba: heslo nesmie byt rovnake ako meno alebo e-mail.', 2);
}

$c = Konfiguracia::daj('db');
try {
    $pdo = new PDO(
        sprintf('mysql:host=%s;port=%d;dbname=%s;charset=utf8mb4', $c['host'], (int)$c['port'], $c['nazov']),
        (string)$c['pouzivatel'],
        (string)$c['heslo'],
        [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION, PDO::ATTR_EMULATE_PREPARES => false]
    );
    $hash = Heslo::hashuj($heslo);
    unset($heslo);
    $stmt = $pdo->prepare('CALL sp_instalacia_prvy_admin(?, ?, ?, @id)');
    $stmt->execute([$meno, $email, $hash]);
    $stmt->closeCursor();
    $id = (int)$pdo->query('SELECT @id')->fetchColumn();
} catch (PDOException $e) {
    $sprava = (string)($e->errorInfo[2] ?? '');
    if ($sprava === 'PRISTUP_ZAMIETNUTY') {
        koniec('Chyba: v databaze uz existuje pouzivatel, instalacia sa nespusti.', 3);
    }
    koniec('Chyba databazy: ' . (preg_match('/^[A-Z_]{3,40}$/', $sprava) === 1 ? $sprava : 'nezname'), 3);
}
koniec($id > 0 ? 'Hotovo: prvy spravca bol vytvoreny.' : 'Chyba: spravca sa nevytvoril.', $id > 0 ? 0 : 3);
