#!/usr/bin/env bash
set -euo pipefail
df -h
for dir in \
  /usr/share/dotnet \
  /opt/ghc \
  /usr/local/share/boost \
  /usr/local/share/powershell; do
  if [[ -d "$dir" ]]; then
    sudo rm -rf "$dir"
  fi
done
df -h
