<?php
declare(strict_types=1);
// Test Dvojfaktor::najdiKrok (ochrana proti opakovanému kódu): vracia číslo kroku, alebo null.
require __DIR__ . '/../data/HRAME_STOLOVE_HRY/src/pouzivatelia/Dvojfaktor.php';

use Hsh\Pouzivatelia\Dvojfaktor;

$s = 'GEZDGNBVGY3TQOJQGEZDGNBVGY3TQOJQ';
$kluc = Dvojfaktor::base32Dekoduj($s);
$cas = 1111111109;
$krok = intdiv($cas, 30);
$zle = 0;
function kontrola(string $n, bool $v): void { global $zle; echo ($v ? 'OK   ' : 'CHYBA ') . $n . "\n"; if (!$v) { $zle++; } }
kontrola('aktualny krok', Dvojfaktor::najdiKrok($s, Dvojfaktor::kod($kluc, $krok), $cas) === $krok);
kontrola('predosly krok (okno -1)', Dvojfaktor::najdiKrok($s, Dvojfaktor::kod($kluc, $krok - 1), $cas) === $krok - 1);
kontrola('nasledujuci krok (okno +1)', Dvojfaktor::najdiKrok($s, Dvojfaktor::kod($kluc, $krok + 1), $cas) === $krok + 1);
kontrola('mimo okna = null', Dvojfaktor::najdiKrok($s, Dvojfaktor::kod($kluc, $krok + 5), $cas) === null);
kontrola('zly format = null', Dvojfaktor::najdiKrok($s, '12ab56', $cas) === null);
kontrola('over() stale funguje', Dvojfaktor::over($s, Dvojfaktor::kod($kluc, $krok), $cas) === true);
exit($zle === 0 ? 0 : 1);
