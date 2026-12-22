<?php
declare(strict_types=1);
define('HSH_DATA', 'D:/CLAUDE/DOMENA/HRAME_STOLOVE_HRY/PHP/data/HRAME_STOLOVE_HRY');
require HSH_DATA . '/src/jadro/Konfiguracia.php';
require HSH_DATA . '/src/pouzivatelia/Dvojfaktor.php';
use Hsh\Pouzivatelia\Dvojfaktor as D;
putenv('HRAME_KONFIGURACIA=D:/CLAUDE/DOMENA/HRAME_STOLOVE_HRY/PHP/conf/HRAME_STOLOVE_HRY/konfiguracia.php');
$s = 'GEZDGNBVGY3TQOJQGEZDGNBVGY3TQOJQ';
$v = [[59,'287082'],[1111111109,'081804'],[1111111111,'050471'],[1234567890,'005924'],[2000000000,'279037']];
foreach ($v as [$t,$k]) echo (D::over($s,$k,$t) ? 'OK  ' : 'CHYBA') . " TOTP RFC6238 t=$t\n";
echo (!D::over($s,'000000',59) ? 'OK  ' : 'CHYBA') . " zly kod odmietnuty\n";
echo (!D::over($s,'28708',59) && !D::over($s,'abcdef',59) ? 'OK  ' : 'CHYBA') . " zly format odmietnuty\n";
echo (!D::over($s,'287082',59+120) ? 'OK  ' : 'CHYBA') . " kod mimo okna odmietnuty\n";
$z = D::zasifruj('TAJOMSTVO'); echo (D::desifruj($z) === 'TAJOMSTVO' && D::desifruj('xxx') === null && D::desifruj(substr($z,0,-4).'AAAA') === null ? 'OK  ' : 'CHYBA') . " sifrovanie tajomstva a odolnost voci poskodeniu\n";