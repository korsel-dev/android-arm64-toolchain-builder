#!/usr/bin/env bash
set -euo pipefail

rm -rf "${BUILD_ROOT}" llvm-project
cd "${PREFIX}"

# Reads available memory from Linux /proc/meminfo (in KiB) and fails early if unavailable.
AVAIL_MEM_KB=$(awk '/MemAvailable/ {print $2}' /proc/meminfo)
if [[ -z "${AVAIL_MEM_KB}" ]]; then
  echo "Error: could not read MemAvailable from /proc/meminfo." >&2
  exit 1
fi

# Calculates 90% of available memory in MiB to leave headroom for the OS and runner processes,
# and aborts if the computed limit is below 256 MiB.
XZ_MEM_LIMIT_MB=$(( AVAIL_MEM_KB * 90 / 100 / 1024 ))
if (( XZ_MEM_LIMIT_MB < 256 )); then
  echo "Error: computed XZ memory limit (${XZ_MEM_LIMIT_MB} MiB) is below the 256 MiB minimum; aborting to avoid OOM failures." >&2
  exit 1
fi

echo "Available memory: $(( AVAIL_MEM_KB / 1024 )) MiB"
echo "XZ memory limit: ${XZ_MEM_LIMIT_MB} MiB"

ARCHIVE_NAME="custom-toolchain-arm64-ndk-r30-llvm-23.1.6-api-${ANDROID_API}.tar.xz"

XZ_OPT="-9e -T0 --memlimit=${XZ_MEM_LIMIT_MB}MiB" tar \
  --sort=name \
  --owner=0 \
  --group=0 \
  --numeric-owner \
  -cJf "${GITHUB_WORKSPACE}/${ARCHIVE_NAME}" \
  bin include lib sysroot TOOLCHAIN-INFO.txt

# Generates the .sha256 checksum from the workspace directory so the recorded filename
# has no runner-specific path prefix.
cd "${GITHUB_WORKSPACE}"
sha256sum "${ARCHIVE_NAME}" > "${ARCHIVE_NAME}.sha256"
cat "${ARCHIVE_NAME}.sha256"

ls -lh "${ARCHIVE_NAME}" "${ARCHIVE_NAME}.sha256"
tar -tJf "${ARCHIVE_NAME}" \
  | cut -d/ -f1 \
  | sort -u
