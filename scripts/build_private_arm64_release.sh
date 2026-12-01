#!/usr/bin/env bash
# Private, isolated signed ARM64 release recipe for Hermes Material You fork.
#
# Guarantees:
# - Never writes to the shared Flutter SDK, shared pub cache, or user $HOME.
# - Clones the pinned Flutter SDK and pub cache (APFS copy-on-write on macOS)
#   into gitignored .dart_tool/cpu4-sdk and .dart_tool/cpu4-state/.
# - Verifies all toolchain, lockfile, and release-identity pins before building.
# - Never reads, lists, copies, symlinks, or relocates signing credentials.
#   Only builds a signed ARM64 release APK if repo-root key.properties is
#   already provisioned; otherwise parks the signed build cleanly.
#
# Usage:
#   scripts/build_private_arm64_release.sh [--check-only] [--require-signing]
#
# Optional environment overrides (defaults match pinned build environment):
#   SHARED_FLUTTER_SDK   (default: /Users/ryder/development/flutter)
#   SHARED_PUB_CACHE     (default: /Users/ryder/.pub-cache)
#   ANDROID_STUDIO_JBR   (default: /Applications/Android Studio.app/Contents/jbr/Contents/Home)
#   ANDROID_SDK_ROOT_PIN (default: /Users/ryder/Library/Android/sdk)
#   EXPECTED_GIT_SHA     (optional: if set, asserts git HEAD matches exactly)

set -euo pipefail

CHECK_ONLY=false
REQUIRE_SIGNING=false
while [ $# -gt 0 ]; do
  case "$1" in
    --check-only)
      CHECK_ONLY=true
      shift
      ;;
    --require-signing)
      REQUIRE_SIGNING=true
      shift
      ;;
    -h|--help)
      sed -n '2,23p' "$0" | sed 's/^# \{0,1\}//'
      exit 0
      ;;
    *)
      echo "ERROR: Unknown argument: $1" >&2
      exit 2
      ;;
  esac
done

REPO_ROOT=$(cd "$(dirname "$0")/.." && pwd)
cd "$REPO_ROOT"

# Pinned build contract
EXPECTED_FLUTTER_VERSION="3.44.0"
EXPECTED_FLUTTER_REV="559ffa3f75e7402d65a8def9c28389a9b2e6fe42"
EXPECTED_JBR_VERSION="21.0.10"
EXPECTED_ANDROID_PLATFORM="android-36"
EXPECTED_BUILD_TOOLS="36.0.0"
EXPECTED_PUBSPEC_LOCK_SHA256="0a6792c9f242ad8e76193694a092cfd583cd5ad27c1c0385a7060c6393ae855c"
EXPECTED_PACKAGE="com.ryderdavid.hermes_you"
EXPECTED_VERSION_NAME="2.1.31-you.64"
EXPECTED_BASE_CODE="2227"
EXPECTED_ARM64_CODE="22272"
EXPECTED_CERT_SHA256="e0d6ddb5d4098972dcf88dfd23df5e01552874614762413ee00bb98fa405bb24"

SHARED_FLUTTER_SDK="${SHARED_FLUTTER_SDK:-/Users/ryder/development/flutter}"
SHARED_PUB_CACHE="${SHARED_PUB_CACHE:-/Users/ryder/.pub-cache}"
ANDROID_STUDIO_JBR="${ANDROID_STUDIO_JBR:-/Applications/Android Studio.app/Contents/jbr/Contents/Home}"
ANDROID_SDK_ROOT_PIN="${ANDROID_SDK_ROOT_PIN:-/Users/ryder/Library/Android/sdk}"

