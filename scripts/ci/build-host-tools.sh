#!/usr/bin/env bash
set -euo pipefail

ccache --max-size=8G
ccache --zero-stats

cmake -S llvm-project/llvm -B "${BUILD_ROOT}/host" -G Ninja \
  -DCMAKE_C_COMPILER_LAUNCHER=ccache \
  -DCMAKE_CXX_COMPILER_LAUNCHER=ccache \
  -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_INSTALL_PREFIX="${BUILD_ROOT}/host-install" \
  -DLLVM_ENABLE_PROJECTS='clang;clang-tools-extra;lld;lldb' \
  -DLLVM_TARGETS_TO_BUILD=X86 \
  -DLLVM_BUILD_TOOLS=ON \
  -DLLVM_INCLUDE_TESTS=OFF \
  -DLLVM_INCLUDE_EXAMPLES=OFF \
  -DLLVM_INCLUDE_BENCHMARKS=OFF \
  -DLLVM_INCLUDE_DOCS=OFF \
  -DLLDB_INCLUDE_TESTS=OFF \
  -DLLDB_ENABLE_PYTHON=OFF \
  -DLLDB_ENABLE_LIBEDIT=OFF \
  -DLLDB_ENABLE_CURSES=OFF \
  -DLLDB_ENABLE_LIBXML2=OFF \
  -DLLDB_ENABLE_LUA=OFF \
  -DLLVM_ENABLE_ZLIB=ON \
  -DLLVM_ENABLE_ZSTD=OFF \
  -DLLVM_ENABLE_LIBXML2=OFF \
  -DLLVM_ENABLE_TERMINFO=OFF \
  -DLLVM_ENABLE_LIBEDIT=OFF \
  -DLLVM_ENABLE_FFI=OFF

cmake --build "${BUILD_ROOT}/host" \
  --target llvm-tblgen clang-tblgen lldb-tblgen \
  --parallel "${BUILD_JOBS}"

for tool in llvm-tblgen clang-tblgen lldb-tblgen; do
  test -x "${BUILD_ROOT}/host/bin/${tool}"
done
