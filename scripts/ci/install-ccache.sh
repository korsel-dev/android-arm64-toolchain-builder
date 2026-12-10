#!/usr/bin/env bash
set -euo pipefail

VERSION="4.14.3"
ARCHIVE="ccache-${VERSION}-linux-x86_64-glibc.tar.gz"
BASE_URL="https://github.com/ccache/ccache/releases/download/v${VERSION}"
DOWNLOAD_DIR="${RUNNER_TEMP}/ccache-download"
INSTALL_DIR="${RUNNER_TEMP}/ccache-install"
CURL_OPTS=(
  --fail
  --location
  --silent
  --show-error
  --connect-timeout 15
  --max-time 120
  --retry 4
  --retry-delay 3
  --retry-connrefused
)

mkdir -p "${DOWNLOAD_DIR}" "${INSTALL_DIR}"
curl "${CURL_OPTS[@]}" \
  "${BASE_URL}/${ARCHIVE}" -o "${DOWNLOAD_DIR}/${ARCHIVE}"
curl "${CURL_OPTS[@]}" \
  "${BASE_URL}/${ARCHIVE}.minisig" -o "${DOWNLOAD_DIR}/${ARCHIVE}.minisig"

minisign \
  -P "RWQX7yXbBedVfI4PNx6FLdFXu9GHUFsr28s4BVGxm4BeybtnX3P06saF" \
  -Vm "${DOWNLOAD_DIR}/${ARCHIVE}"

tar -xzf "${DOWNLOAD_DIR}/${ARCHIVE}" -C "${INSTALL_DIR}"
CCACHE_BIN="$(find "${INSTALL_DIR}" -type f -name ccache -perm /111 -print -quit)"
test -n "${CCACHE_BIN}"
sudo install -m 0755 "${CCACHE_BIN}" /usr/local/bin/ccache
hash -r
command -v ccache
ccache --version
ccache --version | grep -F "${VERSION}"
