@echo off
chcp 65001 >nul
title PPE - 1. Preparar
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0ppe-teste.ps1" -Etapa preparar
