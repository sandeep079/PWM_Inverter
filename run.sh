#!/usr/bin/env bash
# run.sh — configure, build, and produce .hex/.bin for PWM_INVERTER
# Usage:
#   ./run.sh          # incremental build
#   ./run.sh clean    # wipe build dir and rebuild from scratch

set -e  # exit on first error

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BUILD_DIR="${PROJECT_DIR}/build"
TARGET_NAME="PWM_INVERTER"

cd "${PROJECT_DIR}"

if [[ "$1" == "clean" ]]; then
    echo "==> Clean requested, removing old build artifacts"
    rm -rf "${BUILD_DIR}" CMakeCache.txt CMakeFiles build.ninja
fi

if [[ ! -d "${BUILD_DIR}" ]]; then
    echo "==> Creating build directory"
    mkdir -p "${BUILD_DIR}"
fi

cd "${BUILD_DIR}"

echo "==> Configuring (CMake + Ninja)"
cmake -G Ninja ..

echo "==> Building"
ninja

echo "==> Generating .hex and .bin"
arm-none-eabi-objcopy -O ihex "${TARGET_NAME}" "${TARGET_NAME}.hex"
arm-none-eabi-objcopy -O binary "${TARGET_NAME}" "${TARGET_NAME}.bin"

echo "==> Size report"
arm-none-eabi-size "${TARGET_NAME}"

echo "==> Done. Artifacts in ${BUILD_DIR}:"
echo "      ${TARGET_NAME}      (elf)"
echo "      ${TARGET_NAME}.hex"
echo "      ${TARGET_NAME}.bin"