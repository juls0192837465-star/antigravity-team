@echo off
setlocal enabledelayedexpansion
cd /d "%~dp0"

echo ============================================
echo   Publier mon avancement a l'equipe
echo ============================================
echo.
set /p MSG=Qu'est-ce que tu as fait ? 

if "!MSG!"=="" (
  echo Aucun message saisi.
  pause
  exit /b 0
)

if not exist "team" mkdir "team"

for /f "delims=" %%i in ('powershell -NoProfile -Command "Get-Date -Format \"yyyy-MM-dd HH:mm\""') do set STAMP=%%i
if "!STAMP!"=="" set STAMP=%date% %time%

for /f "delims=" %%u in ('git config user.name') do set WHO=%%u
if "!WHO!"=="" set WHO=%USERNAME%

echo - `!STAMP!` **!WHO!** [AVANCEMENT] : !MSG!>> "team\TEAM_CHAT.md"

echo.
echo Message enregistre dans team\TEAM_CHAT.md
echo.

call "%~dp0SYNC.bat"
