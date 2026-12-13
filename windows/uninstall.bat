@echo off
rem Double-click to run uninstall.ps1 (this window bypasses the PowerShell script block for this run only).
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0uninstall.ps1" %*
pause
