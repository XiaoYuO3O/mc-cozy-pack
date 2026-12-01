@echo off
title Cozy Farmer's Delight - Client Installer
echo Close Minecraft before installing.
set "ADDR="
set /p ADDR=Server address from the host (press Enter to skip):
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0install_client.ps1" -ServerAddress "%ADDR%"
pause
