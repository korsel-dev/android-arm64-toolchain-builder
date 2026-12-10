#!/usr/bin/env bash
set -euo pipefail
test -x "${NDK_HOME}/toolchains/llvm/prebuilt/${NDK_HOST}/bin/clang"
