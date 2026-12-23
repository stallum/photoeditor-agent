@echo off
chcp 65001 >nul
title PPE - Claude
cd /d "%~dp0.."
echo.
echo   Abrindo o Claude na pasta do projeto...
echo   Para sair do Claude no final, digite /exit e aperte ENTER.
echo.
claude
echo.
pause
