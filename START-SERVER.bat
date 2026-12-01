@echo off
title Employee Management System - Local Server
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0start-server.ps1"
echo.
echo The server has stopped.
pause
