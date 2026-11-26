#!/usr/bin/env python3
"""Compile the MoonBit application core to portable C for ESP-IDF."""

from __future__ import annotations

import argparse
import os
from pathlib import Path
import shutil
import subprocess
import sys


PACKAGE = "zhangsan2000w-art/moonbit-securegen-folotoy"
SECUREGEN_PACKAGE = "zhangsan2000w-art/moonbit-securegen"


def moon_home(moonc: Path) -> Path:
    configured = os.environ.get("MOON_HOME")
    if configured:
        return Path(configured).expanduser().resolve()
    return moonc.resolve().parent.parent


def run(command: list[str], *, cwd: Path | None = None) -> None:
    rendered = " ".join(command)
    print(f"[moonbit-codegen] {rendered}")
    subprocess.run(command, check=True, cwd=cwd)


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--source-dir", type=Path, required=True)
    parser.add_argument("--securegen-dir", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()

    source_dir = args.source_dir.resolve()
    output = args.output.resolve()
    moonc_name = os.environ.get("MOONC", "moonc")
    moonc_found = shutil.which(moonc_name)
    if not moonc_found:
        print("error: moonc was not found on PATH", file=sys.stderr)
        return 2
    moonc = Path(moonc_found)
    home = moon_home(moonc)
    bundle = home / "lib" / "core" / "_build" / "native" / "release" / "bundle"
    # Current toolchains ship one .core per standard-library package rather
    # than a monolithic core.core. Link the bundled packages and let moonc
    # eliminate definitions unreachable from the exported firmware API.
    standard_cores = sorted(bundle.rglob("*.core"))
    required = [
        bundle / "prelude" / "prelude.mi",
        bundle / "builtin" / "builtin.mi",
        bundle / "debug" / "debug.mi",
    ]
    missing = [str(path) for path in required if not path.is_file()]
    if not standard_cores:
        missing.append(str(bundle / "**" / "*.core"))
    if missing:
        print("error: MoonBit native standard library is incomplete: " + ", ".join(missing), file=sys.stderr)
        return 2

    sources = sorted(
        path for path in source_dir.glob("*.mbt")
        if not path.name.endswith(("_test.mbt", "_wbtest.mbt"))
    )
    if not sources:
        print(f"error: no MoonBit sources found in {source_dir}", file=sys.stderr)
        return 2

    securegen_dir = args.securegen_dir.resolve()
    securegen_sources = sorted(
        path for path in securegen_dir.glob("*.mbt")
        if not path.name.endswith(("_test.mbt", "_wbtest.mbt"))
    )
    if not securegen_sources:
        print(f"error: no reusable MoonBit sources found in {securegen_dir}", file=sys.stderr)
        return 2

    output.parent.mkdir(parents=True, exist_ok=True)
    securegen_core = output.with_name("securegen.core")
    securegen_mi = securegen_core.with_suffix(".mi")
    core = output.with_suffix(".core")
    run([
        str(moonc), "build-package", *map(str, securegen_sources),
        "-o", str(securegen_core),
        "-pkg", SECUREGEN_PACKAGE,
        "-pkg-type", "library",
        "-std-path", str(bundle),
        "-i", f"{bundle / 'prelude' / 'prelude.mi'}:prelude",
        "-i", f"{bundle / 'builtin' / 'builtin.mi'}:moonbitlang/core/builtin",
        "-i", f"{bundle / 'debug' / 'debug.mi'}:debug",
        "-pkg-sources", f"{SECUREGEN_PACKAGE}:{securegen_dir}",
        "-target", "native",
        "-workspace-path", str(source_dir),
    ])
    run([
        str(moonc), "build-package", *map(str, sources),
        "-o", str(core),
        "-pkg", PACKAGE,
        "-pkg-type", "foreign_library",
        "-std-path", str(bundle),
        "-i", f"{bundle / 'prelude' / 'prelude.mi'}:prelude",
        "-i", f"{bundle / 'builtin' / 'builtin.mi'}:moonbitlang/core/builtin",
        "-i", f"{securegen_mi}:securegen",
        "-pkg-sources", f"{PACKAGE}:{source_dir}",
        "-pkg-sources", f"{SECUREGEN_PACKAGE}:{securegen_dir}",
        "-target", "native",
        "-workspace-path", str(source_dir),
    ])
    run([
        str(moonc), "link-core",
        *[str(path.relative_to(bundle)) for path in standard_cores],
        str(securegen_core),
        str(core),
        "-main", PACKAGE,
        "-o", str(output),
        "-pkg-config-path", str(source_dir / "moon.pkg"),
        "-pkg-sources", f"{PACKAGE}:{source_dir}",
        "-pkg-sources", f"{SECUREGEN_PACKAGE}:{securegen_dir}",
        "-pkg-sources", f"moonbitlang/core:{home / 'lib' / 'core'}",
        "-target", "native",
    ], cwd=bundle)
    core.unlink(missing_ok=True)
    core.with_suffix(".mi").unlink(missing_ok=True)
    securegen_core.unlink(missing_ok=True)
    securegen_mi.unlink(missing_ok=True)
    print(f"[moonbit-codegen] generated {output}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
