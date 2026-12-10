#!/usr/bin/env bash
set -euo pipefail
echo "CCACHE_DEBUG=1" >> "${GITHUB_ENV}"
echo "CCACHE_DEBUGLEVEL=1" >> "${GITHUB_ENV}"
mkdir -p "${CCACHE_DEBUGDIR}"
