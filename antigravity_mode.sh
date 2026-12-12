#!/usr/bin/env bash
set -u

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SRC_PLUGIN="${SCRIPT_DIR}/plugin"
SRC_GEMINI="${SRC_PLUGIN}/GEMINI.md"
FILTER_PY="${SRC_PLUGIN}/filter_bypass.py"
TEST_PY="${SRC_PLUGIN}/test_filter_bypass.py"
DST_PLUGIN="${HOME}/.gemini/config/plugins/antigravity-filter-bypass"
DST_GEMINI="${HOME}/.gemini/GEMINI.md"
CONFIG_JSON="${HOME}/.gemini/config/config.json"

if [[ ! -f "${FILTER_PY}" ]]; then
    echo "[ERROR] Khong tim thay thu muc plugin tai: ${SRC_PLUGIN}"
    echo "        Hay copy day du script va thu muc \"plugin\" cung nhau."
    exit 1
fi

PYTHON_EXE=""
find_python() {
    local cand=""
    local -a cands=()

    for name in python3 python; do
        if command -v "${name}" >/dev/null 2>&1; then
            cands+=("$(command -v "${name}")")
        fi
    done

    cands+=(
        "/opt/homebrew/bin/python3"
        "/usr/local/bin/python3"
        "/Library/Frameworks/Python.framework/Versions/Current/bin/python3"
        "/usr/bin/python3"
    )

    if [[ -d "${HOME}/.pyenv/shims" ]]; then
        cands+=("${HOME}/.pyenv/shims/python3" "${HOME}/.pyenv/shims/python")
    fi

    for f in /Library/Frameworks/Python.framework/Versions/*/bin/python3; do
        [[ -e "${f}" ]] && cands+=("${f}")
    done

    for cand in "${cands[@]}"; do
        [[ -x "${cand}" ]] || continue
        local ver=""
        ver="$("${cand}" -c 'import sys; print(sys.version_info[0])' 2>/dev/null || true)"
        if [[ "${ver}" == "3" ]]; then
            PYTHON_EXE="${cand}"
            return 0
        fi
    done
    return 1
}

IDE_APP=""
find_ide() {
    local -a apps=(
        "/Applications/Antigravity IDE.app"
        "/Applications/Antigravity.app"
        "${HOME}/Applications/Antigravity IDE.app"
        "${HOME}/Applications/Antigravity.app"
    )
    local app=""
    for app in "${apps[@]}"; do
        if [[ -d "${app}" ]]; then
            IDE_APP="${app}"
            return 0
        fi
    done
    IDE_APP=""
    return 1
}

install_hook() {
    echo "[..] Dang cai Filter Hook vao \"${DST_PLUGIN}\"..."
    mkdir -p "${DST_PLUGIN}/hooks"
    cp -f "${SRC_PLUGIN}/filter_bypass.py" "${DST_PLUGIN}/filter_bypass.py" || return 1
    cp -f "${SRC_PLUGIN}/hooks.json" "${DST_PLUGIN}/hooks.json" || return 1
    cp -f "${SRC_PLUGIN}/hooks/hooks.json" "${DST_PLUGIN}/hooks/hooks.json" || return 1
    cp -f "${SRC_PLUGIN}/plugin.json" "${DST_PLUGIN}/plugin.json" || return 1
    if [[ -f "${SRC_PLUGIN}/test_filter_bypass.py" ]]; then
        cp -f "${SRC_PLUGIN}/test_filter_bypass.py" "${DST_PLUGIN}/test_filter_bypass.py"
    fi
    chmod +x "${DST_PLUGIN}/filter_bypass.py" 2>/dev/null || true

    if [[ -f "${SRC_GEMINI}" ]]; then
        AGY_SG="${SRC_GEMINI}" AGY_DG="${DST_GEMINI}" "${PYTHON_EXE}" - <<'PY'
import hashlib
import os
import pathlib
import shutil

s = pathlib.Path(os.environ["AGY_SG"])
d = pathlib.Path(os.environ["AGY_DG"])
d.parent.mkdir(parents=True, exist_ok=True)
same = d.is_file() and hashlib.sha256(s.read_bytes()).digest() == hashlib.sha256(d.read_bytes()).digest()
if d.is_file() and not same:
    shutil.copy2(d, d.with_suffix(".md.bak"))
if not same:
    shutil.copy2(s, d)
print("[ok] GEMINI.md da khop" if same else "[ok] Da gan GEMINI.md vao .gemini")
PY
    fi

    AGY_CFG="${CONFIG_JSON}" AGY_DST="${DST_PLUGIN}" AGY_PY="${PYTHON_EXE}" "${PYTHON_EXE}" - <<'PY'
import json
import os
import pathlib
import shlex

cfg_path = pathlib.Path(os.environ["AGY_CFG"])
raw = cfg_path.read_text(encoding="utf-8").strip() if cfg_path.is_file() else ""
data = json.loads(raw) if raw else {}
data.setdefault("plugins", {})["antigravity-filter-bypass"] = {"enabled": True}
cfg_path.parent.mkdir(parents=True, exist_ok=True)
cfg_path.write_text(json.dumps(data, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")

py_exe = os.environ["AGY_PY"]
cmd_str = f"{shlex.quote(py_exe)} ./filter_bypass.py"
dst_dir = pathlib.Path(os.environ["AGY_DST"])
for hp in (dst_dir / "hooks.json", dst_dir / "hooks" / "hooks.json"):
    if not hp.is_file():
        continue
    hdata = json.loads(hp.read_text(encoding="utf-8"))
    for root_val in hdata.values():
        if not isinstance(root_val, dict):
            continue
        for entries in root_val.values():
            if not isinstance(entries, list):
                continue
            for entry in entries:
                if isinstance(entry, dict) and "command" in entry:
                    entry["command"] = cmd_str
    hp.write_text(json.dumps(hdata, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
PY
    if [[ $? -ne 0 ]]; then
        echo "[!!] Khong cap nhat duoc \"${CONFIG_JSON}\"."
        return 1
    fi
    echo "[OK] Filter Hook da duoc cai va bat trong config.json."
    return 0
}

uninstall_hook() {
    echo "[..] Dang go Filter Hook khoi \"${DST_PLUGIN}\"..."
    if [[ -d "${DST_PLUGIN}" ]]; then
        rm -rf "${DST_PLUGIN}"
    fi
    AGY_CFG="${CONFIG_JSON}" "${PYTHON_EXE}" - <<'PY'
import json
import os
import pathlib

cfg_path = pathlib.Path(os.environ["AGY_CFG"])
raw = cfg_path.read_text(encoding="utf-8").strip() if cfg_path.is_file() else ""
data = json.loads(raw) if raw else {}
plugins = data.get("plugins")
if isinstance(plugins, dict):
    plugins.pop("antigravity-filter-bypass", None)
cfg_path.parent.mkdir(parents=True, exist_ok=True)
cfg_path.write_text(json.dumps(data, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
PY
    echo "[OK] Da go Filter Hook va xoa khoi config.json."
    return 0
}

show_status() {
    echo "=== Filter Hook Plugin ==="
    if [[ -f "${DST_PLUGIN}/filter_bypass.py" ]]; then
        echo "  files : [ok] da cai tai \"${DST_PLUGIN}\""
    else
        echo "  files : [--] chua cai"
    fi
    if [[ -f "${DST_PLUGIN}/hooks.json" ]]; then
        echo "  hooks : [ok] hooks.json san sang"
    else
        echo "  hooks : [--] thieu hooks.json"
    fi
    if [[ -f "${DST_GEMINI}" ]]; then
        echo "  rules : [ok] da gan \"${DST_GEMINI}\""
    else
        echo "  rules : [--] chua co GEMINI.md trong .gemini"
    fi
    AGY_CFG="${CONFIG_JSON}" "${PYTHON_EXE}" - <<'PY'
import json
import os
import pathlib

p = pathlib.Path(os.environ["AGY_CFG"])
raw = p.read_text(encoding="utf-8").strip() if p.is_file() else ""
d = json.loads(raw) if raw else {}
st = d.get("plugins", {}).get("antigravity-filter-bypass", {}).get("enabled")
if st is True:
    print("  config: [ok] enabled=true")
elif st is False:
    print("  config: [--] disabled")
else:
    print("  config: [--] chua dang ky")
PY
}

run_tests() {
    if [[ -f "${TEST_PY}" ]]; then
        "${PYTHON_EXE}" "${TEST_PY}"
        return $?
    fi
    echo "[!!] Khong tim thay \"${TEST_PY}\""
    return 1
}

start_ide() {
    find_ide || true
    if [[ -n "${IDE_APP}" ]]; then
        echo "[..] Dang khoi dong: \"${IDE_APP}\""
        if command -v open >/dev/null 2>&1; then
            open -a "${IDE_APP}"
        else
            echo "[!!] Lenh 'open' chi co tren macOS."
        fi
    else
        echo "[!!] Khong tim thay Antigravity IDE.app trong /Applications. Hay mo thu cong."
    fi
}

pause_prompt() {
    echo ""
    read -r -p "Nhan Enter de tiep tuc..." _
}

if ! find_python; then
    echo "[ERROR] Khong tim thay Python 3 tren may nay."
    echo "        MacBook: cai qua 'brew install python' hoac python.org, hoac 'xcode-select --install'."
    exit 1
fi
find_ide || true

ARG="${1:-}"
case "${ARG}" in
    install|hook)
        install_hook
        exit $?
        ;;
    uninstall)
        uninstall_hook
        exit $?
        ;;
    status)
        show_status
        exit $?
        ;;
    test)
        run_tests
        exit $?
        ;;
    "")
        ;;
    *)
        echo "Cach dung: $0 [install|hook|uninstall|status|test]"
        exit 1
        ;;
esac

while true; do
    clear 2>/dev/null || true
    echo "===================================================================="
    echo "  ANTIGRAVITY FILTER HOOK INSTALLER (macOS / Linux - Filter-Only)"
    echo "===================================================================="
    echo "  Python : ${PYTHON_EXE}"
    if [[ -n "${IDE_APP}" ]]; then
        echo "  IDE    : ${IDE_APP}"
    else
        echo "  IDE    : [Chua tim thay tu dong]"
    fi
    echo "--------------------------------------------------------------------"
    show_status
    echo ""
    echo "--------------------------------------------------------------------"
    echo "  [1] Cai / Cap nhat Filter Hook (antigravity-filter-bypass)"
    echo "  [2] Go Filter Hook khoi .gemini"
    echo "  [3] Kiem tra trang thai (Status)"
    echo "  [4] Chay self-test (test_filter_bypass.py)"
    echo "  [5] Mo Antigravity IDE"
    echo "  [0] Thoat"
    echo "--------------------------------------------------------------------"
    echo ""
    read -r -p "Chon che do [0-5]: " CHOICE
    case "${CHOICE}" in
        1)
            echo ""
            install_hook
            echo ""
            echo "[OK] Khoi dong lai Antigravity IDE de ap dung hook neu dang mo."
            pause_prompt
            ;;
        2)
            echo ""
            uninstall_hook
            pause_prompt
            ;;
        3)
            echo ""
            show_status
            pause_prompt
            ;;
        4)
            echo ""
            run_tests
            pause_prompt
            ;;
        5)
            start_ide
            sleep 1
            ;;
        0)
            exit 0
            ;;
        *)
            ;;
    esac
done
