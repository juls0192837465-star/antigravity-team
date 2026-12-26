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
  echo Va sur https://git-scm.com/download/win et installe "Git for Windows".
)

echo.
echo --- 1) Plugin Antigravity ---
set "EXTDIR=%~dp0extension"
set "NAME=equipe.antigravity-team-0.1.0"
set FOUND=0

rem Chemins officiels d'Antigravity : on CREE le dossier s'il n'existe pas encore.
for %%D in (
  "%USERPROFILE%\.antigravity\extensions"
  "%USERPROFILE%\.antigravity-ide\extensions"
) do (
  if not exist "%%~D" md "%%~D" >nul 2>nul
  if exist "%%~D" (
    echo Plugin installe vers : %%~D
    xcopy "%EXTDIR%" "%%~D\%NAME%\" /E /I /Y >nul
    set FOUND=1
  )
)

rem Autres editeurs VS Code : on ne copie que si le dossier existe deja.
for %%D in (
  "%APPDATA%\Antigravity\extensions"
  "%USERPROFILE%\.vscode\extensions"
  "%USERPROFILE%\.cursor\extensions"
) do (
  if exist "%%~D" (
    echo Plugin installe vers : %%~D
    xcopy "%EXTDIR%" "%%~D\%NAME%\" /E /I /Y >nul
    set FOUND=1
  )
)

if "!FOUND!"=="0" (
  echo [INFO] Impossible de creer le dossier d'extensions.
  echo Ouvre Antigravity, Extensions, "..." puis "Install from VSIX".
)

echo.
echo --- 2) Plugin Rojo pour Roblox Studio ---
if exist "%~dp0tools\rojo.exe" (
  "%~dp0tools\rojo.exe" plugin install
) else (
  echo [INFO] tools\rojo.exe absent, etape ignoree.
)

echo.
echo ============================================================
echo   Termine ! Redemarre Antigravity.
echo   Ensuite : ouvre CE dossier comme projet dans Antigravity.
echo ============================================================
echo.
pause
