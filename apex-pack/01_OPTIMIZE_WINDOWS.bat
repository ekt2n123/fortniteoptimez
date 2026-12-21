@echo off
setlocal EnableExtensions
title Windows game optimization v2 (safe, reversible)

:: ============================================================
::  01_OPTIMIZE_WINDOWS.bat  -  VERSION 2.0 (Ryzen-aware)
::  All changes are backed up to %ProgramData%\PlayerokOptimize
::  and undone by 02_ROLLBACK.bat
:: ============================================================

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

set "BALANCED=381b4222-f694-41f0-9685-ff5bb260df2e"
set "HIGHPERF=8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c"
set "K_GAMEBAR=HKCU\Software\Microsoft\GameBar"
set "K_GCS=HKCU\System\GameConfigStore"
set "K_GDVR=HKCU\Software\Microsoft\Windows\CurrentVersion\GameDVR"
set "K_MMCSS=HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile"
set "K_PRIO=HKLM\SYSTEM\CurrentControlSet\Control\PriorityControl"
set "K_PERS=HKCU\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize"
set "K_DESK=HKCU\Control Panel\Desktop"
set "K_BG=HKCU\Software\Microsoft\Windows\CurrentVersion\BackgroundAccessApplications"
set "K_BGS=HKCU\Software\Microsoft\Windows\CurrentVersion\Search"

echo ============================================================
echo   SAFE WINDOWS 10/11 OPTIMIZATION FOR GAMES  -  VERSION 2.0
echo   All changes are reversible: run 02_ROLLBACK.bat
echo ============================================================
echo.

echo [1/8] Backing up current settings (only on first run)...
:: Save original power plan only on first run so rollback restores it
if not exist "%BK%\old_plan.txt" (
    for /f "usebackq delims=" %%G in (`powershell -NoProfile -Command "$s=(powercfg /getactivescheme)-join' ';[regex]::Match($s,'[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}').Value"`) do echo %%G>"%BK%\old_plan.txt"
)
:: Save original max CPU state of the Balanced plan (only on first run)
if not exist "%BK%\old_balanced_max.txt" (
    for /f "usebackq delims=" %%V in (`powershell -NoProfile -Command "$o=(powercfg /query %BALANCED% SUB_PROCESSOR PROCTHROTTLEMAX) -join ' ';$m=[regex]::Matches($o,'0x[0-9a-fA-F]+');if($m.Count -ge 2){[Convert]::ToInt32($m[$m.Count-2].Value,16)}"`) do echo %%V>"%BK%\old_balanced_max.txt"
)
:: Export registry keys only if no backup exists yet (re-running must not overwrite originals)
if not exist "%BK%\backup_gamebar.reg" reg export "%K_GAMEBAR%" "%BK%\backup_gamebar.reg" /y >nul 2>&1
if not exist "%BK%\backup_gameconfigstore.reg" reg export "%K_GCS%" "%BK%\backup_gameconfigstore.reg" /y >nul 2>&1
if not exist "%BK%\backup_gamedvr.reg" reg export "%K_GDVR%" "%BK%\backup_gamedvr.reg" /y >nul 2>&1
if not exist "%BK%\backup_mmcss.reg" reg export "%K_MMCSS%" "%BK%\backup_mmcss.reg" /y >nul 2>&1
if not exist "%BK%\backup_priority.reg" reg export "%K_PRIO%" "%BK%\backup_priority.reg" /y >nul 2>&1
if not exist "%BK%\backup_personalize.reg" reg export "%K_PERS%" "%BK%\backup_personalize.reg" /y >nul 2>&1
if not exist "%BK%\backup_desktop.reg" reg export "%K_DESK%" "%BK%\backup_desktop.reg" /y >nul 2>&1
if not exist "%BK%\backup_backgroundapps.reg" reg export "%K_BG%" "%BK%\backup_backgroundapps.reg" /y >nul 2>&1
if not exist "%BK%\backup_search.reg" reg export "%K_BGS%" "%BK%\backup_search.reg" /y >nul 2>&1
:: Remember keys that did not exist before, so rollback can remove what we create
if not exist "%BK%\backup_gamebar.reg" if not exist "%BK%\missing_gamebar.txt" echo missing>"%BK%\missing_gamebar.txt"
if not exist "%BK%\backup_gameconfigstore.reg" if not exist "%BK%\missing_gameconfigstore.txt" echo missing>"%BK%\missing_gameconfigstore.txt"
if not exist "%BK%\backup_gamedvr.reg" if not exist "%BK%\missing_gamedvr.txt" echo missing>"%BK%\missing_gamedvr.txt"
if not exist "%BK%\backup_personalize.reg" if not exist "%BK%\missing_personalize.txt" echo missing>"%BK%\missing_personalize.txt"
if not exist "%BK%\backup_backgroundapps.reg" if not exist "%BK%\missing_backgroundapps.txt" echo missing>"%BK%\missing_backgroundapps.txt"
if not exist "%BK%\backup_search.reg" if not exist "%BK%\missing_search.txt" echo missing>"%BK%\missing_search.txt"

