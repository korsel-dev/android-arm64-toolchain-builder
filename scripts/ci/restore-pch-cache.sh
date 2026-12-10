#!/usr/bin/env bash
set -euo pipefail
if [[ -d "${PCH_CACHE_DIR}/build" ]] && [[ -n "$(ls -A "${PCH_CACHE_DIR}/build" 2>/dev/null)" ]]; then
  echo "Restoring cached PCH artifacts into ${BUILD_ROOT}..."
  cp -a "${PCH_CACHE_DIR}/build/." "${BUILD_ROOT}/"
  find "${BUILD_ROOT}" -type f \( -name '*.pch' -o -name '*.gch' \) -print
else
  echo "No cached PCH artifacts found; they will be generated during compilation."
fi
