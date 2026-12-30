@echo off
chcp 65001 >nul
title PPE - Culto da Virada - 3. Liberar pasta
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0ppe-culto.ps1" -Etapa liberar
