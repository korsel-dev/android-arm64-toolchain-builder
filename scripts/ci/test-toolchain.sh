#!/usr/bin/env bash
set -uo pipefail

NDK_TC="${NDK_HOME}/toolchains/llvm/prebuilt/${NDK_HOST}"
READELF="${NDK_TC}/bin/llvm-readelf"
FAILED_TESTS=()

run_check() {
  local label="$1"
  shift
  echo "=== [TEST] ${label} ==="
  if "$@"; then
    echo "PASS: ${label}"
  else
    local rc=$?
    echo "::error::FAIL (${rc}): ${label}"
    FAILED_TESTS+=("${label}")
  fi
}

cat > "${BUILD_ROOT}/c-smoke.c" <<'C'
#include <stdbool.h>
#include <stdio.h>

int main(void) {
  bool ok = true;
  fputs("c-smoke\n", stderr);
  return ok ? 0 : 1;
}
C

run_check "C23 syntax-only" \
  "${NDK_TC}/bin/clang" \
  --target="aarch64-linux-android${ANDROID_API}" \
  --sysroot="${PREFIX}/sysroot" \
  -std=c23 \
  -fsyntax-only \
  "${BUILD_ROOT}/c-smoke.c"

run_check "C23 compile and link" \
  "${NDK_TC}/bin/clang" \
  --target="aarch64-linux-android${ANDROID_API}" \
  --sysroot="${PREFIX}/sysroot" \
  -B"${NDK_TC}/bin" \
  -std=c23 \
  -fuse-ld=lld \
  "${BUILD_ROOT}/c-smoke.c" \
  -o "${BUILD_ROOT}/c-smoke-android"

run_check "C23 ELF AArch64 check" \
  bash -c '
    if [[ ! -f "$2" ]]; then
      echo "Binary not generated: $2"
      exit 1
    fi
    HEADER="$("$1" -h "$2" 2>&1)"
    echo "${HEADER}" | grep -q "Machine:.*AArch64" || {
      echo "${HEADER}"
      exit 1
    }
  ' _ "${READELF}" "${BUILD_ROOT}/c-smoke-android"

cat > "${BUILD_ROOT}/cxx23-smoke.cpp" <<'CPP'
#include <expected>
#include <flat_map>
#include <print>
#include <span>
#include <string>

consteval int compile_time_value() { return 23; }
static_assert(compile_time_value() == 23);

int main() {
  std::expected<long, std::string> value{23};
  int data[] = {1, 2, 3};
  std::span<int> view(data);
  std::flat_map<int, int> pairs;
  pairs.emplace(1, 10);
  pairs.emplace(2, 20);
  std::print(stderr, "smoke: {}\n", pairs.at(2));
  return static_cast<int>(value.value() + view.size() + pairs.size());
}
CPP

run_check "C++23 syntax-only (headers: expected, flat_map, print, span)" \
  "${NDK_TC}/bin/clang++" \
  --target="aarch64-linux-android${ANDROID_API}" \
  --sysroot="${PREFIX}/sysroot" \
  -stdlib=libc++ \
  -std=c++23 \
  -fsyntax-only \
  "${BUILD_ROOT}/cxx23-smoke.cpp"

run_check "C++23 compile and link" \
  "${NDK_TC}/bin/clang++" \
  --target="aarch64-linux-android${ANDROID_API}" \
  --sysroot="${PREFIX}/sysroot" \
  -B"${NDK_TC}/bin" \
  -stdlib=libc++ \
  -std=c++23 \
  -fuse-ld=lld \
  "${BUILD_ROOT}/cxx23-smoke.cpp" \
  -o "${BUILD_ROOT}/cxx23-smoke-android"

run_check "C++23 ELF AArch64 check" \
  bash -c '
    if [[ ! -f "$2" ]]; then
      echo "Binary not generated: $2"
      exit 1
    fi
    HEADER="$("$1" -h "$2" 2>&1)"
    echo "${HEADER}" | grep -q "Machine:.*AArch64" || {
      echo "${HEADER}"
      exit 1
    }
  ' _ "${READELF}" "${BUILD_ROOT}/cxx23-smoke-android"

rm -f \
  "${BUILD_ROOT}/c-smoke.c" \
  "${BUILD_ROOT}/c-smoke-android" \
  "${BUILD_ROOT}/cxx23-smoke.cpp" \
  "${BUILD_ROOT}/cxx23-smoke-android"

if (( ${#FAILED_TESTS[@]} > 0 )); then
  echo "=============================================="
  echo "Failed checks (${#FAILED_TESTS[@]}):"
  printf ' - %s\n' "${FAILED_TESTS[@]}"
  echo "=============================================="
  exit 1
fi
