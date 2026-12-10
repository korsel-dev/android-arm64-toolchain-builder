#!/usr/bin/env bash
# Fail fast on any command error (-e), unset variable (-u), or failed pipeline stage (-o pipefail).
set -euo pipefail

# Ensure required build metadata is provided before constructing paths or publishing.
: "${ANDROID_API:?Error: ANDROID_API is not set}"
: "${LLVM_TAG:?Error: LLVM_TAG is not set}"
: "${NDK_VERSION:?Error: NDK_VERSION is not set}"
: "${GITHUB_REPOSITORY:?Error: GITHUB_REPOSITORY is not set}"
: "${GITHUB_SHA:?Error: GITHUB_SHA is not set}"

# Build a unique tag and asset names per Android API level.
# Note: `llvm-23.1.6` and `ndk-r30` are hardcoded in these names; update them here if changing
# the release naming scheme alongside LLVM_TAG and NDK_VERSION.
TAG="llvm-23.1.6-ndk-r30-api-${ANDROID_API}"
ARCHIVE_NAME="custom-toolchain-arm64-ndk-r30-llvm-23.1.6-api-${ANDROID_API}.tar.xz"
CHECKSUM_NAME="${ARCHIVE_NAME}.sha256"
ARCHIVE_PATH="${GITHUB_WORKSPACE}/${ARCHIVE_NAME}"
CHECKSUM_PATH="${GITHUB_WORKSPACE}/${CHECKSUM_NAME}"

# Verify both the archive and its checksum file exist and are non-empty before uploading.
test -s "${ARCHIVE_PATH}" || {
  echo "Error: archive missing or empty: ${ARCHIVE_PATH}" >&2
  exit 1
}
test -s "${CHECKSUM_PATH}" || {
  echo "Error: checksum file missing or empty: ${CHECKSUM_PATH}" >&2
  exit 1
}

# Extract the first whitespace-separated token as the expected SHA-256 digest and confirm it is 64 hex chars.
SHA256_VALUE=$(awk '{print $1}' "${CHECKSUM_PATH}")
if [[ ! "${SHA256_VALUE}" =~ ^[0-9a-fA-F]{64}$ ]]; then
  echo "Error: invalid SHA-256 digest in ${CHECKSUM_PATH}: '${SHA256_VALUE}'" >&2
  exit 1
fi

# Compute the actual SHA-256 of the archive and compare case-insensitively to prevent publishing corrupt/mismatched builds.
ACTUAL_SHA256=$(sha256sum "${ARCHIVE_PATH}" | awk '{print $1}')
if [[ "${SHA256_VALUE,,}" != "${ACTUAL_SHA256,,}" ]]; then
  echo "Error: checksum mismatch for ${ARCHIVE_NAME} (expected ${SHA256_VALUE}, got ${ACTUAL_SHA256})" >&2
  exit 1
fi

# Make re-runs idempotent for a given API level: delete an existing release (and its tag),
# or remove an orphan remote tag left behind by a deleted/failed release.
if gh release view "${TAG}" --repo "${GITHUB_REPOSITORY}" >/dev/null 2>&1; then
  gh release delete "${TAG}" --repo "${GITHUB_REPOSITORY}" --yes --cleanup-tag
elif gh api "repos/${GITHUB_REPOSITORY}/git/ref/tags/${TAG}" >/dev/null 2>&1; then
  gh api -X DELETE "repos/${GITHUB_REPOSITORY}/git/refs/tags/${TAG}"
fi

# Format release notes with toolchain versions, verified SHA-256, and CI provenance;
# `sed` strips leading indentation caused by YAML block formatting.
NOTES_BODY=$(cat <<EOF | sed 's/^[[:space:]]*//'
Automated build of the Android ARM64 toolchain.
- **LLVM:** ${LLVM_TAG}
- **NDK:** ${NDK_VERSION}
- **Android API:** ${ANDROID_API}
- **SHA-256:** \`${SHA256_VALUE}\`
- **Commit:** ${GITHUB_SHA}
- **Run:** ${GITHUB_RUN_ID} (Build #${GITHUB_RUN_NUMBER})
EOF
)

# Create the GitHub Release and attach both the compressed toolchain archive and its checksum file.
gh release create "${TAG}" \
  --repo "${GITHUB_REPOSITORY}" \
  --target "${GITHUB_SHA}" \
  "${ARCHIVE_PATH}" \
  "${CHECKSUM_PATH}" \
  --title "Android ARM64 Toolchain (API ${ANDROID_API})" \
  --notes "${NOTES_BODY}"
