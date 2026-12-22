@echo off
chcp 65001 >nul
title Social-Cover - Instalador
cd /d "%~dp0"
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0install.ps1" -Payload "%~dp0payload"
echo.
pause
