@echo off
setlocal enabledelayedexpansion
cd /d "%~dp0"

echo ============================================
echo   Mettre le plugin sur GitHub (mise a jour)
echo ============================================
echo.

where git >nul 2>nul
if errorlevel 1 (
  echo [ERREUR] Git n'est pas installe : https://git-scm.com/download/win
  pause
  exit /b 1
)

git remote get-url origin >nul 2>nul
if errorlevel 1 (
  echo Premier envoi : il faut le lien de ton depot GitHub.
  echo (Cree un depot vide sur github.com, puis colle son lien ici)
  echo.
  set /p URL=Lien du depot (ex: https://github.com/TON_PSEUDO/antigravity-team.git) : 
  if "!URL!"=="" (
    echo Aucun lien fourni.
    pause
    exit /b 0
  )
  git remote add origin "!URL!"
  git branch -M main
)

git add -A
git -c core.editor=true commit -m "maj plugin %date% %time%" >nul 2>nul
git push -u origin main

echo.
echo Termine. Tes potes peuvent maintenant installer avec la commande du README.
echo.
pause
