#!/usr/bin/env bash
set -euo pipefail
wget -q --show-progress \
  https://dl.google.com/android/repository/android-ndk-r30-linux.zip \
  -O android-ndk-r30-linux.zip
echo "${NDK_SHA1}  android-ndk-r30-linux.zip" | sha1sum -c -
unzip -q android-ndk-r30-linux.zip
rm -f android-ndk-r30-linux.zip
