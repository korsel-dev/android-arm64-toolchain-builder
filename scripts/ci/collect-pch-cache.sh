#!/usr/bin/env bash
set -euo pipefail
rm -rf "${PCH_CACHE_DIR}/build"
mkdir -p "${PCH_CACHE_DIR}/build"

PCH_COUNT=0
while IFS= read -r -d '' pch_file; do
  rel_path="${pch_file#${BUILD_ROOT}/}"
  mkdir -p "${PCH_CACHE_DIR}/build/$(dirname "${rel_path}")"
  cp -a "${pch_file}" "${PCH_CACHE_DIR}/build/${rel_path}"
  PCH_COUNT=$((PCH_COUNT + 1))
done < <(find "${BUILD_ROOT}" -type f \( -name '*.pch' -o -name '*.gch' \) -print0)

echo "Collected ${PCH_COUNT} PCH/GCH artifact(s) into ${PCH_CACHE_DIR}/build."
