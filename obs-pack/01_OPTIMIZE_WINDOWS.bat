@echo off
setlocal EnableExtensions
title Windows game optimization (safe)

:: Check administrator rights
net session >nul 2>&1
if errorlevel 1 (
    echo.
    echo  [!] Administrator rights required.
    echo      Close this window, RIGHT-click the file
    echo      and choose 'Run as administrator'.
    echo.
    pause
    exit /b 1
)

set "BK=%ProgramData%\PlayerokOptimize"
if not exist "%BK%" mkdir "%BK%"

echo ============================================================
echo   SAFE WINDOWS 10/11 OPTIMIZATION FOR GAMES
echo   All changes are reversible: run 02_ROLLBACK.bat
echo ============================================================
echo.

echo [1/6] Saving current power plan...
:: Save original plan only on first run so rollback restores it
if not exist "%BK%\old_plan.txt" (
    for /f "usebackq delims=" %%G in (`powershell -NoProfile -Command "$s=(powercfg /getactivescheme)-join' ';[regex]::Match($s,'[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}').Value"`) do echo %%G>"%BK%\old_plan.txt"
)

echo [2/6] Enabling High performance power plan...
powercfg /setactive 8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c >nul 2>&1
if errorlevel 1 (
    :: Plan hidden (often on laptops) - create a copy
    for /f "usebackq delims=" %%G in (`powershell -NoProfile -Command "$s=(powercfg -duplicatescheme 8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c)-join' ';[regex]::Match($s,'[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}').Value"`) do (
        echo %%G>"%BK%\dup_plan.txt"
        powercfg /setactive %%G >nul 2>&1
    )
)

echo [3/6] Enabling Game Mode and disabling Game DVR background recording...
reg add "HKCU\Software\Microsoft\GameBar" /v AllowAutoGameMode /t REG_DWORD /d 1 /f >nul
reg add "HKCU\Software\Microsoft\GameBar" /v AutoGameModeEnabled /t REG_DWORD /d 1 /f >nul
reg add "HKCU\System\GameConfigStore" /v GameDVR_Enabled /t REG_DWORD /d 0 /f >nul
reg add "HKCU\Software\Microsoft\Windows\CurrentVersion\GameDVR" /v AppCaptureEnabled /t REG_DWORD /d 0 /f >nul

echo [4/6] Clearing shader cache and temp files (personal files are not touched)...
for %%D in ("%LOCALAPPDATA%\D3DSCache" "%LOCALAPPDATA%\NVIDIA\DXCache" "%LOCALAPPDATA%\NVIDIA\GLCache" "%LOCALAPPDATA%\AMD\DxCache" "%LOCALAPPDATA%\AMD\DxcCache" "%LOCALAPPDATA%\AMD\GLCache" "%LOCALAPPDATA%\Intel\ShaderCache") do (
    if exist "%%~D" del /f /s /q "%%~D\*" >nul 2>&1
)
if exist "%TEMP%" del /f /s /q "%TEMP%\*" >nul 2>&1
if exist "%SystemRoot%\Temp" del /f /s /q "%SystemRoot%\Temp\*" >nul 2>&1
echo       Done. First game launch after cleanup may have small
echo       stutters for 1-2 minutes while shader cache rebuilds - this is normal.

echo [5/6] Network: flushing DNS cache...
ipconfig /flushdns >nul

echo [6/6] Network: disabling network adapter power saving...
powershell -NoProfile -ExecutionPolicy Bypass -Command "try { Get-NetAdapter -Physical -ErrorAction Stop | ForEach-Object { Disable-NetAdapterPowerManagement -Name $_.Name -NoRestart -ErrorAction SilentlyContinue } } catch { }" >nul 2>&1

echo.
echo ============================================================
echo   DONE! Restart the computer, then start the game.
echo   To undo everything: run 02_ROLLBACK.bat as administrator.
echo ============================================================
pause
exit /b 0
