@echo off
setlocal EnableExtensions DisableDelayedExpansion
chcp 65001 >nul 2>&1

set "SCRIPT_DIR=%~dp0"
if "%SCRIPT_DIR:~-1%"=="\" set "SCRIPT_DIR=%SCRIPT_DIR:~0,-1%"
set "SETUP_PY=%SCRIPT_DIR%\setup.py"
set "SETUP_BAT=%SCRIPT_DIR%\setup.bat"

if not exist "%SETUP_PY%" (
    echo [ERROR] Khong tim thay setup.py tai "%SCRIPT_DIR%"
    pause
    exit /b 1
)

call :find_ide

if NOT "%~1"=="" (
    call "%SETUP_BAT%" %*
    exit /b %ERRORLEVEL%
)

:menu
cls
echo ====================================================================
echo   ANTIGRAVITY PVTA HELIUM + BYPASS MANAGER (Windows)
echo ====================================================================
if defined IDE_EXE (
    echo   IDE    : %IDE_EXE%
) else (
    echo   IDE    : [Chua tim thay tu dong]
)
echo --------------------------------------------------------------------
call "%SETUP_BAT%" status
echo --------------------------------------------------------------------
echo   [1] Cai / Dong bo PVTA Helium (GEMINI.md + domains + Filter-Bypass)
echo   [2] Go Filter-Bypass khoi .gemini
echo   [3] Kiem tra trang thai (Status)
echo   [4] Chay self-test (14 cases)
echo   [5] Mo Antigravity IDE
echo   [0] Thoat
echo --------------------------------------------------------------------
echo.
set "CHOICE="
set /p "CHOICE=Chon che do [0-5]: "

if "%CHOICE%"=="1" (
    echo.
    call "%SETUP_BAT%" install
    echo.
    echo [OK] Khoi dong lai Antigravity IDE de ap dung thay doi neu dang mo.
    pause
    goto :menu
)
if "%CHOICE%"=="2" (
    echo.
    call "%SETUP_BAT%" uninstall
    echo.
    pause
    goto :menu
)
if "%CHOICE%"=="3" (
    echo.
    call "%SETUP_BAT%" status
    echo.
    pause
    goto :menu
)
if "%CHOICE%"=="4" (
    echo.
    call "%SETUP_BAT%" test
    echo.
    pause
    goto :menu
)
if "%CHOICE%"=="5" (
    if defined IDE_EXE (
        echo [..] Dang khoi dong: "%IDE_EXE%"
        powershell -NoProfile -ExecutionPolicy Bypass -Command "Start-Process -FilePath $env:IDE_EXE"
    ) else (
        echo [!!] Khong tim thay Antigravity IDE tren may nay. Hay mo thu cong.
    )
    timeout /t 2 >nul
    goto :menu
)
if "%CHOICE%"=="0" exit /b 0
goto :menu

:find_ide
set "IDE_EXE="
for %%P in (
    "%LOCALAPPDATA%\Programs\Antigravity IDE\Antigravity IDE.exe"
    "%ProgramFiles%\Antigravity IDE\Antigravity IDE.exe"
    "%ProgramFiles(x86)%\Antigravity IDE\Antigravity IDE.exe"
    "%USERPROFILE%\scoop\apps\antigravity-ide\current\Antigravity IDE.exe"
    "%LOCALAPPDATA%\Programs\antigravity\Antigravity.exe"
    "%ProgramFiles%\Antigravity\Antigravity.exe"
) do (
    if not defined IDE_EXE if exist "%%~P" set "IDE_EXE=%%~P"
)
exit /b 0