PRIVATE_SDK="$REPO_ROOT/.dart_tool/cpu4-sdk"
PRIVATE_STATE="$REPO_ROOT/.dart_tool/cpu4-state"
PRIVATE_HOME="$PRIVATE_STATE/home"
PRIVATE_XDG_CONFIG="$PRIVATE_STATE/xdg-config"
PRIVATE_XDG_CACHE="$PRIVATE_STATE/xdg-cache"
PRIVATE_XDG_DATA="$PRIVATE_STATE/xdg-data"
PRIVATE_XDG_STATE="$PRIVATE_STATE/xdg-state"
PRIVATE_TMP="$PRIVATE_STATE/tmp"
PRIVATE_PUB_CACHE="$PRIVATE_STATE/pub-cache"
PRIVATE_GRADLE_HOME="$PRIVATE_STATE/gradle"

fail() {
  echo "ERROR: $*" >&2
  exit 1
}

clone_tree() {
  local src="$1"
  local dst="$2"
  rm -rf "$dst"
  if cp -c -R "$src" "$dst" 2>/dev/null; then
    return 0
  fi
  rm -rf "$dst"
  cp -R "$src" "$dst"
}

echo "==> [1/6] Verifying source and toolchain pins"

if [ -n "${EXPECTED_GIT_SHA:-}" ]; then
  ACTUAL_GIT_SHA=$(git rev-parse HEAD)
  [ "$ACTUAL_GIT_SHA" = "$EXPECTED_GIT_SHA" ] || \
    fail "HEAD $ACTUAL_GIT_SHA != expected $EXPECTED_GIT_SHA"
  echo "  git HEAD: $ACTUAL_GIT_SHA"
else
  echo "  git HEAD: $(git rev-parse HEAD)"
fi

ACTUAL_LOCK_SHA=$(shasum -a 256 pubspec.lock | awk '{print $1}')
[ "$ACTUAL_LOCK_SHA" = "$EXPECTED_PUBSPEC_LOCK_SHA256" ] || \
  fail "pubspec.lock sha256 $ACTUAL_LOCK_SHA != expected $EXPECTED_PUBSPEC_LOCK_SHA256"
echo "  pubspec.lock sha256: $ACTUAL_LOCK_SHA"

grep -Eq "^version:[[:space:]]*${EXPECTED_VERSION_NAME}\+${EXPECTED_BASE_CODE}[[:space:]]*$" pubspec.yaml || \
  fail "pubspec.yaml version does not match ${EXPECTED_VERSION_NAME}+${EXPECTED_BASE_CODE}"
echo "  pubspec.yaml version: ${EXPECTED_VERSION_NAME}+${EXPECTED_BASE_CODE} (ARM64 code ${EXPECTED_ARM64_CODE})"

[ -d "$SHARED_FLUTTER_SDK" ] || fail "Shared Flutter SDK not found at $SHARED_FLUTTER_SDK"
ACTUAL_FLUTTER_REV=$(git -C "$SHARED_FLUTTER_SDK" rev-parse HEAD)
[ "$ACTUAL_FLUTTER_REV" = "$EXPECTED_FLUTTER_REV" ] || \
  fail "Shared Flutter SDK rev $ACTUAL_FLUTTER_REV != expected $EXPECTED_FLUTTER_REV"
echo "  shared Flutter SDK rev: $ACTUAL_FLUTTER_REV ($SHARED_FLUTTER_SDK)"

[ -x "$ANDROID_STUDIO_JBR/bin/java" ] || fail "Android Studio JBR not found at $ANDROID_STUDIO_JBR"
JBR_OUT=$("$ANDROID_STUDIO_JBR/bin/java" -version 2>&1 || true)
printf '%s\n' "$JBR_OUT" | grep -q "$EXPECTED_JBR_VERSION" || \
  fail "JBR version does not contain $EXPECTED_JBR_VERSION: $JBR_OUT"
echo "  JBR: $EXPECTED_JBR_VERSION ($ANDROID_STUDIO_JBR)"

[ -d "$ANDROID_SDK_ROOT_PIN/platforms/$EXPECTED_ANDROID_PLATFORM" ] || \
  fail "Android platform $EXPECTED_ANDROID_PLATFORM missing under $ANDROID_SDK_ROOT_PIN"
