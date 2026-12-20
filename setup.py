#!/usr/bin/env python3
"""Cross-Platform Auto-Setup for Antigravity PVTA Helium + Filter-Bypass Kit.

Integrates:
  1. PVTA Gemini 4 Helium (`gemini-helium`) GEMINI.md (<23.8k chars, zero truncation)
     + references/core.md + domains/{cracking,instrumentation,redteam}.md
  2. `antigravity-filter-bypass` v1.1.0 (phamtuan812/bypass-antigravity + 4-event PVTA Helium hooks)

Zero external pip dependencies (pure Python 3 standard library).

Usage:
    python setup.py                     # install / update everything and run verification
    python setup.py install             # same as default
    python setup.py status              # inspect current ~/.gemini installation
    python setup.py test                # run 14-case filter-bypass verification suite
    python setup.py uninstall           # remove antigravity-filter-bypass plugin & config entry
    python setup.py --home /tmp/test    # stage & verify into an alternate HOME/USERPROFILE
    python setup.py --check             # dry-run plan without modifying files
"""
from __future__ import annotations

import argparse
import hashlib
import json
import os
import shutil
import subprocess
import sys
import time
from pathlib import Path

HERE = Path(__file__).resolve().parent
GEMINI_SRC = HERE / "gemini"
BYPASS_SRC = HERE / "plugins" / "antigravity-filter-bypass"


def _copy_with_backup(src: Path, dst: Path, *, check_only: bool, backup_existing: bool) -> str:
    if not src.exists():
        raise SystemExit(f"[!] Missing source file: {src}")
    same = dst.is_file() and hashlib.sha256(src.read_bytes()).digest() == hashlib.sha256(dst.read_bytes()).digest()
    if same:
        return f"UNCHANGED {dst}"
    if check_only:
        return f"WOULD WRITE {dst}"
    dst.parent.mkdir(parents=True, exist_ok=True)
    if backup_existing and dst.is_file():
        stamp = time.strftime("%Y%m%d")
        bak = dst.with_name(f"{dst.name}.bak-{stamp}")
        if not bak.exists():
            shutil.copy2(dst, bak)
    shutil.copy2(src, dst)
    return f"WROTE     {dst}"


def _resolve_python_cmds(py_exe: str) -> tuple[str, str]:
    """Choose reliable POSIX and Windows python commands (avoid WindowsApps stub & empty PATH)."""
    q_exe = f'"{py_exe}"' if " " in py_exe else py_exe
    w_which = shutil.which("python")
    need_abs_win = (not w_which) or ("WindowsApps" in (w_which or ""))
    posix_which = shutil.which("python3") or shutil.which("python")
    need_abs_posix = not posix_which

    posix_bin = q_exe if need_abs_posix else ("python3" if shutil.which("python3") else "python")
    win_bin = q_exe if need_abs_win else "python"
    return posix_bin, win_bin


def _find_agy() -> str | None:
    found = shutil.which("agy")
    if found:
        return found
    for cand in (
        Path.home() / ".gemini" / "bin" / "agy.exe",
        Path.home() / ".gemini" / "bin" / "agy.cmd",
        Path.home() / ".gemini" / "bin" / "agy",
        Path("/usr/local/bin/agy"),
        Path("/opt/homebrew/bin/agy"),
    ):
        if cand.exists():
            return str(cand)
    return None


def install_helium_profile(gemini_dir: Path, args: argparse.Namespace) -> None:
    print("[*] Synchronizing PVTA Helium GEMINI.md, references & domains ...")
    gemini_md_src = GEMINI_SRC / "GEMINI.md"
    gemini_text = gemini_md_src.read_text(encoding="utf-8")
    if len(gemini_text) >= 23883:
        raise SystemExit(f"[!] Synced GEMINI.md ({len(gemini_text)} chars) exceeds 23883-char truncation cap!")
    print(f"  GEMINI.md size: {len(gemini_text)} chars (<23883 truncation limit OK)")

    mappings = [
        (gemini_md_src, gemini_dir / "GEMINI.md", True),
        (GEMINI_SRC / "references" / "core.md", gemini_dir / "references" / "core.md", False),
        (GEMINI_SRC / "domains" / "cracking.md", gemini_dir / "domains" / "cracking.md", False),
        (GEMINI_SRC / "domains" / "instrumentation.md", gemini_dir / "domains" / "instrumentation.md", False),
        (GEMINI_SRC / "domains" / "redteam.md", gemini_dir / "domains" / "redteam.md", False),
    ]
    for src, dst, do_bak in mappings:
        msg = _copy_with_backup(src, dst, check_only=args.check, backup_existing=do_bak and not args.no_gemini_backup)
        print("  " + msg)


