@echo off
rem Instaleaza Finante.apk pe telefonul conectat prin USB (vezi scripts\instalare_telefon.ps1).
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\instalare_telefon.ps1" %*
pause