BUILD_TOOLS_DIR="$ANDROID_SDK_ROOT_PIN/build-tools/$EXPECTED_BUILD_TOOLS"
[ -x "$BUILD_TOOLS_DIR/aapt2" ] || fail "aapt2 missing under $BUILD_TOOLS_DIR"
[ -x "$BUILD_TOOLS_DIR/apksigner" ] || fail "apksigner missing under $BUILD_TOOLS_DIR"
echo "  Android SDK: $EXPECTED_ANDROID_PLATFORM / build-tools $EXPECTED_BUILD_TOOLS"

echo "==> [2/6] Preparing private worktree SDK and XDG/home state"

mkdir -p \
  "$PRIVATE_HOME" \
  "$PRIVATE_XDG_CONFIG" \
  "$PRIVATE_XDG_CACHE" \
  "$PRIVATE_XDG_DATA" \
  "$PRIVATE_XDG_STATE" \
  "$PRIVATE_TMP" \
  "$PRIVATE_GRADLE_HOME"

NEED_SDK_CLONE=true
if [ -x "$PRIVATE_SDK/bin/flutter" ] && [ -d "$PRIVATE_SDK/.git" ]; then
  PRIVATE_REV=$(git -C "$PRIVATE_SDK" rev-parse HEAD 2>/dev/null || true)
  if [ "$PRIVATE_REV" = "$EXPECTED_FLUTTER_REV" ]; then
    NEED_SDK_CLONE=false
  fi
fi
if [ "$NEED_SDK_CLONE" = true ]; then
  echo "  Cloning pinned Flutter SDK into $PRIVATE_SDK"
  clone_tree "$SHARED_FLUTTER_SDK" "$PRIVATE_SDK"
else
  echo "  Reusing private Flutter SDK at $PRIVATE_SDK (rev $EXPECTED_FLUTTER_REV)"
fi

if [ ! -d "$PRIVATE_PUB_CACHE/hosted" ]; then
  [ -d "$SHARED_PUB_CACHE" ] || fail "Shared pub cache not found at $SHARED_PUB_CACHE"
  echo "  Cloning pub cache into $PRIVATE_PUB_CACHE"
  clone_tree "$SHARED_PUB_CACHE" "$PRIVATE_PUB_CACHE"
else
  echo "  Reusing private pub cache at $PRIVATE_PUB_CACHE"
fi

# Isolate all runtime state strictly inside the worktree
export HOME="$PRIVATE_HOME"
export XDG_CONFIG_HOME="$PRIVATE_XDG_CONFIG"
export XDG_CACHE_HOME="$PRIVATE_XDG_CACHE"
export XDG_DATA_HOME="$PRIVATE_XDG_DATA"
export XDG_STATE_HOME="$PRIVATE_XDG_STATE"
export TMPDIR="$PRIVATE_TMP"
export FLUTTER_ROOT="$PRIVATE_SDK"
export PUB_CACHE="$PRIVATE_PUB_CACHE"
export GRADLE_USER_HOME="$PRIVATE_GRADLE_HOME"
export JAVA_HOME="$ANDROID_STUDIO_JBR"
export ANDROID_SDK_ROOT="$ANDROID_SDK_ROOT_PIN"
export ANDROID_HOME="$ANDROID_SDK_ROOT_PIN"
export FLUTTER_SUPPRESS_ANALYTICS="true"
export DART_SUPPRESS_ANALYTICS="true"
export BOT="true"
export CI="true"
export PATH="$PRIVATE_SDK/bin:$JAVA_HOME/bin:$BUILD_TOOLS_DIR:$PATH"

FLUTTER_BIN="$PRIVATE_SDK/bin/flutter"

echo "==> [3/6] Verifying private Flutter startup"
VERSION_OUT=$("$FLUTTER_BIN" --suppress-analytics --no-version-check --version)
printf '%s\n' "$VERSION_OUT"
printf '%s\n' "$VERSION_OUT" | grep -q "Flutter ${EXPECTED_FLUTTER_VERSION}" || \
  fail "Private Flutter version mismatch (expected ${EXPECTED_FLUTTER_VERSION})"

