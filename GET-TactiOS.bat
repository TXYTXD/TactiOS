@echo off
title TactiOS downloader
REM ============================================================
REM  GET-TactiOS.bat - downloads TactiOS 1.0.1 Lite, builds the
REM  ISO and checks it. Just double-click.
REM  If your internet drops, run it again: finished pieces are kept.
REM ============================================================
cd /d "%~dp0"
set NAME=TactiOS-1.0.1-Lite.iso
set ISO=TactiOS-1.0.1-Lite-amd64.iso
set BASE=https://raw.githubusercontent.com/TXYTXD/TactiOS/main/iso
set HASH=3944b670d77993858739f2c503cf24ed7c3a1221fe253870e0f5ada7d7c898ed
set LAST=13

echo.
echo   TACTIOS 1.0.1 Lite - BUILT FOR PLAY
echo   Downloading 14 pieces (about 1.29 GB in total)...
echo   If it stops, just run this file again - it continues.
echo.

where curl >nul 2>nul || (echo curl was not found. You need Windows 10 or 11. & pause & exit /b 1)
if not exist "TactiOS-parts" mkdir "TactiOS-parts"

set FAILED=
for /l %%i in (0,1,%LAST%) do call :get %%i
if defined FAILED goto fail

echo.
echo Building %ISO% ...
set LIST=
for /l %%i in (0,1,%LAST%) do call :add %%i
copy /b %LIST% "%ISO%" >nul

echo Checking the file...
certutil -hashfile "%ISO%" SHA256 | find /i "%HASH%" >nul
if errorlevel 1 (
  echo The ISO looks damaged. Delete the TactiOS-parts folder and run this file again.
  pause & exit /b 1
)
rmdir /s /q "TactiOS-parts"
echo.
echo ============================================================
echo  DONE! %ISO% is ready in this folder.
echo.
echo  Next: open it in Rufus (https://rufus.ie), pick a USB stick
echo  (8 GB+, it will be erased) and press START.
echo ============================================================
pause
exit /b 0

:get
set N=0%1
set N=%N:~-2%
set F=TactiOS-parts\%NAME%.%N%.part
if exist "%F%.ok" exit /b 0
echo [%N%/13] downloading piece %N% ...
set T=0
:retry
set /a T+=1
curl -L --fail -C - --retry 5 --retry-delay 5 -# -o "%F%" "%BASE%/%NAME%.%N%.part"
if errorlevel 1 (
  if %T% LSS 20 (
    echo   connection problem - trying again in 10 seconds...
    timeout /t 10 >nul
    goto retry
  )
  set FAILED=1
  exit /b 1
)
echo ok> "%F%.ok"
exit /b 0

:add
set N=0%1
set N=%N:~-2%
if defined LIST (set LIST=%LIST% + "TactiOS-parts\%NAME%.%N%.part") else (set LIST="TactiOS-parts\%NAME%.%N%.part")
exit /b 0

:fail
echo.
echo Download failed. Check your internet and run this file again -
echo pieces that already finished will not be downloaded again.
pause
exit /b 1
