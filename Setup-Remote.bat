@echo off
rem Run ONCE: right-click this file and choose "Run as administrator".
net session >nul 2>&1 || (echo Please right-click this file and choose "Run as administrator". & pause & exit /b)
netsh http add urlacl url=http://+:8787/ user=Everyone
netsh advfirewall firewall add rule name="Poster Display" dir=in action=allow protocol=TCP localport=8787 profile=any
set /p PIN=Choose a PIN for the phone control panel (leave blank for none): 
>"%~dp0pin.txt" echo(%PIN%
echo.
echo Open this address on your phone (same Wi-Fi):
for /f "tokens=2 delims=:" %%a in ('ipconfig ^| findstr /c:"IPv4"') do echo    http://%%a:8787/remote
echo.
pause
