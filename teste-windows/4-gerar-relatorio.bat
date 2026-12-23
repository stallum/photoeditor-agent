@echo off
chcp 65001 >nul
title PPE - 4. Gerar relatorio
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0ppe-teste.ps1" -Etapa relatorio
