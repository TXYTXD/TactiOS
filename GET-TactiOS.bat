@echo off
title TactiOS downloader
REM ============================================================
REM  GET-TactiOS.bat — downloads TactiOS 1.0.1 Lite and checks it.
REM  Just double-click. If your internet drops, run it again:
REM  it continues where it stopped.
REM ============================================================
cd /d "%~dp0"
set ISO=TactiOS-1.0.1-Lite-amd64.iso
set URL=https://github.com/TXYTXD/TactiOS/releases/download/v1.0.1-lite/%ISO%
set HASH=3944b670d77993858739f2c503cf24ed7c3a1221fe253870e0f5ada7d7c898ed

echo.
echo   TACTIOS 1.0.1 Lite - BUILT FOR PLAY
echo   Downloading %ISO% (about 1.29 GB)...
echo   If it stops, just run this file again - it will resume.
echo.

where curl >nul 2>nul || (echo curl was not found. You need Windows 10 or 11. & pause & exit /b 1)

set TRIES=0
:retry
set /a TRIES+=1
curl -L --fail -C - --retry 5 --retry-delay 5 -o "%ISO%" "%URL%"
if errorlevel 1 (
  if %TRIES% LSS 20 (
    echo.
    echo Connection problem - trying again in 10 seconds... ^(try %TRIES%/20^)
    timeout /t 10 >nul
    goto retry
  )
  echo.
  echo Download failed. Check your internet and run this file again.
  pause & exit /b 1
)

echo.
echo Checking the file...
certutil -hashfile "%ISO%" SHA256 | find /i "%HASH%" >nul
if errorlevel 1 (
  echo The file looks damaged. Delete %ISO% and run this file again.
  pause & exit /b 1
)

echo.
echo ============================================================
echo  DONE! %ISO% is ready in this folder.
echo.
echo  Next: open it in Rufus (https://rufus.ie), pick a USB stick
echo  (8 GB+, it will be erased) and press START.
echo ============================================================
pause
