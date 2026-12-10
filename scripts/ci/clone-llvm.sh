#!/usr/bin/env bash
set -euo pipefail
git clone --depth 1 --branch "${LLVM_TAG}" \
  https://github.com/llvm/llvm-project.git llvm-project
git -C llvm-project rev-parse HEAD
