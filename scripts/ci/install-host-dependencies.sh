#!/usr/bin/env bash
set -euo pipefail

APT_OPTS=(
  -o Acquire::Retries=5
  -o Acquire::http::Timeout=30
  -o Acquire::https::Timeout=30
)

sudo apt-get "${APT_OPTS[@]}" update
if ! sudo apt-get "${APT_OPTS[@]}" install -y --no-install-recommends \
  build-essential cmake ninja-build git wget unzip python3 \
  pkg-config ca-certificates file binutils xz-utils \
  zlib1g-dev libzstd-dev liblzma-dev curl minisign; then
  echo "Warning: APT installation failed (likely transient mirror error); retrying base packages without minisign..." >&2
  sudo apt-get "${APT_OPTS[@]}" update
  sudo apt-get "${APT_OPTS[@]}" install -y --no-install-recommends \
    build-essential cmake ninja-build git wget unzip python3 \
    pkg-config ca-certificates file binutils xz-utils \
    zlib1g-dev libzstd-dev liblzma-dev curl

  if ! command -v minisign >/dev/null 2>&1; then
    MINISIGN_VERSION="0.11"
    MINISIGN_ARCHIVE="minisign-${MINISIGN_VERSION}-linux.tar.gz"
    MINISIGN_URL="https://github.com/jedisct1/minisign/releases/download/${MINISIGN_VERSION}/${MINISIGN_ARCHIVE}"
    MINISIGN_TMP="${RUNNER_TEMP}/minisign-fallback"
    mkdir -p "${MINISIGN_TMP}"
    curl --fail --location --silent --show-error \
      --connect-timeout 15 --max-time 120 --retry 4 --retry-delay 3 \
      "${MINISIGN_URL}" -o "${MINISIGN_TMP}/${MINISIGN_ARCHIVE}"
    tar -xzf "${MINISIGN_TMP}/${MINISIGN_ARCHIVE}" -C "${MINISIGN_TMP}"
    MINISIGN_BIN="$(find "${MINISIGN_TMP}" -type f -name minisign -perm /111 -print -quit)"
    test -n "${MINISIGN_BIN}"
    sudo install -m 0755 "${MINISIGN_BIN}" /usr/local/bin/minisign
  fi
fi

command -v minisign
minisign -v || true
