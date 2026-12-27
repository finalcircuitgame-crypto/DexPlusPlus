#!/usr/bin/env python3
"""Build the lightweight Dex++ loader; modules are fetched from the live main branch."""

from __future__ import annotations

import argparse
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent
HEADER_PATH = ROOT / "header.lua"
MAIN_PATH = ROOT / "main.lua"
MODULES_DIR = ROOT / "modules"
OUTPUT_PATH = ROOT / "loader.lua"
COMPATIBILITY_PATH = ROOT / "out.lua"

MODULE_LIST_PATTERN = re.compile(
    r"Main\.ModuleList\s*=\s*\{(.*?)\}",
    re.DOTALL,
)
MODULE_NAME_PATTERN = re.compile(r"""["']([A-Za-z_][A-Za-z0-9_]*)["']""")


def read_source(path: Path) -> str:
    if not path.is_file():
        raise SystemExit(f"Required source file is missing: {path.relative_to(ROOT)}")
    return path.read_text(encoding="utf-8")


def get_required_modules(main_source: str) -> list[str]:
    match = MODULE_LIST_PATTERN.search(main_source)
    if not match:
        raise SystemExit("Could not find Main.ModuleList in main.lua.")

    names = MODULE_NAME_PATTERN.findall(match.group(1))
    if not names:
        raise SystemExit("Main.ModuleList is empty or could not be parsed.")
    if len(names) != len(set(names)):
        raise SystemExit("Main.ModuleList contains duplicate module names.")
    return names


def build_loader() -> tuple[str, list[str]]:
    header = read_source(HEADER_PATH).lstrip("\ufeff")
    main_source = read_source(MAIN_PATH).lstrip("\ufeff")
    required_modules = get_required_modules(main_source)

    if not MODULES_DIR.is_dir():
        raise SystemExit("Required modules/ directory is missing.")

    available_modules = {
        path.stem: path
        for path in MODULES_DIR.glob("*.lua")
        if path.is_file()
    }
    missing_modules = [name for name in required_modules if name not in available_modules]
    if missing_modules:
        raise SystemExit(
            "Required modules are missing from modules/: " + ", ".join(missing_modules)
        )

    for name in required_modules:
        source = read_source(available_modules[name])
        if not source.strip():
            raise SystemExit(f"Module is empty: {name}.lua")

    # Deliberately do not embed modules here. The runtime fetches each module
    # from main with GitHub Raw/jsDelivr fallback, keeping the loader small.
    loader = header.rstrip() + "\n\n" + main_source.lstrip()

    if len(loader) < 50_000:
        raise SystemExit("Generated loader is unexpectedly small; refusing to write it.")
    if "local EmbeddedModules = {" in loader:
        raise SystemExit("Generated loader unexpectedly contains embedded modules.")

    return loader, required_modules


def build_compatibility_shim() -> str:
    # Preserve the old releases/latest/download/out.lua install URL without
    # shipping another monolithic bundle.
    return """-- Dex++ compatibility entrypoint (modular loader)
local loaderUrl = "https://github.com/finalcircuitgame-crypto/DexPlusPlus/releases/latest/download/loader.lua"
local source = game:HttpGet(loaderUrl, true)
local chunk, compileError = loadstring(source)
if type(chunk) ~= "function" then
    error("Dex++ loader could not be compiled: " .. tostring(compileError), 2)
end
return chunk()
"""


def main() -> int:
    parser = argparse.ArgumentParser(description="Build the modular Dex++ loader.")
    parser.add_argument(
        "--check",
        action="store_true",
        help="verify that loader.lua matches the current sources without rewriting it",
    )
    args = parser.parse_args()

    loader, required_modules = build_loader()
    compatibility_shim = build_compatibility_shim()

    if args.check:
        if not OUTPUT_PATH.is_file():
            print("loader.lua is missing. Run: python build.py", file=sys.stderr)
            return 1
        existing = OUTPUT_PATH.read_text(encoding="utf-8")
        if existing != loader:
            print("loader.lua is stale. Run: python build.py", file=sys.stderr)
            return 1
        if not COMPATIBILITY_PATH.is_file():
            print("out.lua compatibility shim is missing. Run: python build.py", file=sys.stderr)
            return 1
        existing_shim = COMPATIBILITY_PATH.read_text(encoding="utf-8")
        if existing_shim != compatibility_shim:
            print("out.lua compatibility shim is stale. Run: python build.py", file=sys.stderr)
            return 1
        print(
            f"loader.lua is up to date ({len(loader):,} characters; "
            f"{len(required_modules)} external modules); out.lua compatibility shim verified."
        )
        return 0

    with OUTPUT_PATH.open("w", encoding="utf-8", newline="\n") as output:
        output.write(loader)

    written = OUTPUT_PATH.read_text(encoding="utf-8")
    if written != loader:
        raise SystemExit("Generated loader read-back verification failed.")

    with COMPATIBILITY_PATH.open("w", encoding="utf-8", newline="\n") as output:
        output.write(compatibility_shim)
    written_shim = COMPATIBILITY_PATH.read_text(encoding="utf-8")
    if written_shim != compatibility_shim:
        raise SystemExit("Compatibility shim read-back verification failed.")

    print(
        f"Built loader.lua ({len(loader):,} characters; "
        f"{len(required_modules)} external modules) and out.lua compatibility shim "
        f"({len(compatibility_shim):,} characters)."
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
