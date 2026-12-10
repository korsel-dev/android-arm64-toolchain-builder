#!/usr/bin/env bash
set -euo pipefail
mkdir -p "${CCACHE_DIR}" "${PCH_CACHE_DIR}"
ccache --version
echo "CCACHE_DIR=${CCACHE_DIR}"
echo "PCH_CACHE_DIR=${PCH_CACHE_DIR}"
