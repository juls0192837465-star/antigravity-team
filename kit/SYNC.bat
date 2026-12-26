@echo off
setlocal
cd /d "%~dp0"

where git >nul 2>nul
if errorlevel 1 (
  echo [ERREUR] Git n'est pas installe.
  echo Installe "Git for Windows" : https://git-scm.com/download/win
  echo.
  pause
  exit /b 1
)

git rev-parse --is-inside-work-tree >nul 2>nul
if errorlevel 1 (
  echo [ERREUR] Ce dossier n'est pas encore relie a GitHub.
  echo Demande au "owner" du projet de partager le depot, puis clone-le ici.
  echo.
  pause
  exit /b 1
)

echo ============================================
echo   Synchronisation avec l'equipe
echo ============================================
echo.
echo 1/3  Recuperation des changements des autres...
git pull --rebase --autostash

echo.
echo 2/3  Enregistrement de tes changements...
git add -A
git -c core.editor=true commit -m "sync equipe %date% %time%" >nul 2>nul

echo.
echo 3/3  Envoi vers GitHub...
git push

echo.
echo Termine. Tu as maintenant le travail de tout le monde.
echo.
pause