echo "==> [4/6] Resolving dependencies offline and running required analyze"
"$FLUTTER_BIN" --suppress-analytics --no-version-check pub get --offline

POST_LOCK_SHA=$(shasum -a 256 pubspec.lock | awk '{print $1}')
[ "$POST_LOCK_SHA" = "$EXPECTED_PUBSPEC_LOCK_SHA256" ] || \
  fail "pubspec.lock mutated after pub get ($POST_LOCK_SHA != $EXPECTED_PUBSPEC_LOCK_SHA256)"

"$FLUTTER_BIN" --suppress-analytics --no-version-check analyze --no-pub

echo "==> [5/6] Running focused test/release_identity_test.dart"
"$FLUTTER_BIN" --suppress-analytics --no-version-check test --no-pub test/release_identity_test.dart

if [ "$CHECK_ONLY" = true ]; then
  echo "CHECKS_PASSED: --check-only requested; signed ARM64 build skipped."
  exit 0
fi

echo "==> [6/6] Checking provisioned signing and building signed ARM64 APK"
# Only check presence of repo-root key.properties; never read, list, copy, or relocate credentials.
if [ ! -f "$REPO_ROOT/key.properties" ]; then
  echo "SIGNED_BUILD_PARKED: repo-root key.properties is not provisioned; refusing unsigned release build and not inspecting or relocating external credentials."
  if [ "$REQUIRE_SIGNING" = true ]; then
    exit 3
  fi
  exit 0
fi

"$FLUTTER_BIN" --suppress-analytics --no-version-check build apk \
  --release \
  --split-per-abi \
  --target-platform android-arm64 \
  --no-pub

APK_PATH="$REPO_ROOT/build/app/outputs/flutter-apk/app-arm64-v8a-release.apk"
[ -f "$APK_PATH" ] || fail "Expected ARM64 APK not found at $APK_PATH"

BADGING=$("$BUILD_TOOLS_DIR/aapt2" dump badging "$APK_PATH")
printf '%s\n' "$BADGING" | grep -q "package: name='${EXPECTED_PACKAGE}'" || \
  fail "APK package name mismatch (expected ${EXPECTED_PACKAGE})"
printf '%s\n' "$BADGING" | grep -q "versionCode='${EXPECTED_ARM64_CODE}'" || \
  fail "APK versionCode mismatch (expected ${EXPECTED_ARM64_CODE})"
printf '%s\n' "$BADGING" | grep -q "versionName='${EXPECTED_VERSION_NAME}'" || \
  fail "APK versionName mismatch (expected ${EXPECTED_VERSION_NAME})"

CERT_OUT=$("$BUILD_TOOLS_DIR/apksigner" verify --print-certs "$APK_PATH" 2>&1) || \
  fail "apksigner verification failed for $APK_PATH"
CERT_SHA=$(printf '%s\n' "$CERT_OUT" | sed -n 's/.*certificate SHA-256 digest: *\([0-9a-fA-F]*\).*/\1/p' | tr '[:upper:]' '[:lower:]' | sort -u)
[ "$CERT_SHA" = "$EXPECTED_CERT_SHA256" ] || \
  fail "APK signer cert SHA-256 mismatch (got '${CERT_SHA}', expected '${EXPECTED_CERT_SHA256}')"

APK_SHA256=$(shasum -a 256 "$APK_PATH" | awk '{print $1}')
echo "SIGNED_ARM64_APK_VERIFIED:"
echo "  path:        $APK_PATH"
echo "  sha256:      $APK_SHA256"
echo "  package:     $EXPECTED_PACKAGE"
echo "  versionName: $EXPECTED_VERSION_NAME"
echo "  versionCode: $EXPECTED_ARM64_CODE"
echo "  certSha256:  $CERT_SHA"
