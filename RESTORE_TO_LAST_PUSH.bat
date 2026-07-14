@echo off
chcp 65001 >nul
setlocal
cd /d "%~dp0"

echo Восстановление проекта к последнему пушу M5.0.2.7 + временный персонаж...

for %%F in (
  "gameplay\levels\silent_relay\m5_objective_flow.gd"
  "M5_0_3_INSTALL_RU.md"
  "M5_0_3_FILE_MANIFEST.txt"
  "M5_0_3_SHA256.txt"
  "M5_0_3_PARSE_FIX_FILE_MANIFEST.txt"
  "M5_0_3_PARSE_FIX_INSTALL_RU.md"
  "M5_0_3_PARSE_FIX_SHA256.txt"
  "M5_0_3_FULL_RECOVERY_INSTALL_RU.md"
  "M5_0_3_FULL_RECOVERY_FILE_MANIFEST.txt"
  "M5_0_3_FULL_RECOVERY_SHA256.txt"
) do (
  if exist "%%~F" del /f /q "%%~F"
)

if exist ".godot" (
  echo Удаляется только служебный кеш Godot .godot...
  rmdir /s /q ".godot"
)

echo.
echo Готово. Теперь открой project.godot и дождись повторного импорта.
pause
