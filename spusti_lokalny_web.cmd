@echo off
rem Lokalny web HRAME_STOLOVE_HRY, len pre tento pocitac. Zatvorenim okna sa vypne.
set HRAME_KONFIGURACIA=D:\CLAUDE\DOMENA\HRAME_STOLOVE_HRY\PHP\conf\HRAME_STOLOVE_HRY\konfiguracia.lokalna_db.php
start "" http://127.0.0.1:8081/HRAME_STOLOVE_HRY/prihlasenie.php
"D:\CLAUDE\NASTROJE\php\php.exe" -S 127.0.0.1:8081 -t "D:\CLAUDE\DOMENA\HRAME_STOLOVE_HRY\PHP\public_html"
pause
