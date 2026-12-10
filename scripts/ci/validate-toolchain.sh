#!/usr/bin/env bash
set -euo pipefail

READELF="${NDK_HOME}/toolchains/llvm/prebuilt/${NDK_HOST}/bin/llvm-readelf"

for dir in bin include lib sysroot; do
  test -d "${PREFIX}/${dir}"
done

for path in \
  "${PREFIX}/bin/clang-23" \
  "${PREFIX}/bin/clang++" \
  "${PREFIX}/bin/clang-repl" \
  "${PREFIX}/bin/clangd" \
  "${PREFIX}/bin/clang-format" \
  "${PREFIX}/bin/ld.lld" \
  "${PREFIX}/bin/lld" \
  "${PREFIX}/bin/lldb-server" \
  "${PREFIX}/bin/llvm-readobj" \
  "${PREFIX}/lib/libLLVM.so" \
  "${PREFIX}/lib/clang/23/include" \
  "${PREFIX}/lib/clang/23/lib/linux/libclang_rt.builtins-aarch64-android.a" \
  "${PREFIX}/sysroot/usr/include" \
  "${PREFIX}/sysroot/usr/lib/aarch64-linux-android/${ANDROID_API}"; do
  test -e "${path}" || {
    echo "Missing required item: ${path}"
    exit 1
  }
done

# Ensures no other numeric API level directories remain in the packaged sysroot lib dir.
while IFS= read -r -d '' extra_api_dir; do
  extra_base="${extra_api_dir##*/}"
  if [[ "${extra_base}" =~ ^[0-9]+$ ]] && [[ "${extra_base}" != "${ANDROID_API}" ]]; then
    echo "Unexpected API directory left in sysroot: ${extra_api_dir}"
    exit 1
  fi
done < <(find "${PREFIX}/sysroot/usr/lib/aarch64-linux-android" -mindepth 1 -maxdepth 1 -type d -print0)

for path in \
  "${PREFIX}/bin/clang-23" \
  "${PREFIX}/bin/clang++" \
  "${PREFIX}/bin/clang-repl" \
  "${PREFIX}/bin/clangd" \
  "${PREFIX}/bin/clang-format" \
  "${PREFIX}/bin/ld.lld" \
  "${PREFIX}/bin/lld" \
  "${PREFIX}/bin/lldb-server" \
  "${PREFIX}/bin/llvm-readobj" \
  "${PREFIX}/lib/libLLVM.so"; do
  "${READELF}" -h "${path}" | grep -q 'Machine:.*AArch64' || {
    echo "Unexpected ELF architecture: ${path}"
    "${READELF}" -h "${path}" || true
    exit 1
  }
done

echo '--- bin ---'
find "${PREFIX}/bin" -maxdepth 1 -printf '%y %f -> %l\n' | sort
echo '--- lib ---'
find "${PREFIX}/lib" -maxdepth 2 -printf '%y %p -> %l\n' | sort
echo '--- package sizes ---'
du -sh \
  "${PREFIX}/bin" \
  "${PREFIX}/include" \
  "${PREFIX}/lib" \
  "${PREFIX}/sysroot"
