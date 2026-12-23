@echo off
chcp 65001 >nul
title PPE - 3. Liberar pasta de exportacao
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0ppe-teste.ps1" -Etapa liberar
