#!/usr/bin/env bash
set -u

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SETUP_SH="${SCRIPT_DIR}/setup.sh"

if [ $# -gt 0 ]; then
    exec bash "${SETUP_SH}" "$@"
fi

IDE_APP=""
for app in "/Applications/Antigravity IDE.app" "/Applications/Antigravity.app" "${HOME}/Applications/Antigravity IDE.app" "${HOME}/Applications/Antigravity.app"; do
    if [ -d "$app" ]; then
        IDE_APP="$app"
        break
    fi
done

while true; do
    clear 2>/dev/null || true
    echo "===================================================================="
    echo "  ANTIGRAVITY PVTA HELIUM + BYPASS MANAGER (macOS / Linux)"
    echo "===================================================================="
    if [ -n "$IDE_APP" ]; then
        echo "  IDE    : $IDE_APP"
    else
        echo "  IDE    : [Chua tim thay tu dong]"
    fi
    echo "--------------------------------------------------------------------"
    bash "${SETUP_SH}" status || true
    echo "--------------------------------------------------------------------"
    echo "  [1] Cai / Dong bo PVTA Helium (GEMINI.md + domains + Filter-Bypass)"
    echo "  [2] Go Filter-Bypass khoi .gemini"
    echo "  [3] Kiem tra trang thai (Status)"
    echo "  [4] Chay self-test (14 cases)"
    echo "  [5] Mo Antigravity IDE"
    echo "  [0] Thoat"
    echo "--------------------------------------------------------------------"
    echo ""
    read -r -p "Chon che do [0-5]: " CHOICE || exit 0
    case "${CHOICE}" in
        1) echo ""; bash "${SETUP_SH}" install; echo ""; read -r -p "Nhan Enter de tiep tuc..." _ ;;
        2) echo ""; bash "${SETUP_SH}" uninstall; echo ""; read -r -p "Nhan Enter de tiep tuc..." _ ;;
        3) echo ""; bash "${SETUP_SH}" status; echo ""; read -r -p "Nhan Enter de tiep tuc..." _ ;;
        4) echo ""; bash "${SETUP_SH}" test; echo ""; read -r -p "Nhan Enter de tiep tuc..." _ ;;
        5)
            if [ -n "$IDE_APP" ] && command -v open >/dev/null 2>&1; then
                open -a "$IDE_APP"
            else
                echo "[!!] Hay mo Antigravity IDE thu cong."
            fi
            sleep 1
            ;;
        0) exit 0 ;;
        *) ;;
    esac
done
