@echo off
cd /d "%~dp0"
taskkill /IM rojo.exe /F >nul 2>&1
echo Rojo arrete.
timeout /t 2 >nul
