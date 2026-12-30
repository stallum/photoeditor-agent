@echo off
chcp 65001 >nul
title PPE - Culto da Virada - 1. Preparar
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0ppe-culto.ps1" -Etapa preparar
