#!/usr/bin/env bash
set -euo pipefail

NDK_SYSROOT="${NDK_HOME}/toolchains/llvm/prebuilt/${NDK_HOST}/sysroot"
NDK_TARGET_LIB="${NDK_SYSROOT}/usr/lib/aarch64-linux-android"
PACKAGE_TARGET_LIB="${PREFIX}/sysroot/usr/lib/aarch64-linux-android"

test -d "${NDK_SYSROOT}/usr/include"
test -d "${NDK_TARGET_LIB}/${ANDROID_API}"

cp -a "${NDK_SYSROOT}/usr/include/." \
  "${PREFIX}/sysroot/usr/include/"
mkdir -p "${PACKAGE_TARGET_LIB}"
cp -a "${NDK_TARGET_LIB}/." "${PACKAGE_TARGET_LIB}/"

# 1. Removes numeric API level directories other than the selected ANDROID_API.
while IFS= read -r -d '' dir; do
  base="${dir##*/}"
  if [[ "${base}" =~ ^[0-9]+$ ]] && [[ "${base}" != "${ANDROID_API}" ]]; then
    rm -rf "${dir}"
  fi
done < <(find "${PACKAGE_TARGET_LIB}" -mindepth 1 -maxdepth 1 -type d -print0)

# 2. Removes subdirectories for other ABIs in sysroot/usr/lib while preserving aarch64/arm64.
while IFS= read -r -d '' dir; do
  rm -rf "${dir}"
done < <(
  find "${PREFIX}/sysroot/usr/lib" -mindepth 1 -maxdepth 2 -type d \
    \( -name 'arm' -o -name 'i386' -o -name '386' -o -name 'x86' -o -name 'mips' -o -name 'riscv' \) \
    ! -name 'aarch64' ! -name 'arm64' \
    -print0
)

# 3. Inspects and removes top-level folders for other ABIs in sysroot/usr/include
#    without affecting shared paths.
echo "--- Inspecting sysroot/usr/include top-level ABI-like directories ---"
find "${PREFIX}/sysroot/usr/include" -mindepth 1 -maxdepth 1 -type d \
  \( -name 'arm' -o -name 'i386' -o -name '386' -o -name 'x86' -o -name 'mips' -o -name 'riscv' \) \
  ! -name 'aarch64' ! -name 'arm64' \
  -print || true

while IFS= read -r -d '' dir; do
  rm -rf "${dir}"
done < <(
  find "${PREFIX}/sysroot/usr/include" -mindepth 1 -maxdepth 1 -type d \
    \( -name 'arm' -o -name 'i386' -o -name '386' -o -name 'x86' -o -name 'mips' -o -name 'riscv' \) \
    ! -name 'aarch64' ! -name 'arm64' \
    -print0
)

# Exposes shared C++ runtimes under lib/ to simplify dynamic loading on mobile environments.
for runtime in libc++_shared.so libbackcompat_shared.so; do
  if [[ -e "${PACKAGE_TARGET_LIB}/${runtime}" ]]; then
    ln -sfn "../sysroot/usr/lib/aarch64-linux-android/${runtime}" \
      "${PREFIX}/lib/${runtime}"
  fi
done

# Installs the static compiler-rt builtins library for AArch64 in the path expected by Clang 23.
BUILTINS="$(find \
  "${NDK_HOME}/toolchains/llvm/prebuilt/${NDK_HOST}/lib/clang" \
  -type f \
  -name 'libclang_rt.builtins-aarch64-android.a' \
  -print -quit)"
test -n "${BUILTINS}"

mkdir -p "${PREFIX}/lib/clang/23/lib/linux"
install -m 0644 "${BUILTINS}" \
  "${PREFIX}/lib/clang/23/lib/linux/libclang_rt.builtins-aarch64-android.a"
