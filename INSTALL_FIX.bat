@echo off
setlocal
cd /d "%~dp0"
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0INSTALL_FIX.ps1" -ProjectRoot "%CD%"
if errorlevel 1 (
  echo.
  echo ОШИБКА УСТАНОВКИ. Прочитай сообщение выше.
  pause
  exit /b 1
)
echo.
echo Исправление установлено успешно.
pause
