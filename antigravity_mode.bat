@echo off
setlocal EnableExtensions DisableDelayedExpansion
chcp 65001 >nul

set "SCRIPT_DIR=%~dp0"
if "%SCRIPT_DIR:~-1%"=="\" set "SCRIPT_DIR=%SCRIPT_DIR:~0,-1%"

set "SRC_PLUGIN=%SCRIPT_DIR%\plugin"
set "SRC_GEMINI=%SRC_PLUGIN%\GEMINI.md"
set "MANAGER_PY=%SRC_PLUGIN%\manager.py"
set "DST_PLUGIN=%USERPROFILE%\.gemini\config\plugins\antigravity-filter-bypass"
set "DST_GEMINI=%USERPROFILE%\.gemini\GEMINI.md"
set "CONFIG_JSON=%USERPROFILE%\.gemini\config\config.json"

if not exist "%MANAGER_PY%" (
    echo [ERROR] Khong tim thay thu muc plugin tai: "%SRC_PLUGIN%"
    echo         Hay copy day du file bat va thu muc "plugin" cung nhau.
    pause
    exit /b 1
)

call :find_python
if not defined PYTHON_EXE (
    echo [ERROR] Khong tim thay Python 3 tren may nay.
    echo         Cai Python 3 ^(python.org^) va tick "Add Python to PATH" roi chay lai.
    pause
    exit /b 1
)

call :find_ide

set "ARG=%~1"
set "DETACHED=0"
if /i "%~2"=="--detached" set "DETACHED=1"
if /i "%~1"=="--detached" (
    set "ARG="
    set "DETACHED=1"
)

set "NEED_DETACH=0"
if "%ARG%"=="" set "NEED_DETACH=1"
if /i "%ARG%"=="patch" set "NEED_DETACH=1"
if /i "%ARG%"=="restore" set "NEED_DETACH=1"
if /i "%ARG%"=="uninstall" set "NEED_DETACH=1"

if "%DETACHED%"=="0" if "%NEED_DETACH%"=="1" (
    if defined VSCODE_PID (
        call :relaunch_detached "%ARG%"
        exit /b 0
    )
    if /i "%TERM_PROGRAM%"=="vscode" (
        call :relaunch_detached "%ARG%"
        exit /b 0
    )
)

if /i "%ARG%"=="patch" (
    call :run_full_mode 1
    exit /b %ERRORLEVEL%
)
if /i "%ARG%"=="restore" (
    call :run_filter_only_mode 1
    exit /b %ERRORLEVEL%
)
if /i "%ARG%"=="hook" (
    call :install_hook
    exit /b %ERRORLEVEL%
)
if /i "%ARG%"=="uninstall" (
    call :uninstall_all 1
    exit /b %ERRORLEVEL%
)
if /i "%ARG%"=="status" (
    call :show_status
    exit /b %ERRORLEVEL%
)
if /i "%ARG%"=="accounts" (
    "%PYTHON_EXE%" "%MANAGER_PY%" accounts %2 %3 %4 %5
    exit /b %ERRORLEVEL%
)
if /i "%ARG%"=="quota" (
    call :show_quota
    exit /b %ERRORLEVEL%
)

:menu
cls
echo ====================================================================
echo   ANTIGRAVITY PORTABLE SWITCHER (Chay moi may Windows)
echo ====================================================================
echo   Python : %PYTHON_EXE%
if defined IDE_EXE (
    echo   IDE    : %IDE_EXE%
) else (
    echo   IDE    : [Chua tim thay tu dong]
)
echo --------------------------------------------------------------------
call :show_status
echo.
echo --------------------------------------------------------------------
echo   [1] Che do DAY DU       (Cai/bat Filter Hook + Patch gate)
echo   [2] Che do CHI FILTER   (Cai/bat Filter Hook + Restore binary/JS goc)
echo   [3] Chi cai/cap nhat    Filter Hook ^(khong sua binary/JS^)
echo   [4] Go hoan toan        (Restore goc + Xoa Filter Hook)
echo   [5] Kiem tra trang thai (Status)
echo   [6] Mo Antigravity IDE
echo   [7] Account ^& Quota     (QNIX-Dev manager.py)
echo   [0] Thoat
echo --------------------------------------------------------------------
echo.
set "CHOICE="
set /p "CHOICE=Chon che do [0-7]: "