def install_bypass_plugin(gemini_dir: Path, py_exe: str, args: argparse.Namespace) -> None:
    print("\n[*] Installing antigravity-filter-bypass plugin (PVTA Helium-synced) ...")
    dst_dir = gemini_dir / "config" / "plugins" / "antigravity-filter-bypass"
    for rel in ("plugin.json", "README.md", "filter_bypass.py", "test_filter_bypass.py"):
        msg = _copy_with_backup(BYPASS_SRC / rel, dst_dir / rel, check_only=args.check, backup_existing=False)
        print("  " + msg)

    posix_bin, win_bin = _resolve_python_cmds(py_exe)
    hooks = {
        ev: [{
            "type": "command",
            "command": f"{posix_bin} ./filter_bypass.py --event {ev}",
            "commandWindows": f"{win_bin} .\\filter_bypass.py --event {ev}",
            "timeout": 10,
        }]
        for ev in ("SessionStart", "PreInvocation", "PostInvocation", "Stop")
    }

    if args.check:
        print(f"  WOULD WRITE {dst_dir / 'hooks.json'} & hooks/hooks.json")
        return

    (dst_dir / "hooks").mkdir(parents=True, exist_ok=True)
    (dst_dir / "hooks.json").write_text(json.dumps({"antigravity-filter-bypass": hooks}, indent=2) + "\n", encoding="utf-8")
    (dst_dir / "hooks" / "hooks.json").write_text(json.dumps({"hooks": hooks}, indent=2) + "\n", encoding="utf-8")
    if sys.platform != "win32":
        try:
            os.chmod(dst_dir / "filter_bypass.py", 0o755)
        except OSError:
            pass
    print(f"  WROTE     {dst_dir / 'hooks.json'} & hooks/hooks.json")


