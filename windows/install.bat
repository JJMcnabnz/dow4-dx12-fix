@echo off
rem Double-click to run install.ps1 (this window bypasses the PowerShell script block for this run only).
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0install.ps1" %*
pause