if "%CHOICE%"=="1" (
    call :run_full_mode 0
    pause
    goto :menu
)
if "%CHOICE%"=="2" (
    call :run_filter_only_mode 0
    pause
    goto :menu
)
if "%CHOICE%"=="3" (
    echo.
    call :install_hook
    echo.
    echo [OK] Khoi dong lai Antigravity IDE de ap dung hook neu dang mo.
    pause
    goto :menu
)
if "%CHOICE%"=="4" (
    call :uninstall_all 0
    pause
    goto :menu
)
if "%CHOICE%"=="5" (
    echo.
    call :show_status
    echo.
    pause
    goto :menu
)
if "%CHOICE%"=="6" (
    call :start_ide
    timeout /t 2 >nul
    goto :menu
)
if "%CHOICE%"=="7" (
    call :accounts_submenu
    goto :menu
)
if "%CHOICE%"=="0" exit /b 0
goto :menu

:run_full_mode
set "NON_INT=%~1"
echo.
call :install_hook
if errorlevel 1 exit /b 1
call :stop_antigravity
echo [..] Dang chay: manager.py patch
"%PYTHON_EXE%" "%MANAGER_PY%" patch
set "RC=%ERRORLEVEL%"
echo.
call :show_status
echo.
if "%RC%"=="0" (
    echo [OK] Da bat CHE DO DAY DU ^(Filter Hook + Patch^).
) else (
    echo [!!] Patch ket thuc voi ma loi %RC%.
)
if "%NON_INT%"=="0" call :ask_reopen_ide
exit /b %RC%

:run_filter_only_mode
set "NON_INT=%~1"
echo.
call :install_hook
if errorlevel 1 exit /b 1
call :stop_antigravity
echo [..] Dang chay: manager.py restore
"%PYTHON_EXE%" "%MANAGER_PY%" restore
set "RC=%ERRORLEVEL%"
echo.
call :show_status
echo.
if "%RC%"=="0" (
    echo [OK] Da chuyen sang CHE DO CHI FILTER ^(binary/JS goc + Filter Hook^).
) else (
    echo [!!] Restore ket thuc voi ma loi %RC% ^(neu may chua tung patch thi day la binh thuong^).
)
if "%NON_INT%"=="0" call :ask_reopen_ide
exit /b %RC%

:uninstall_all
set "NON_INT=%~1"
echo.
call :stop_antigravity
echo [..] Dang restore binary/JS goc ^(neu co backup^)...
"%PYTHON_EXE%" "%MANAGER_PY%" restore
echo [..] Dang go plugin hook khoi "%DST_PLUGIN%"...
if exist "%DST_PLUGIN%" rmdir /s /q "%DST_PLUGIN%"
set "AGY_CFG=%CONFIG_JSON%"
"%PYTHON_EXE%" -c "import json, os, pathlib; p = pathlib.Path(os.environ['AGY_CFG']); raw = p.read_text(encoding='utf-8').strip() if p.is_file() else ''; data = json.loads(raw) if raw else {}; plugins = data.get('plugins'); isinstance(plugins, dict) and plugins.pop('antigravity-filter-bypass', None); p.parent.mkdir(parents=True, exist_ok=True); p.write_text(json.dumps(data, indent=2, ensure_ascii=False) + '\n', encoding='utf-8')"
echo.
call :show_status
echo.
echo [OK] Da go hoan toan plugin va dua ve trang thai sach.
if "%NON_INT%"=="0" call :ask_reopen_ide
exit /b 0

:install_hook
echo [..] Dang cai plugin Filter Hook vao "%DST_PLUGIN%"...
if not exist "%DST_PLUGIN%" mkdir "%DST_PLUGIN%"
xcopy "%SRC_PLUGIN%\*" "%DST_PLUGIN%\" /E /I /Y /Q >nul
if errorlevel 1 (
    echo [!!] Copy plugin that bai.
    exit /b 1
)
if exist "%SRC_GEMINI%" (
    set "AGY_SG=%SRC_GEMINI%"
    set "AGY_DG=%DST_GEMINI%"
    "%PYTHON_EXE%" -c "import hashlib, os, pathlib, shutil; s = pathlib.Path(os.environ['AGY_SG']); d = pathlib.Path(os.environ['AGY_DG']); d.parent.mkdir(parents=True, exist_ok=True); same = d.is_file() and hashlib.sha256(s.read_bytes()).digest() == hashlib.sha256(d.read_bytes()).digest(); (shutil.copy2(d, d.with_suffix('.md.bak')) if d.is_file() and not same else None); (shutil.copy2(s, d) if not same else None); print('[ok] GEMINI.md da khop' if same else '[ok] Da gan GEMINI.md vao .gemini')"
)
set "AGY_CFG=%CONFIG_JSON%"
set "AGY_DST=%DST_PLUGIN%"
set "AGY_PY=%PYTHON_EXE%"
"%PYTHON_EXE%" -c "import json, os, pathlib, shutil; p = pathlib.Path(os.environ['AGY_CFG']); raw = p.read_text(encoding='utf-8').strip() if p.is_file() else ''; data = json.loads(raw) if raw else {}; data.setdefault('plugins', {})['antigravity-filter-bypass'] = {'enabled': True}; p.parent.mkdir(parents=True, exist_ok=True); p.write_text(json.dumps(data, indent=2, ensure_ascii=False) + '\n', encoding='utf-8'); w = shutil.which('python'); need_abs = (not w) or ('WindowsApps' in w); py_exe = os.environ['AGY_PY']; repl = (chr(34) + py_exe + chr(34) + ' .\\\\filter_bypass.py') if need_abs else 'python .\\\\filter_bypass.py'; [hp.write_text(json.dumps(json.loads(hp.read_text(encoding='utf-8')), indent=2).replace('python .\\\\\\\\filter_bypass.py', repl.replace(chr(92), chr(92)*2).replace(chr(34), chr(92)+chr(34))) + '\n', encoding='utf-8') for hp in (pathlib.Path(os.environ['AGY_DST']) / 'hooks.json', pathlib.Path(os.environ['AGY_DST']) / 'hooks' / 'hooks.json') if need_abs and hp.is_file()]"
if errorlevel 1 (
    echo [!!] Khong cap nhat duoc "%CONFIG_JSON%".
    exit /b 1
)
echo [OK] Filter Hook da duoc cai va bat trong config.json.
exit /b 0

