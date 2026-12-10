#!/usr/bin/env bash
set -euo pipefail

LLVM_STRIP="${NDK_HOME}/toolchains/llvm/prebuilt/${NDK_HOST}/bin/llvm-strip"

if [[ -x "${PREFIX}/bin/clang" && ! -e "${PREFIX}/bin/clang-23" ]]; then
  mv "${PREFIX}/bin/clang" "${PREFIX}/bin/clang-23"
fi
test -x "${PREFIX}/bin/clang-23"

# Minimal set of tools required to compile, analyze, and debug on AArch64.
KEEP_BINS=(
  clang-23
  clang-repl
  clangd
  clang-format
  clang-tidy
  clang-scan-deps
  ld.lld
  lld
  lldb-server
  llvm-ar
  llvm-ranlib
  llvm-strip
  llvm-nm
  llvm-objcopy
  llvm-objdump
  llvm-readelf
  llvm-readobj
  llvm-symbolizer
  llvm-addr2line
)

# Creates symlinks for common aliases and includes them in the allowlist.
create_alias() {
  local target="$1"
  local link_name="$2"
  if [[ -e "${PREFIX}/bin/${target}" ]]; then
    ln -sfn "${target}" "${PREFIX}/bin/${link_name}"
    KEEP_BINS+=("${link_name}")
  fi
}

create_alias clang-23 clang
create_alias clang-23 clang++
create_alias llvm-ar ar
create_alias llvm-ranlib ranlib
create_alias llvm-strip strip
create_alias ld.lld ld

# Builds a hash set for fast filtering of allowed binaries in bin/.
declare -A KEEP_MAP
for bin in "${KEEP_BINS[@]}"; do
  KEEP_MAP["${bin}"]=1
done

# Purges any binary or link in bin/ that is not explicitly allowed before stripping.
while IFS= read -r -d '' item; do
  name="${item##*/}"
  if [[ -z "${KEEP_MAP[${name}]:-}" ]]; then
    rm -f "${item}"
  fi
done < <(
  find "${PREFIX}/bin" -mindepth 1 -maxdepth 1 \
    \( -type f -o -type l \) -print0
)

# Removes any residual share directory installed by CMake subprojects.
rm -rf "${PREFIX}/share"

# Strips unnecessary symbols (--strip-unneeded) from retained ELF binaries and libraries.
while IFS= read -r -d '' file_path; do
  if [[ ! -L "${file_path}" ]] && file -b "${file_path}" | grep -q '^ELF'; then
    "${LLVM_STRIP}" --strip-unneeded "${file_path}"
  fi
done < <(
  find "${PREFIX}/bin" "${PREFIX}/lib" -type f \
    \( -perm -0100 -o -name '*.so' -o -name '*.so.*' \) \
    -print0
)
