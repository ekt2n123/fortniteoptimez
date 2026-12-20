@echo off
setlocal EnableExtensions
title Rollback optimization settings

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

echo ============================================================
echo   ROLLBACK - restoring previous system state
echo ============================================================
echo.

echo [1/4] Restoring previous power plan...
set "OLDPLAN="
if exist "%BK%\old_plan.txt" set /p OLDPLAN=<"%BK%\old_plan.txt"
if defined OLDPLAN (
    powercfg /setactive %OLDPLAN% >nul 2>&1
) else (
    powercfg /setactive 381b4222-f694-41f0-9685-ff5bb260df2e >nul 2>&1
)
if errorlevel 1 powercfg /setactive 381b4222-f694-41f0-9685-ff5bb260df2e >nul 2>&1
:: Delete the High performance plan copy we created, if any
set "DUP="
if exist "%BK%\dup_plan.txt" set /p DUP=<"%BK%\dup_plan.txt"
if defined DUP powercfg /delete %DUP% >nul 2>&1
if exist "%BK%\dup_plan.txt" del /q "%BK%\dup_plan.txt" >nul 2>&1

echo [2/4] Restoring Game DVR / Xbox Game Bar background recording (default)...
reg add "HKCU\System\GameConfigStore" /v GameDVR_Enabled /t REG_DWORD /d 1 /f >nul
reg add "HKCU\Software\Microsoft\Windows\CurrentVersion\GameDVR" /v AppCaptureEnabled /t REG_DWORD /d 1 /f >nul

echo [3/4] Restoring network adapter power saving...
powershell -NoProfile -ExecutionPolicy Bypass -Command "try { Get-NetAdapter -Physical -ErrorAction Stop | ForEach-Object { Enable-NetAdapterPowerManagement -Name $_.Name -NoRestart -ErrorAction SilentlyContinue } } catch { }" >nul 2>&1

echo [4/4] Flushing DNS cache...
ipconfig /flushdns >nul

if exist "%BK%\old_plan.txt" del /q "%BK%\old_plan.txt" >nul 2>&1

echo.
echo ============================================================
echo   DONE! Settings restored. Restart the computer.
echo   (Game Mode stays enabled - this is the Windows default.)
echo ============================================================
pause
exit /b 0
