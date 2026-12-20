@echo off
setlocal EnableExtensions
chcp 65001 >nul 2>&1

set "SCRIPT_DIR=%~dp0"
set "SETUP_PY=%SCRIPT_DIR%setup.py"

if not exist "%SETUP_PY%" (
    echo [!] Missing setup.py in %SCRIPT_DIR%
    exit /b 1
)

set "PY_RUN="
where python >nul 2>&1 && (
    python -c "import sys; raise SystemExit(0 if sys.version_info >= (3, 8) else 1)" >nul 2>&1 && set "PY_RUN=python"
)
if not defined PY_RUN (
    where py >nul 2>&1 && (
        py -3 -c "import sys; raise SystemExit(0 if sys.version_info >= (3, 8) else 1)" >nul 2>&1 && set "PY_RUN=py -3"
    )
)
if not defined PY_RUN (
    for %%P in (
        "%LocalAppData%\Programs\Python\Python313\python.exe"
        "%LocalAppData%\Programs\Python\Python312\python.exe"
        "%LocalAppData%\Programs\Python\Python311\python.exe"
        "%LocalAppData%\Programs\Python\Python310\python.exe"
        "%ProgramFiles%\Python313\python.exe"
        "%ProgramFiles%\Python312\python.exe"
        "%ProgramFiles%\Python311\python.exe"
    ) do (
        if exist %%P (
            set "PY_RUN="%%~P""
            goto :found_py
        )
    )
)

:found_py
if not defined PY_RUN (
    echo [!] Python 3.8+ not found. Install Python 3 from https://www.python.org/downloads/
    pause
    exit /b 1
)

echo [*] Using Python: %PY_RUN%
%PY_RUN% -B "%SETUP_PY%" %*
set "RC=%ERRORLEVEL%"
if NOT "%RC%"=="0" (
    echo [!] Setup exited with code %RC%.
)

:maybe_pause
if "%AGY_NO_PAUSE%"=="1" exit /b %RC%
if "%~1" NEQ "" exit /b %RC%
echo %CMDCMDLINE% | findstr /i /c:"/c \"\"%~f0\"\"" >nul 2>&1
if %errorlevel%==0 pause
exit /b %RC%