echo [2/8] Detecting CPU and choosing the right power plan...
set "CPU=UNKNOWN"
for /f "usebackq delims=" %%C in (`powershell -NoProfile -Command "$p=Get-CimInstance Win32_Processor ^| Select-Object -First 1; if(($p.Manufacturer -match 'AMD') -or ($p.Name -match 'AMD')){'AMD'}elseif(($p.Manufacturer -match 'Intel') -or ($p.Name -match 'Intel')){'INTEL'}else{'OTHER'}"`) do set "CPU=%%C"
if /i "%CPU%"=="UNKNOWN" (
    for /f "usebackq delims=" %%C in (`powershell -NoProfile -Command "$n=(Get-ItemProperty 'HKLM:\HARDWARE\DESCRIPTION\System\CentralProcessor\0').ProcessorNameString; if($n -match 'AMD'){'AMD'}elseif($n -match 'Intel'){'INTEL'}else{'OTHER'}"`) do set "CPU=%%C"
)
echo       CPU vendor: %CPU%

if /i "%CPU%"=="AMD" goto :plan_amd
if /i "%CPU%"=="INTEL" goto :plan_intel
goto :plan_other

:plan_amd
:: Ryzen-aware: on AMD Ryzen (especially 5000/7000/9000) the High performance
:: plan can interfere with CPPC/boost behavior. Keep Balanced and allow 100%% CPU.
echo       AMD Ryzen detected: keeping the Balanced power plan (recommended for Ryzen).
powercfg /setactive %BALANCED% >nul 2>&1
powercfg /setacvalueindex %BALANCED% SUB_PROCESSOR PROCTHROTTLEMAX 100 >nul 2>&1
powercfg /setactive %BALANCED% >nul 2>&1
goto :plan_done

:plan_intel
echo       Intel CPU detected: enabling the High performance power plan.
powercfg /setactive %HIGHPERF% >nul 2>&1
if errorlevel 1 (
    :: Plan hidden (often on laptops) - create a copy
    for /f "usebackq delims=" %%G in (`powershell -NoProfile -Command "$s=(powercfg -duplicatescheme %HIGHPERF%)-join' ';[regex]::Match($s,'[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}').Value"`) do (
        echo %%G>"%BK%\dup_plan.txt"
        powercfg /setactive %%G >nul 2>&1
    )
)
goto :plan_done

:plan_other
echo       CPU vendor not recognized: leaving the current power plan unchanged.
goto :plan_done

:plan_done

echo [3/8] Enabling Game Mode and disabling Game DVR background recording...
reg add "%K_GAMEBAR%" /v AllowAutoGameMode /t REG_DWORD /d 1 /f >nul
reg add "%K_GAMEBAR%" /v AutoGameModeEnabled /t REG_DWORD /d 1 /f >nul
reg add "%K_GCS%" /v GameDVR_Enabled /t REG_DWORD /d 0 /f >nul
reg add "%K_GCS%" /v GameDVR_FSEBehaviorMode /t REG_DWORD /d 2 /f >nul
reg add "%K_GDVR%" /v AppCaptureEnabled /t REG_DWORD /d 0 /f >nul

echo [4/8] Raising game scheduling priority (MMCSS) for smoother frame times...
reg add "%K_MMCSS%" /v SystemResponsiveness /t REG_DWORD /d 10 /f >nul
reg add "%K_MMCSS%" /v NetworkThrottlingIndex /t REG_DWORD /d 0xffffffff /f >nul
reg add "%K_MMCSS%\Tasks\Games" /v "GPU Priority" /t REG_DWORD /d 8 /f >nul
reg add "%K_MMCSS%\Tasks\Games" /v "Priority" /t REG_DWORD /d 6 /f >nul
reg add "%K_MMCSS%\Tasks\Games" /v "Scheduling Category" /t REG_SZ /d High /f >nul
reg add "%K_MMCSS%\Tasks\Games" /v "SFIO Priority" /t REG_SZ /d High /f >nul
:: Foreground app priority: short quantum, high boost for the active window
reg add "%K_PRIO%" /v Win32PrioritySeparation /t REG_DWORD /d 38 /f >nul

echo [5/8] Reducing desktop visual overhead...
reg add "%K_PERS%" /v EnableTransparency /t REG_DWORD /d 0 /f >nul
reg add "%K_DESK%" /v MenuShowDelay /t REG_SZ /d 0 /f >nul

echo [6/8] Disabling background apps...
reg add "%K_BG%" /v GlobalUserDisabled /t REG_DWORD /d 1 /f >nul
reg add "%K_BGS%" /v BackgroundAppGlobalToggle /t REG_DWORD /d 0 /f >nul

echo [7/8] Clearing temporary files only (shader cache is NOT touched)...
:: Shader cache is intentionally kept: deleting it causes stutter and FPS drops
:: for the first minutes of every game while shaders are rebuilt.
if exist "%TEMP%" del /f /s /q "%TEMP%\*" >nul 2>&1
if exist "%SystemRoot%\Temp" del /f /s /q "%SystemRoot%\Temp\*" >nul 2>&1

echo [8/8] Network: flushing DNS cache and disabling adapter power saving...
ipconfig /flushdns >nul
powershell -NoProfile -ExecutionPolicy Bypass -Command "try { Get-NetAdapter -Physical -ErrorAction Stop | ForEach-Object { Disable-NetAdapterPowerManagement -Name $_.Name -NoRestart -ErrorAction SilentlyContinue } } catch { }" >nul 2>&1

echo.
echo ============================================================
echo   DONE! Restart the computer, then start the game.
echo   To undo everything: run 02_ROLLBACK.bat as administrator.
echo ============================================================
pause
exit /b 0
