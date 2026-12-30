@echo off
chcp 65001 >nul
title PPE - Culto da Virada - 4. Verificar
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0ppe-culto.ps1" -Etapa verificar