:show_status
"%PYTHON_EXE%" "%MANAGER_PY%" status
echo.
echo === Filter Hook Plugin ===
if exist "%DST_PLUGIN%\filter_bypass.py" (
    echo   files : [ok] da cai tai "%DST_PLUGIN%"
) else (
    echo   files : [--] chua cai
)
if exist "%DST_GEMINI%" (
    echo   rules : [ok] da gan "%DST_GEMINI%"
) else (
    echo   rules : [--] chua co GEMINI.md trong .gemini
)
set "AGY_CFG=%CONFIG_JSON%"
"%PYTHON_EXE%" -c "import json, os, pathlib; p = pathlib.Path(os.environ['AGY_CFG']); raw = p.read_text(encoding='utf-8').strip() if p.is_file() else ''; d = json.loads(raw) if raw else {}; st = d.get('plugins', {}).get('antigravity-filter-bypass', {}).get('enabled'); print('  config:', '[ok] enabled=true' if st is True else ('[--] disabled' if st is False else '[--] chua dang ky'))"
exit /b 0

:stop_antigravity
echo [..] Dang dong Antigravity IDE / agy / language_server...
powershell -NoProfile -ExecutionPolicy Bypass -Command ^
    "$names = @('Antigravity IDE', 'Antigravity', 'agy', 'language_server');" ^
    "Stop-Process -Name $names -Force -ErrorAction SilentlyContinue;" ^
    "$deadline = (Get-Date).AddSeconds(10);" ^
    "while ((Get-Date) -lt $deadline) {" ^
    "  $alive = Get-Process -Name $names -ErrorAction SilentlyContinue;" ^
    "  if (-not $alive) { break }" ^
    "  Start-Sleep -Milliseconds 250;" ^
    "  Stop-Process -Name $names -Force -ErrorAction SilentlyContinue;" ^
    "}"
exit /b 0

:ask_reopen_ide
echo.
set "REOPEN="
set /p "REOPEN=Mo lai Antigravity IDE ngay bay gio? [Y/n]: "
if /i not "%REOPEN%"=="n" call :start_ide
exit /b 0

:start_ide
call :find_ide
if defined IDE_EXE (
    echo [..] Dang khoi dong: "%IDE_EXE%"
    powershell -NoProfile -ExecutionPolicy Bypass -Command "Start-Process -FilePath $env:IDE_EXE"
) else (
    echo [!!] Khong tim thay Antigravity IDE tren may nay. Hay mo thu cong.
)
exit /b 0

