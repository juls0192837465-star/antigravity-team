@echo off
setlocal enabledelayedexpansion
cd /d "%~dp0"

set "REPO=https://github.com/juls0192837465-star/antigravity-team.git"

echo ============================================================
echo   INSTALLATION - Antigravity Team
echo ============================================================
echo.

rem ==== Dossiers ou git peut etre (pour le PATH) ====
set "GITCMDS=%ProgramFiles%\Git\cmd;%ProgramFiles(x86)%\Git\cmd;%LOCALAPPDATA%\Programs\Git\cmd"

rem ==== 1) Git : installation AUTOMATIQUE si absent ====
where git >nul 2>nul
if errorlevel 1 (
  echo [1/4] Installation de Git (automatique)...
  winget install --id Git.Git -e --source winget --accept-source-agreements --accept-package-agreements
  set "PATH=%PATH%;!GITCMDS!"
)

where git >nul 2>nul
if errorlevel 1 (
  echo [ERREUR] Git n'a pas pu s'installer tout seul.
  echo Installe "Git for Windows" : https://git-scm.com/download/win
  echo.
  pause
  exit /b 1
)

rem ==== 2) Relier ce dossier a GitHub (si pas deja) ====
git rev-parse --is-inside-work-tree >nul 2>nul
if errorlevel 1 (
  echo [2/4] Connexion du dossier a GitHub...
  git init -q -b main
  git remote remove origin >nul 2>nul
  git remote add origin %REPO%
  git fetch -q origin main
  git checkout -f -B main origin/main
) else (
  echo [2/4] Dossier deja relie a GitHub.
)

rem ==== 3) Plugin Antigravity ====
echo [3/4] Plugin Antigravity...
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
    echo   -^> %%~D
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
    echo   -^> %%~D
    xcopy "%EXTDIR%" "%%~D\%NAME%\" /E /I /Y >nul
    set FOUND=1
  )
)

if "!FOUND!"=="0" (
  echo   [INFO] Dossier d'extensions introuvable ^(pas grave^).
)

rem ==== 4) Plugin Rojo pour Roblox Studio ====
echo [4/4] Plugin Rojo pour Roblox Studio...
if exist "%~dp0tools\rojo.exe" (
  "%~dp0tools\rojo.exe" plugin install
) else (
  echo   [INFO] tools\rojo.exe absent, etape ignoree.
)

echo.
echo ============================================================
echo   Termine ! Redemarre Antigravity.
echo   Ensuite : ouvre CE dossier comme projet dans Antigravity.
echo ============================================================
echo.
pause
