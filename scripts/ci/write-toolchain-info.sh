#!/usr/bin/env bash
set -euo pipefail
cat > "${PREFIX}/TOOLCHAIN-INFO.txt" <<EOF
Android ARM64 embedded toolchain
=================================
LLVM: ${LLVM_TAG}
Android NDK: ${NDK_VERSION}
Android API: ${ANDROID_API}
ABI: arm64-v8a
Target triple: aarch64-linux-android${ANDROID_API}
C++ standard library: NDK libc++
Sysroot pruning: retained only API ${ANDROID_API}; non-aarch64/arm64 ABI paths removed

Compiler:
bin/clang
bin/clang++
bin/clangd

Interactive C++ REPL:
bin/clang-repl

Linker:
bin/ld.lld
bin/lld

Debug server:
bin/lldb-server

Sysroot:
sysroot/

Example C++23 invocation:
bin/clang++ --target=aarch64-linux-android${ANDROID_API} \
  --sysroot=sysroot -stdlib=libc++ -std=c++23 -fuse-ld=lld source.cpp

Runtime note:
Keep lib/ and sysroot/usr/lib/aarch64-linux-android/ available
to the launched tools. Configure LD_LIBRARY_PATH in the IDE process
if the Android dynamic linker does not resolve the packaged libraries
through the installed RUNPATH.

Build-test note:
The packaged compiler binaries are Android AArch64 ELF files, so they
cannot be executed directly on the x86_64 GitHub runner. The workflow
tests C++23 compilation/linking with the NDK host compiler against
this packaged sysroot and validates the packaged binaries' ELF machine.

Debugging note:
lldb-server is provided for Android. The upstream LLDB documentation
currently identifies lldb-server, not the lldb command-line client,
as the functional Android component.
EOF
