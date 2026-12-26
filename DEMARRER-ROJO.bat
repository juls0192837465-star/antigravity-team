@echo off
cd /d "%~dp0"
rem Lance Rojo en arriere-plan, sans fenetre visible.
wscript //nologo "%~dp0_rojo-hidden.vbs" "%~dp0tools\rojo.exe" "%~dp0"
