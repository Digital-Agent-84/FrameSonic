@echo off
rem Starts the local server (if needed), then opens the display full-screen in Edge.
rem Put a shortcut to this file in shell:startup to run it at logon.
cd /d "%~dp0"
set n=0
curl -s -o nul http://localhost:8787/api/state && goto edge
start "" /min powershell -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "%~dp0server.ps1"
:wait
set /a n+=1
curl -s -o nul http://localhost:8787/api/state && goto edge
if %n% lss 30 (timeout /t 1 /nobreak >nul & goto wait)
:edge
rem Poster image cache limit: read from settings.json (on by default, 150 MB). Change it in Settings > Backup & tools.
set "CAP="
for /f "delims=" %%i in ('powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0Clear-Cache.ps1" -ArgOnly') do set "CAP=%%i"
start "" msedge.exe --kiosk "http://localhost:8787/" --edge-kiosk-type=fullscreen --no-first-run --user-data-dir="%~dp0profile" %CAP%
