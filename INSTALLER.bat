@echo off
setlocal enabledelayedexpansion
cd /d "%~dp0"

echo ============================================================
echo   INSTALLATION - Antigravity Team
echo ============================================================
echo.

where git >nul 2>nul
if errorlevel 1 (
  echo [IMPORTANT] Git n'est pas installe.
  echo Va sur https://git-scm.com/download/win et installe "Git for Windows", puis relance ce fichier.
) else (
  echo [OK] Git est installe.
)

echo.
echo --- 1) Installation du plugin (extension) ---
set "EXTDIR=%~dp0extension"
set "NAME=equipe.antigravity-team-0.1.0"
set FOUND=0

for %%D in (
  "%USERPROFILE%\.antigravity\extensions"
  "%APPDATA%\Antigravity\extensions"
  "%USERPROFILE%\.vscode\extensions"
  "%USERPROFILE%\.cursor\extensions"
) do (
  if exist "%%~D" (
    echo Copie du plugin vers : %%~D
    xcopy "%EXTDIR%" "%%~D\%NAME%\" /E /I /Y >nul
    set FOUND=1
  )
)

if "!FOUND!"=="0" (
  echo.
  echo [INFO] Aucun dossier d'extensions connu trouve.
  echo Ouvre Antigravity, menu Extensions, "..." puis "Install from VSIX".
  echo Si besoin, demande de l'aide a ton equipier.
)

echo.
echo --- 2) Preparation de ton dossier de projet ---
echo.
set /p GAME=Dossier du projet Roblox (ex: C:\Jeux\MonJeu) - vide = passer : 

if not "!GAME!"=="" (
  if not exist "!GAME!" mkdir "!GAME!"
  echo Copie des fichiers d'equipe dans !GAME! ...
  xcopy "%~dp0kit\*" "!GAME!\" /E /I /Y >nul
  echo Fait. Ouvre ensuite ce dossier dans Antigravity.
)

echo.
echo ============================================================
echo   Termine ! Redemarre Antigravity.
echo ============================================================
echo.
pause
