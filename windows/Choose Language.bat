@echo off
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0Choose-Language.ps1"
if errorlevel 1 pause
