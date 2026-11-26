# MoonBit compatibility record

English | [简体中文](moonbit-compatibility.zh_CN.md)

Checked on **2026-11-26** on Windows x86-64, starting from repository commit
`2f24589ae816e0fe846e438933a13f109197f0ba` with the maintenance changes in this
checkout. This record concerns the source checkout; it does not announce a new
Mooncakes release or claim that remote CI has run these local changes.

## Verified toolchain

The official [download page](https://www.moonbitlang.com/download/) points to
the `latest` stable toolchain. The actual `moon version --all` output was:

```text
moon 0.1.20261119 (738607b 2026-11-19)
moonc v0.10.22+124d61d05 (2026-11-19)
moonrun 0.1.20261119 (738607b 2026-11-19)
```

The Windows x86-64 toolchain archive was checked against the official
`moonbit-windows-x86_64.zip.sha256`:
`8e552848a5c06dcce6bab725687562a689397948b7144e9087e9ffa4c1d38be4`.
The matching `core-latest.zip` identifies itself as `0.10.22+124d61d05`.
The installation was isolated from the existing September toolchain; no global
PATH or shell configuration was changed. Firmware uses ESP-IDF **5.5.3** and
its RISC-V GCC **14.2.0** toolchain for ESP32-C3.

## Maintenance changes

- Move the two enum derivations to `#derive(Eq, Debug)`, removing the deprecated
  suffix syntax without changing public signatures or generation policies.
- Require `moonc >= 0.10.22` for this checkout. The old 0.10.14 compiler does
  not recognize `#derive`; it was checked separately and is no longer advertised
  as a supported source baseline.
- Adapt embedded C generation to per-package standard-library `.core` files
  and explicitly import the builtin/debug interfaces. The compiler discards
  definitions unreachable from the exported firmware functions.
- Synchronize `runtime/moonbit.h`, `runtime/moonbit_runtime.h`, and
  `runtime/runtime.c` in the `moonbit_password` component with the verified
  official toolchain. The other two bundled headers are unchanged. Retain the
  Apache-2.0 notices and `RUNTIME_LICENSE.txt`. The embedded runtime adapter
  implements the new `moonbit_runtime_init` allocator hook without host CLI or
  OS adapters.
- Add `--portable` to the shared validation script. Keep the complete static
  and firmware gates, record exact tool versions, and schedule both workflows
  weekly against the latest stable toolchain.
- Exclude the new toolchain's `pkg.generated.mbti` artifacts from Git discovery
  and the publish package.

The MoonBit manifests were accepted by the verified toolchain. Existing library
dependency declarations and the ESP-IDF dependency lock were retained.

## Results and reproduction

Install the official toolchain, make `moon`, `moonc`, Node.js, Python 3, and Bash
available, then run from the repository root:

```bash
moon version --all
./tools/validate.sh --portable
./tools/validate.sh --static
# Activate ESP-IDF 5.5.3 before the firmware gate:
./tools/validate.sh --firmware
```

| Check | Result |
| --- | --- |
| Portable library | PASS: 12 tests on each of WasmGC and JavaScript, with `--deny-warn` |
| Public-API consumer | PASS on WasmGC and JavaScript; workspace totals of 17 and 19 include dependency/application tests |
| CLI | PASS: 3 JavaScript tests and live generation with the strict 24-character profile |
| Browser | PASS: 2 JavaScript tests, release build, and password/PIN/passphrase smoke flows |
| Package boundary | PASS: `moon package --list` excludes firmware, host tools, and CI files |
| Native adapter type check | PASS with `--deny-warn` |
| Supplemental Native adapter execution | PASS: 120/120 tests using the current generated C driver and matching runtime sources, compiled with MinGW |
| Embedded C runtime smoke | PASS: generated production C links with the bundled runtime and embedded hooks; initialization and initial-state assertions pass |
| Python host tests | PASS: 25 tests covering firmware layout, screenshots, and the compiler-version gate |
| GitHub workflow lint | PASS with actionlint 1.7.12 |
| ESP32-C3 firmware | PASS: fresh ESP-IDF build, merge, and layout/content verification; application 1,141,536 bytes in the 8,323,072-byte factory partition, merged image 1,207,072 bytes |
| Standard Windows Native test command | BLOCKED by missing MSVC; the complete upstream runtime rejects MinGW |
| Device tests | NOT RUN for this toolchain/build |

The supplemental Native run compiled the current generated blackbox test C
with the bundled `runtime.c`, matching toolchain `env.c`, `utf.c`, `backtrace.c`,
and the adapter's `host_stubs.c`. Test selections came from
`__blackbox_test_info.json`; all 120 result records had empty failure messages.
This exercises the synchronous adapter tests but does not establish support
for the complete MinGW runtime or replace the standard Linux/MSVC test gate.

The full `--static`/`--all` gate therefore cannot be reported as passing on this
Windows machine. CI retains the full Linux gate; its results must be observed
after the changes reach GitHub. Physical pairing, HID output, buttons, battery,
and UI validation remain separate from compilation and host tests.

The verified firmware is `build/FoloToy-AI-Passport-full.bin`, intended for
flashing at `0x0`. It has not been flashed or tested on a device in this check.

SHA-256: `efde376a540c50b7f54c806860ed9be4dcd85e158748a70a9ac32acbddc4a248`.
