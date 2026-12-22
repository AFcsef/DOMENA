<?php
declare(strict_types=1);
// Test nových funkcií nastavenia 2FA (bez DB): tajomstvo, formát, otpauth, záložné kódy, hash.
require __DIR__ . '/../data/HRAME_STOLOVE_HRY/src/zaklad.php';
use Hsh\Pouzivatelia\Dvojfaktor as D;
$ok = 0; $zle = 0;
function t(string $n, bool $v): void { global $ok, $zle; if ($v) { $ok++; } else { $zle++; echo "CHYBA: $n\n"; } }

$t = D::noveTajomstvo();
t('tajomstvo 32 znakov base32', preg_match('/^[A-Z2-7]{32}$/', $t) === 1);
t('tajomstvo je unikatne', $t !== D::noveTajomstvo());
t('base32 spiatocny prevod', D::base32Koduj(D::base32Dekoduj($t)) === $t);
t('RFC4648 test vektor', D::base32Koduj('foobar') === 'MZXW6YTBOI');
$krok = intdiv(time(), 30);
t('vlastny kod prejde', D::najdiKrok($t, D::kod(D::base32Dekoduj($t), $krok)) === $krok);
t('zly kod neprejde', D::najdiKrok($t, '000000') === null || D::kod(D::base32Dekoduj($t), $krok) === '000000');
t('formatovanie po 4', str_replace(' ', '', D::formatuj($t)) === $t && substr_count(D::formatuj($t), ' ') === 7);
$u = D::uri('martin', $t);
t('otpauth tvar', str_starts_with($u, 'otpauth://totp/') && str_contains($u, 'secret=' . $t) && str_contains($u, 'digits=6') && str_contains($u, 'period=30'));
$k = D::zalozneKody(10);
t('10 kodov', count($k) === 10 && count(array_unique($k)) === 10);
t('tvar xxxxx-xxxxx', count(array_filter($k, fn($x) => preg_match('/^[a-z2-7]{5}-[a-z2-7]{5}$/', $x) === 1)) === 10);
$n = D::normalizujZalozny(strtoupper($k[0]) . ' ');
t('normalizacia (velke pismena, medzery, pomlcka)', $n === str_replace('-', '', $k[0]));
t('zly tvar odmietnuty', D::normalizujZalozny('123456') === null && D::normalizujZalozny('abc') === null && D::normalizujZalozny("a'b-c") === null);
$h = D::hashZalozneho($n);
t('hash 64 hex a stabilny', preg_match('/^[0-9a-f]{64}$/', $h) === 1 && $h === D::hashZalozneho($n));
t('rozny kod = rozny hash', $h !== D::hashZalozneho((string)D::normalizujZalozny($k[1])));
t('sifrovanie tam a spat', D::desifruj(D::zasifruj($t)) === $t);
echo "Vysledok: $ok OK, $zle chyb\n";
exit($zle === 0 ? 0 : 1);