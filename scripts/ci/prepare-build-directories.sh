#!/usr/bin/env bash
set -euo pipefail

mkdir -p \
  "${BUILD_ROOT}" \
  "${PREFIX}/bin" \
  "${PREFIX}/include" \
  "${PREFIX}/lib" \
  "${PREFIX}/sysroot/usr/include" \
  "${PREFIX}/sysroot/usr/lib" \
  "${PREFIX}/sysroot/lib"

# Uses all logical cores detected by nproc to maximize throughput.
BUILD_JOBS="$(nproc)"
test "${BUILD_JOBS}" -ge 1

{
  echo "BUILD_JOBS=${BUILD_JOBS}"
  echo "CMAKE_BUILD_PARALLEL_LEVEL=${BUILD_JOBS}"
  echo "NDK_HOME=${NDK_HOME}"
  echo "ANDROID_NDK_HOME=${NDK_HOME}"
  echo "PREFIX=${PREFIX}"
  echo "BUILD_ROOT=${BUILD_ROOT}"
} >> "${GITHUB_ENV}"

echo "=============================================="
echo "Available CPU workers: ${BUILD_JOBS}"
echo "LLVM compile/link job caps: not set"
echo "=============================================="
nproc
lscpu || true