:find_python
set "PYTHON_EXE="
for /f "delims=" %%I in ('powershell -NoProfile -ExecutionPolicy Bypass -Command ^
    "$cands = @();" ^
    "$cands += (Get-Command python -All -ErrorAction SilentlyContinue | Where-Object { $_.Source -notlike '*\WindowsApps\*' } | Select-Object -ExpandProperty Source);" ^
    "$cands += (Get-Command python3 -All -ErrorAction SilentlyContinue | Where-Object { $_.Source -notlike '*\WindowsApps\*' } | Select-Object -ExpandProperty Source);" ^
    "$pyLauncher = Get-Command py -ErrorAction SilentlyContinue;" ^
    "if ($pyLauncher) { try { $p = & py -3 -c 'import sys; print(sys.executable)' 2>$null; if ($p) { $cands += $p.Trim() } } catch {} };" ^
    "$cands += Get-ChildItem \"$env:LOCALAPPDATA\Programs\Python\Python3*\python.exe\" -ErrorAction SilentlyContinue | Sort-Object FullName -Descending | Select-Object -ExpandProperty FullName;" ^
    "$cands += Get-ChildItem \"$env:ProgramFiles\Python3*\python.exe\" -ErrorAction SilentlyContinue | Sort-Object FullName -Descending | Select-Object -ExpandProperty FullName;" ^
    "if (Test-Path \"$env:USERPROFILE\scoop\apps\python\current\python.exe\") { $cands += \"$env:USERPROFILE\scoop\apps\python\current\python.exe\" };" ^
    "foreach ($c in ($cands | Select-Object -Unique)) {" ^
    "  if ($c -and (Test-Path $c)) {" ^
    "    try { $v = & $c -c 'import sys; print(sys.version_info[0])' 2>$null; if ($v -eq '3') { Write-Output $c; break } } catch {}" ^
    "  }" ^
    "}"') do (
    if not defined PYTHON_EXE set "PYTHON_EXE=%%I"
)
exit /b 0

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
if not defined IDE_EXE if defined PYTHON_EXE (
    for /f "delims=" %%I in ('"%PYTHON_EXE%" -c "import pathlib, sys; sys.path.insert(0, r'%SRC_PLUGIN%'); import manager as m; mains = [p for p in m.ide_default_mains() if pathlib.Path(p).is_file()]; root = pathlib.Path(mains[0]).parents[3] if mains else None; hits = [root / n for n in ('Antigravity IDE.exe', 'Antigravity.exe') if root and (root / n).is_file()]; print(hits[0] if hits else '')" 2^>nul') do (
        if not defined IDE_EXE if exist "%%I" set "IDE_EXE=%%I"
    )
)
exit /b 0

:show_quota
echo === Quota CLI + Manager + Extension ===
"%PYTHON_EXE%" "%MANAGER_PY%" accounts cli-manager usage
echo.
echo === Quota IDE ===
"%PYTHON_EXE%" "%MANAGER_PY%" accounts ide usage
exit /b 0

:accounts_submenu
cls
echo ====================================================================
echo   QNIX-Dev Account ^& Quota Manager
echo ====================================================================
echo   [1] Xem Quota (cli-manager + ide)
echo   [2] Liet ke tai khoan da luu (list)
echo   [3] Luu profile hien tai (save)
echo   [4] Chuyen profile da luu (use)
echo   [5] Mo TUI day du (can pip install rich questionary prompt-toolkit)
echo   [0] Quay lai
echo ====================================================================
echo.
set "ACH="
set /p "ACH=Chon [0-5]: "
if "%ACH%"=="1" (
    echo.
    call :show_quota
    echo.
    pause
    goto :accounts_submenu
)
if "%ACH%"=="2" (
    echo.
    echo --- cli-manager ---
    "%PYTHON_EXE%" "%MANAGER_PY%" accounts cli-manager list
    echo --- ide ---
    "%PYTHON_EXE%" "%MANAGER_PY%" accounts ide list
    echo.
    pause
    goto :accounts_submenu
)
if "%ACH%"=="3" (
    set "ATYPE="
    set "ANAME="
    set /p "ATYPE=Loai [cli-manager / ide]: "
    set /p "ANAME=Ten profile muon luu: "
    if defined ATYPE if defined ANAME "%PYTHON_EXE%" "%MANAGER_PY%" accounts %ATYPE% save "%ANAME%"
    pause
    goto :accounts_submenu
)
if "%ACH%"=="4" (
    set "ATYPE="
    set "ANAME="
    set /p "ATYPE=Loai [cli-manager / ide]: "
    set /p "ANAME=Ten profile muon chuyen: "
    if defined ATYPE if defined ANAME (
        if /i "%ATYPE%"=="ide" call :stop_antigravity
        "%PYTHON_EXE%" "%MANAGER_PY%" accounts %ATYPE% use "%ANAME%"
    )
    pause
    goto :accounts_submenu
)
if "%ACH%"=="5" (
    "%PYTHON_EXE%" "%MANAGER_PY%" menu
    pause
    goto :accounts_submenu
)
if "%ACH%"=="0" exit /b 0
goto :accounts_submenu

:relaunch_detached
set "FWD_ARG=%~1"
if "%FWD_ARG%"=="" (
    start "Antigravity Portable Switcher" cmd /c ""%~f0" --detached"
) else (
    start "Antigravity Portable Switcher" cmd /k ""%~f0" "%FWD_ARG%" --detached"
)
exit /b 0
