@echo off
setlocal
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -ExecutionPolicy Bypass -File "%~dp0Setup-RE4Framegen.ps1" -Action Restore
set "result=%ERRORLEVEL%"
pause
exit /b %result%
