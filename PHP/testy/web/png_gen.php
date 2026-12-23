<?php
function ch($t,$d){ return pack('N',strlen($d)).$t.$d.hash('crc32b',$t.$d,true); }
$png="\x89PNG\r\n\x1a\n".ch('IHDR',pack('NNCCCCC',32,32,8,2,0,0,0)).ch('IDAT',gzcompress(str_repeat("\x00".str_repeat("\x0f\x76\x6e",32),32))).ch('IEND','');
file_put_contents(__DIR__.'/pole_logo_ok.png',$png.'<?php echo 1; ?>');
file_put_contents(__DIR__.'/dlzka.txt',strlen($png));
define('HSH_DATA','x'); require 'D:/CLAUDE/DOMENA/HRAME_STOLOVE_HRY/PHP/data/HRAME_STOLOVE_HRY/src/jadro/Vzhlad.php';
$r=Hsh\Jadro\Vzhlad::vycistiPng($png.'<?php x'); var_dump(strlen($png), $r===null?null:strlen($r), Hsh\Jadro\Vzhlad::vycistiPng(substr($png,0,40)), Hsh\Jadro\Vzhlad::vycistiPng('<svg>'));