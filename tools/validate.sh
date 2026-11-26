#!/usr/bin/env bash
set -euo pipefail

mode="${1:---all}"
repo_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
firmware_root="${repo_root}/examples/folotoy-ai-passport"
python_bin="${PYTHON:-}"

if [[ -z "${python_bin}" ]]; then
    if command -v python3 >/dev/null 2>&1 && python3 -c 'import sys' >/dev/null 2>&1; then
        python_bin="$(command -v python3)"
    elif command -v python >/dev/null 2>&1 && python -c 'import sys' >/dev/null 2>&1; then
        python_bin="$(command -v python)"
    else
        echo "ERROR: a working Python 3 interpreter is required." >&2
        exit 1
    fi
fi

usage() {
    echo "Usage: $0 [--all|--portable|--static|--firmware]" >&2
}

run_portable_checks() {
    "${python_bin}" tools/check_repo.py

    if ! command -v moon >/dev/null 2>&1; then
        echo "ERROR: moon is not available; install the MoonBit toolchain first." >&2
        return 1
    fi
    moon version --all
    "${python_bin}" tools/check_moonc_version.py
    moon check --target wasm-gc --deny-warn
    moon test \
        -p zhangsan2000w-art/moonbit-securegen \
        --target wasm-gc --release --deny-warn
    moon test \
        -p zhangsan2000w-art/moonbit-securegen \
        --target js --release --deny-warn
    moon -C examples/consumer test --target wasm-gc --release --deny-warn
    moon -C examples/consumer test --target js --release --deny-warn
    moon test \
        -p zhangsan2000w-art/moonbit-securegen/cmd/securegen \
        --target js --release --deny-warn
    moon run src/cmd/securegen \
        --target js --release -- --profile strict --length 24 >/dev/null
    moon test \
        -p zhangsan2000w-art/moonbit-securegen/cmd/web \
        --target js --release --deny-warn
    moon build --target js --release --deny-warn
    if ! command -v node >/dev/null 2>&1; then
        echo "ERROR: Node.js is required for the browser-consumer smoke test." >&2
        return 1
    fi
    node examples/web/smoke.mjs
    local package_files
    package_files="$(moon package --list)"
    if printf '%s\n' "${package_files}" \
        | grep -Eq '^(\.github|build|build-|examples[\\/]folotoy-ai-passport|tests|tools)[\\/]'; then
        echo "ERROR: publish package contains repository or firmware-only files." >&2
        printf '%s\n' "${package_files}" >&2
        return 1
    fi
    echo "Portable library and application checks: PASS"
}

run_static_checks() {
    local actionlint_bin

    run_portable_checks
    MOONBIT_NEW_NATIVE=0 moon -C "${firmware_root}/moonbit" check --target native --deny-warn
    MOONBIT_NEW_NATIVE=0 moon -C "${firmware_root}/moonbit" test --target native --release

    actionlint_bin="${ACTIONLINT_BIN:-}"
    if [[ -z "${actionlint_bin}" ]]; then
        actionlint_bin="$(command -v actionlint || true)"
    fi
    if [[ -z "${actionlint_bin}" || ! -x "${actionlint_bin}" ]]; then
        actionlint_bin="$(./tools/install-actionlint.sh)"
    fi
    "${actionlint_bin}" -color .github/workflows/*.yml

    # ui_pixel_math / demo_navigation 的纯逻辑已经并入 MoonBit 核心，由上面的
    # moon test 覆盖；C 侧不再保留只跑这两块逻辑的主机测试。
    PYTHONDONTWRITEBYTECODE=1 "${python_bin}" tests/test_verify_firmware.py
    PYTHONDONTWRITEBYTECODE=1 "${python_bin}" tests/test_screenshot_convert.py
    PYTHONDONTWRITEBYTECODE=1 "${python_bin}" tests/test_check_moonc_version.py
    echo "Host tests: PASS"
}

run_firmware_checks() (
    local validation_build_dir
    local idf_args=()

    if ! command -v idf.py >/dev/null 2>&1; then
        echo "ERROR: idf.py is not available; activate ESP-IDF 5.5.3 first." >&2
        return 1
    fi

    moon version --all
    "${python_bin}" "${repo_root}/tools/check_moonc_version.py"

    if [[ "${IDF_NO_CCACHE:-0}" == "1" ]]; then
        idf_args+=(--no-ccache)
    fi

    validation_build_dir="$(mktemp -d /tmp/ai-passport-firmware.XXXXXX)"
    trap 'case "${validation_build_dir}" in /tmp/ai-passport-firmware.*) rm -rf -- "${validation_build_dir}" ;; esac' EXIT

    cd "${firmware_root}"
    SDKCONFIG_DEFAULTS="${firmware_root}/sdkconfig.defaults" \
        idf.py "${idf_args[@]}" -B "${validation_build_dir}" \
        -D "SDKCONFIG=${validation_build_dir}/sdkconfig" build
    idf.py "${idf_args[@]}" -B "${validation_build_dir}" merge-bin \
        -o "${validation_build_dir}/FoloToy-AI-Passport-full.bin"
    "${python_bin}" "${repo_root}/tools/verify_firmware.py" "${validation_build_dir}"
    mkdir -p "${repo_root}/build"
    install -m 0644 \
        "${validation_build_dir}/FoloToy-AI-Passport-full.bin" \
        "${repo_root}/build/FoloToy-AI-Passport-full.bin"
    echo "Firmware build: PASS"
)

cd "${repo_root}"
case "${mode}" in
    --all)
        run_static_checks
        run_firmware_checks
        ;;
    --static)
        run_static_checks
        ;;
    --portable)
        run_portable_checks
        ;;
    --firmware)
        run_firmware_checks
        ;;
    *)
        usage
        exit 2
        ;;
esac
