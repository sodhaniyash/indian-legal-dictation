@echo off
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0Setup-Dictation.ps1"
if errorlevel 1 pause
