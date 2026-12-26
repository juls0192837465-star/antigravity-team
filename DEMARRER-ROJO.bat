@echo off
setlocal
cd /d "%~dp0"

echo ============================================
echo   Demarrer Rojo (relier le jeu et Studio)
echo ============================================
echo.
echo 1. LAISSE CETTE FENETRE OUVERTE pendant que tu codes.
echo 2. Dans Roblox Studio : onglet Plugins -^> Rojo -^> Connect.
echo.
"%~dp0tools\rojo.exe" serve
echo.
echo (Serveur arrete.)
pause
