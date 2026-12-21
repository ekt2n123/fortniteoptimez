@echo off
setlocal EnableExtensions
title Rollback optimization settings v2

:: ============================================================
::  02_ROLLBACK.bat  -  VERSION 2.0
::  Restores everything changed by 01_OPTIMIZE_WINDOWS.bat v2
::  and by 03_CLEAR_SHADER_CACHE_OPTIONAL.bat (DX shader cache size)
:: ============================================================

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
set "BALANCED=381b4222-f694-41f0-9685-ff5bb260df2e"

echo ============================================================
echo   ROLLBACK v2 - restoring previous system state
echo ============================================================
echo.

echo [1/6] Restoring previous power plan...
set "OLDPLAN="
if exist "%BK%\old_plan.txt" set /p OLDPLAN=<"%BK%\old_plan.txt"
if defined OLDPLAN (
    powercfg /setactive %OLDPLAN% >nul 2>&1
) else (
    powercfg /setactive %BALANCED% >nul 2>&1
)
if errorlevel 1 powercfg /setactive %BALANCED% >nul 2>&1
:: Delete the High performance plan copy we created, if any
set "DUP="
if exist "%BK%\dup_plan.txt" set /p DUP=<"%BK%\dup_plan.txt"
if defined DUP powercfg /delete %DUP% >nul 2>&1
if exist "%BK%\dup_plan.txt" del /q "%BK%\dup_plan.txt" >nul 2>&1
:: Restore original max CPU state of the Balanced plan (AMD path), if saved
set "OLDMAX="
if exist "%BK%\old_balanced_max.txt" set /p OLDMAX=<"%BK%\old_balanced_max.txt"
if defined OLDMAX powercfg /setacvalueindex %BALANCED% SUB_PROCESSOR PROCTHROTTLEMAX %OLDMAX% >nul 2>&1
set "ACTIVE="
for /f "usebackq delims=" %%G in (`powershell -NoProfile -Command "$s=(powercfg /getactivescheme)-join' ';[regex]::Match($s,'[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}').Value"`) do set "ACTIVE=%%G"
if defined ACTIVE powercfg /setactive %ACTIVE% >nul 2>&1

echo [2/6] Restoring registry settings from backups...
if exist "%BK%\backup_gamebar.reg" reg import "%BK%\backup_gamebar.reg" >nul 2>&1
if exist "%BK%\backup_gameconfigstore.reg" reg import "%BK%\backup_gameconfigstore.reg" >nul 2>&1
if exist "%BK%\backup_gamedvr.reg" reg import "%BK%\backup_gamedvr.reg" >nul 2>&1
if exist "%BK%\backup_mmcss.reg" reg import "%BK%\backup_mmcss.reg" >nul 2>&1
if exist "%BK%\backup_priority.reg" reg import "%BK%\backup_priority.reg" >nul 2>&1
if exist "%BK%\backup_personalize.reg" reg import "%BK%\backup_personalize.reg" >nul 2>&1
if exist "%BK%\backup_desktop.reg" reg import "%BK%\backup_desktop.reg" >nul 2>&1
if exist "%BK%\backup_backgroundapps.reg" reg import "%BK%\backup_backgroundapps.reg" >nul 2>&1
if exist "%BK%\backup_search.reg" reg import "%BK%\backup_search.reg" >nul 2>&1

echo [3/6] Restoring defaults where no old backup exists (v1 kits or missing keys)...
:: v1 changed only Game DVR values and kept no registry backup
if not exist "%BK%\backup_gameconfigstore.reg" if not exist "%BK%\missing_gameconfigstore.txt" reg add "HKCU\System\GameConfigStore" /v GameDVR_Enabled /t REG_DWORD /d 1 /f >nul
if not exist "%BK%\backup_gamedvr.reg" if not exist "%BK%\missing_gamedvr.txt" reg add "HKCU\Software\Microsoft\Windows\CurrentVersion\GameDVR" /v AppCaptureEnabled /t REG_DWORD /d 1 /f >nul
:: Keys that did not exist before optimization: remove only the values we added
if exist "%BK%\missing_gamebar.txt" (
    reg delete "HKCU\Software\Microsoft\GameBar" /v AllowAutoGameMode /f >nul 2>&1
    reg delete "HKCU\Software\Microsoft\GameBar" /v AutoGameModeEnabled /f >nul 2>&1
)
if exist "%BK%\missing_gameconfigstore.txt" (
    reg delete "HKCU\System\GameConfigStore" /v GameDVR_Enabled /f >nul 2>&1
    reg delete "HKCU\System\GameConfigStore" /v GameDVR_FSEBehaviorMode /f >nul 2>&1
)
if exist "%BK%\missing_gamedvr.txt" reg delete "HKCU\Software\Microsoft\Windows\CurrentVersion\GameDVR" /v AppCaptureEnabled /f >nul 2>&1
if exist "%BK%\missing_personalize.txt" reg delete "HKCU\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize" /v EnableTransparency /f >nul 2>&1
if exist "%BK%\missing_backgroundapps.txt" reg delete "HKCU\Software\Microsoft\Windows\CurrentVersion\BackgroundAccessApplications" /v GlobalUserDisabled /f >nul 2>&1
if exist "%BK%\missing_search.txt" reg delete "HKCU\Software\Microsoft\Windows\CurrentVersion\Search" /v BackgroundAppGlobalToggle /f >nul 2>&1

echo [4/6] Restoring NVIDIA shader cache size (only if the optional cleanup changed it)...
if exist "%BK%\shader_limit_changed.txt" (
    reg delete "HKLM\SYSTEM\CurrentControlSet\Services\nvlddmkm\Global\NVTweak" /v ShaderCacheSize /f >nul 2>&1
    if exist "%BK%\backup_nvtweak.reg" reg import "%BK%\backup_nvtweak.reg" >nul 2>&1
)

echo [5/6] Restoring network adapter power saving...
powershell -NoProfile -ExecutionPolicy Bypass -Command "try { Get-NetAdapter -Physical -ErrorAction Stop | ForEach-Object { Enable-NetAdapterPowerManagement -Name $_.Name -NoRestart -ErrorAction SilentlyContinue } } catch { }" >nul 2>&1

echo [6/6] Flushing DNS cache and cleaning backup markers...
ipconfig /flushdns >nul
if exist "%BK%" del /q "%BK%\old_plan.txt" "%BK%\old_balanced_max.txt" "%BK%\backup_*.reg" "%BK%\missing_*.txt" "%BK%\shader_limit_changed.txt" >nul 2>&1

echo.
echo ============================================================
echo   DONE! Settings restored. Restart the computer.
echo ============================================================
pause
exit /b 0
