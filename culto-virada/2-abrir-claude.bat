@echo off
chcp 65001 >nul
title PPE - Culto da Virada - Claude
cd /d "%~dp0.."
echo.
echo   Abrindo o Claude na pasta do projeto...
echo   Mensagens prontas: culto-virada\MENSAGENS-PARA-O-CLAUDE.txt
echo   Para sair do Claude, digite /exit e aperte ENTER.
echo.
claude
echo.
pause