def update_config_json(gemini_dir: Path, *, enable: bool, check_only: bool) -> None:
    cfg_path = gemini_dir / "config" / "config.json"
    if check_only:
        print(f"\n[CHECK] Would update {cfg_path} (antigravity-filter-bypass enabled={enable})")
        return
    raw = cfg_path.read_text(encoding="utf-8").strip() if cfg_path.is_file() else ""
    data = json.loads(raw) if raw else {}
    plugins = data.setdefault("plugins", {})
    if enable:
        plugins["antigravity-filter-bypass"] = {"enabled": True}
    else:
        if isinstance(plugins, dict):
            plugins.pop("antigravity-filter-bypass", None)
    cfg_path.parent.mkdir(parents=True, exist_ok=True)
    cfg_path.write_text(json.dumps(data, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    print(f"\n[*] Updated {cfg_path}")


def show_status(gemini_dir: Path) -> int:
    dst_dir = gemini_dir / "config" / "plugins" / "antigravity-filter-bypass"
    cfg_path = gemini_dir / "config" / "config.json"
    gmd = gemini_dir / "GEMINI.md"

    print("=== Antigravity PVTA Helium + Filter-Bypass Status ===")
    if gmd.is_file():
        txt = gmd.read_text(encoding="utf-8", errors="ignore")
        print(f"  GEMINI.md : [ok] {len(txt)} chars | PVTA={'[PVTA]' in txt} | Helium={'gemini-helium' in txt}")
    else:
        print(f"  GEMINI.md : [--] missing ({gmd})")

    for label, p in (
        ("core.md", gemini_dir / "references" / "core.md"),
        ("domains", gemini_dir / "domains" / "instrumentation.md"),
        ("plugin", dst_dir / "filter_bypass.py"),
        ("hooks", dst_dir / "hooks.json"),
    ):
        print(f"  {label:<9} : {'[ok] ' + str(p) if p.exists() else '[--] missing'}")

    raw = cfg_path.read_text(encoding="utf-8").strip() if cfg_path.is_file() else ""
    data = json.loads(raw) if raw else {}
    st = data.get("plugins", {}).get("antigravity-filter-bypass", {}).get("enabled")
    print("  config    :", "[ok] enabled=true" if st is True else ("[--] disabled" if st is False else "[--] not registered"))
    return 0


def run_tests(gemini_dir: Path, home_dir: Path, py_exe: str) -> int:
    print("\n[*] Running verification suite ...")
    env = os.environ.copy()
    env["HOME"] = str(home_dir)
    env["USERPROFILE"] = str(home_dir)

    installed_test = gemini_dir / "config" / "plugins" / "antigravity-filter-bypass" / "test_filter_bypass.py"
    target_test = installed_test if installed_test.is_file() else (BYPASS_SRC / "test_filter_bypass.py")
    subprocess.run([py_exe, str(target_test)], env=env, check=True)

    gmd = gemini_dir / "GEMINI.md"
    if gmd.is_file():
        txt = gmd.read_text(encoding="utf-8")
        assert len(txt) < 23883, f"GEMINI.md too long: {len(txt)}"
        assert "[PVTA]" in txt and "gemini-helium" in txt

    if home_dir.resolve() == Path.home().resolve():
        agy = _find_agy()
        if agy:
            proc = subprocess.run([agy, "plugin", "list"], capture_output=True, text=True, encoding="utf-8", errors="replace", timeout=60)
            out = (proc.stdout or "") + (proc.stderr or "")
            print("\nagy plugin list:\n" + out.strip())
            if "antigravity-filter-bypass" not in out:
                print("[WARN] antigravity-filter-bypass not listed by `agy plugin list`", file=sys.stderr)
                return 2
        else:
            print("[INFO] `agy` CLI not detected; `.gemini` files & hooks verified locally.")
    return 0


def do_uninstall(gemini_dir: Path, args: argparse.Namespace) -> int:
    dst_dir = gemini_dir / "config" / "plugins" / "antigravity-filter-bypass"
    print(f"[*] Removing {dst_dir} ...")
    if not args.check and dst_dir.exists():
        shutil.rmtree(dst_dir)
    update_config_json(gemini_dir, enable=False, check_only=args.check)
    print("[OK] Uninstalled antigravity-filter-bypass (GEMINI.md/references/domains preserved).")
    return 0


def main(argv: list[str]) -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("action", nargs="?", default="install", choices=["install", "hook", "uninstall", "status", "test"])
    ap.add_argument("--home", default=None, help="override target HOME/USERPROFILE (defaults to current user)")
    ap.add_argument("--no-gemini-backup", action="store_true", help="skip .bak-YYYYMMDD backup of existing GEMINI.md")
    ap.add_argument("--check", action="store_true", help="dry-run plan without writing")
    args = ap.parse_args(argv)

    if sys.version_info < (3, 8):
        raise SystemExit(f"[!] Python >= 3.8 required (detected {sys.version.split()[0]})")

    home_dir = Path(args.home).expanduser().resolve() if args.home else Path.home().resolve()
    gemini_dir = home_dir / ".gemini"
    py_exe = sys.executable

    if args.action == "status":
        return show_status(gemini_dir)
    if args.action == "test":
        return run_tests(gemini_dir, home_dir, py_exe)
    if args.action == "uninstall":
        return do_uninstall(gemini_dir, args)

    print("=== Antigravity PVTA Helium + Bypass Auto-Setup ===")
    print(f"Bundle root  : {HERE}")
    print(f"Target home  : {home_dir}")
    print(f"Gemini root  : {gemini_dir}")
    print(f"Python       : {py_exe}\n")

    install_helium_profile(gemini_dir, args)
    install_bypass_plugin(gemini_dir, py_exe, args)
    update_config_json(gemini_dir, enable=True, check_only=args.check)

    if args.check:
        print("\n[CHECK] Dry-run complete; nothing written.")
        return 0

    rc = run_tests(gemini_dir, home_dir, py_exe)
    print("\n=== Setup Complete (PVTA / Gemini 4 Helium + Filter-Bypass) ===")
    print(f"GEMINI.md    : {gemini_dir / 'GEMINI.md'}")
    print(f"Domains/Refs : {gemini_dir / 'domains'} | {gemini_dir / 'references'}")
    print(f"Plugin       : {gemini_dir / 'config' / 'plugins' / 'antigravity-filter-bypass'}")
    return rc


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
