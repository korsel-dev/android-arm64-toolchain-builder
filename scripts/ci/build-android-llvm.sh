#!/usr/bin/env bash
set -euo pipefail

ccache --max-size=8G

TOOLCHAIN_FILE="${NDK_HOME}/build/cmake/android.toolchain.cmake"
NATIVE_TOOLS="${BUILD_ROOT}/host/bin"
TARGET_RPATH='$ORIGIN/../lib'
BUILD_DIR="${BUILD_ROOT}/android-llvm"

CANDIDATE_COMPONENTS=(
  "clang"
  "clang-repl"
  "clangd"
  "clang-format"
  "clang-tidy"
  "clang-scan-deps"
  "lld"
  "lldb-server"
  "llvm-ar"
  "llvm-ranlib"
  "llvm-strip"
  "llvm-nm"
  "llvm-objcopy"
  "llvm-objdump"
  "llvm-readelf"
  "llvm-readobj"
  "llvm-symbolizer"
  "llvm-addr2line"
  "clang-resource-headers"
  "LLVM"
)

COMMON_CMAKE_ARGS=(
  -S llvm-project/llvm
  -B "${BUILD_DIR}"
  -G Ninja
  -DCMAKE_TOOLCHAIN_FILE="${TOOLCHAIN_FILE}"
  -DCMAKE_C_COMPILER_LAUNCHER=ccache
  -DCMAKE_CXX_COMPILER_LAUNCHER=ccache
  -DANDROID_ABI=arm64-v8a
  -DANDROID_PLATFORM="android-${ANDROID_API}"
  -DANDROID_STL=c++_shared
  -DANDROID_ALLOW_UNDEFINED_SYMBOLS=ON
  -DCMAKE_BUILD_TYPE=MinSizeRel
  -DCMAKE_INSTALL_PREFIX="${PREFIX}"
  -DCMAKE_INSTALL_BINDIR=bin
  -DCMAKE_INSTALL_LIBDIR=lib
  -DCMAKE_INSTALL_INCLUDEDIR=include
  -DCMAKE_INSTALL_RPATH="${TARGET_RPATH}"
  -DCMAKE_INSTALL_RPATH_USE_LINK_PATH=OFF
  -DLLVM_ENABLE_PROJECTS='clang;clang-tools-extra;lld;lldb'
  -DLLVM_TARGETS_TO_BUILD=AArch64
  -DLLVM_HOST_TRIPLE=aarch64-unknown-linux-android
  -DLLVM_DEFAULT_TARGET_TRIPLE="aarch64-linux-android${ANDROID_API}"
  -DLLVM_NATIVE_TOOL_DIR="${NATIVE_TOOLS}"
  -DLLVM_BUILD_TOOLS=ON
  -DCLANG_BUILD_TOOLS=ON
  -DLLVM_INSTALL_UTILS=OFF
  -DLLVM_BUILD_LLVM_DYLIB=ON
  -DLLVM_LINK_LLVM_DYLIB=ON
  -DCLANG_LINK_CLANG_DYLIB=ON
  -DLLVM_ENABLE_PIC=ON
  -DLLVM_ENABLE_RTTI=ON
  -DLLVM_ENABLE_EH=ON
  -DLLVM_ENABLE_ASSERTIONS=OFF
  -DLLVM_INCLUDE_TESTS=OFF
  -DLLVM_INCLUDE_EXAMPLES=OFF
  -DLLVM_INCLUDE_BENCHMARKS=OFF
  -DLLVM_INCLUDE_DOCS=OFF
  -DCLANG_INCLUDE_TESTS=OFF
  -DCLANG_BUILD_EXAMPLES=OFF
  -DCLANG_ENABLE_STATIC_ANALYZER=OFF
  -DCLANG_TOOLS_EXTRA_INCLUDE_TESTS=OFF
  -DLLDB_INCLUDE_TESTS=OFF
  -DLLDB_ENABLE_PYTHON=OFF
  -DLLDB_ENABLE_LIBEDIT=OFF
  -DLLDB_ENABLE_CURSES=OFF
  -DLLDB_ENABLE_LIBXML2=OFF
  -DLLDB_ENABLE_LUA=OFF
  -DLLVM_ENABLE_ZLIB=ON
  -DLLVM_ENABLE_ZSTD=OFF
  -DLLVM_ENABLE_LIBXML2=OFF
  -DLLVM_ENABLE_TERMINFO=OFF
  -DLLVM_ENABLE_LIBEDIT=OFF
  -DLLVM_ENABLE_FFI=OFF
)

# 1. Initial configuration to generate the Ninja target graph.
cmake "${COMMON_CMAKE_ARGS[@]}"

# 2. Query available Ninja targets and filter candidate components.
AVAILABLE_NINJA_TARGETS="$(ninja -C "${BUILD_DIR}" -t targets all | cut -d: -f1 | sort -u)"

VALIDATED_COMPONENTS=()
for comp in "${CANDIDATE_COMPONENTS[@]}"; do
  if grep -qx "install-${comp}" <<< "${AVAILABLE_NINJA_TARGETS}" || grep -qx "${comp}" <<< "${AVAILABLE_NINJA_TARGETS}"; then
    VALIDATED_COMPONENTS+=("${comp}")
    echo "Validated target component: ${comp}"
  else
    echo "::warning::Target component '${comp}' not found in Ninja graph; skipping from LLVM_DISTRIBUTION_COMPONENTS"
  fi
done

if (( ${#VALIDATED_COMPONENTS[@]} == 0 )); then
  echo "::error::No valid distribution components were found in Ninja."
  exit 1
fi

DISTRIBUTION_COMPONENTS="$(IFS=';'; echo "${VALIDATED_COMPONENTS[*]}")"
echo "Using LLVM_DISTRIBUTION_COMPONENTS=${DISTRIBUTION_COMPONENTS}"

# 3. Reconfigure with validated components and run install-distribution.
cmake "${COMMON_CMAKE_ARGS[@]}" \
  -DLLVM_DISTRIBUTION_COMPONENTS="${DISTRIBUTION_COMPONENTS}"

cmake --build "${BUILD_DIR}" \
  --target install-distribution \
  --parallel "${BUILD_JOBS}"

rm -f "${PREFIX}/lib/libclang-cpp.so"*

echo "--- ccache configuration ---"
ccache --show-config
echo "--- ccache detailed statistics ---"
ccache --show-stats --verbose
