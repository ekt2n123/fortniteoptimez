@echo off
setlocal EnableExtensions
title Optional shader cache cleanup

:: ============================================================
::  03_CLEAR_SHADER_CACHE_OPTIONAL.bat
::  OPTIONAL. Run ONLY after reinstalling or updating a graphics
::  driver, or if you see graphical glitches.
::  After cleanup games stutter for the first minutes while the
::  shader cache is rebuilt. This is normal and temporary.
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

echo ============================================================
echo   OPTIONAL SHADER CACHE CLEANUP
echo ============================================================
echo.
echo   Run this ONLY after reinstalling/updating a graphics driver
echo   or if you see graphical glitches.
echo.
echo   After cleanup the first 3-5 minutes of each game will have
echo   stutter and lower FPS while shaders are rebuilt.
echo.
set "ANS="
set /p ANS=Type Y and press Enter to continue, anything else to cancel: 
if /i not "%ANS%"=="Y" (
    echo Cancelled. Nothing was changed.
    pause
    exit /b 0
)

set "BK=%ProgramData%\PlayerokOptimize"
if not exist "%BK%" mkdir "%BK%"

echo.
echo Closing nothing. Make sure all games are closed.
echo Clearing DirectX shader cache...
if exist "%LOCALAPPDATA%\D3DSCache" del /f /s /q "%LOCALAPPDATA%\D3DSCache\*" >nul 2>&1
if exist "%LOCALAPPDATA%\NVIDIA\DXCache" del /f /s /q "%LOCALAPPDATA%\NVIDIA\DXCache\*" >nul 2>&1
if exist "%LOCALAPPDATA%\NVIDIA\GLCache" del /f /s /q "%LOCALAPPDATA%\NVIDIA\GLCache\*" >nul 2>&1
if exist "%LOCALAPPDATA%\AMD\DxCache" del /f /s /q "%LOCALAPPDATA%\AMD\DxCache\*" >nul 2>&1
if exist "%LOCALAPPDATA%\AMD\DxcCache" del /f /s /q "%LOCALAPPDATA%\AMD\DxcCache\*" >nul 2>&1
if exist "%LOCALAPPDATA%\AMD\GLCache" del /f /s /q "%LOCALAPPDATA%\AMD\GLCache\*" >nul 2>&1
if exist "%LOCALAPPDATA%\Intel\ShaderCache" del /f /s /q "%LOCALAPPDATA%\Intel\ShaderCache\*" >nul 2>&1

echo.
echo ============================================================
echo   DONE! Restart the computer, then launch the game and wait
echo   3-5 minutes for shaders to rebuild before judging FPS.
echo ============================================================
pause
exit /b 0
