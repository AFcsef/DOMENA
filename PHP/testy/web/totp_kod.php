<?php
define('HSH_DATA','D:/CLAUDE/DOMENA/HRAME_STOLOVE_HRY/PHP/data/HRAME_STOLOVE_HRY');
require HSH_DATA.'/src/jadro/Konfiguracia.php'; require HSH_DATA.'/src/pouzivatelia/Dvojfaktor.php';
use Hsh\Pouzivatelia\Dvojfaktor as D;
$krok = intdiv(time(),30) + (int)($argv[2] ?? 0);
echo D::kod(D::base32Dekoduj(str_replace(' ','',$argv[1])), $krok);