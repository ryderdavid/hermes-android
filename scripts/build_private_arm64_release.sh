#!/usr/bin/env bash
# Private, isolated signed ARM64 release recipe for Hermes Material You fork.
#
# Guarantees:
# - Requires an exact 40-character lowercase git commit SHA matching HEAD and
#   rejects dirty or untracked non-ignored inputs at entry, pre-build, and handoff.
# - Never writes to the shared Flutter SDK, shared pub cache, or user $HOME.
# - Clones the pinned Flutter SDK and pub cache (APFS copy-on-write on macOS)
#   into gitignored .dart_tool/cpu4-sdk and .dart_tool/cpu4-state/.
# - Verifies all toolchain, lockfile, and release-identity pins before building.
# - Never reads, lists, copies, symlinks, or relocates signing credentials.
#   Artifact mode (the default) signs with Gradle when repo-root key.properties
#   exists, otherwise through Hermes (`hermes apk sign`, run by the Gradle task
#   hermesSignRelease after assembleRelease; the key stays in the Keychain).
#   It fails non-zero when neither is available; pass --check-only explicitly
#   for non-build verification.
# - Clears generated APK outputs only when a validated build is about to start.
#   Rejects and cleans failed builds; checks badging and the signer on the new APK.
#
# Usage:
#   scripts/build_private_arm64_release.sh --expected-sha <40-hex-sha> [--check-only] [--require-signing]
#   EXPECTED_GIT_SHA=<40-hex-sha> scripts/build_private_arm64_release.sh [--check-only] [--require-signing]
#
# Optional environment overrides (defaults match pinned build environment):
#   SHARED_FLUTTER_SDK   (default: /Users/ryder/development/flutter-3.50.2)
#   SHARED_PUB_CACHE     (default: /Users/ryder/.pub-cache)
#   ANDROID_STUDIO_JBR   (default: /Applications/Android Studio.app/Contents/jbr/Contents/Home)
#   ANDROID_SDK_ROOT_PIN (default: /Users/ryder/Library/Android/sdk)
#   EXPECTED_GIT_SHA     (mandatory unless --expected-sha is passed: exact 40-hex HEAD SHA)
#   HERMES_BIN           (default: $HOME/.local/bin/hermes; Hermes signing without key.properties)

set -euo pipefail

CHECK_ONLY=false
REQUIRE_SIGNING=false
CLI_EXPECTED_SHA=""
ENV_EXPECTED_SHA="${EXPECTED_GIT_SHA:-}"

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
    --expected-sha)
      if [ $# -lt 2 ] || [ -z "${2:-}" ]; then
        echo "ERROR: --expected-sha requires a 40-character lowercase hex commit SHA" >&2
        exit 2
      fi
      CLI_EXPECTED_SHA="$2"
      shift 2
      ;;
    --expected-sha=*)
      CLI_EXPECTED_SHA="${1#--expected-sha=}"
      if [ -z "$CLI_EXPECTED_SHA" ]; then
        echo "ERROR: --expected-sha requires a 40-character lowercase hex commit SHA" >&2
        exit 2
      fi
      shift
      ;;
    -h|--help)
      sed -n '2,27p' "$0" | sed 's/^# \{0,1\}//'
      exit 0
      ;;
    *)
      echo "ERROR: Unknown argument: $1" >&2
      exit 2
      ;;
  esac
done

if [ "$CHECK_ONLY" = true ] && [ "$REQUIRE_SIGNING" = true ]; then
  echo "ERROR: --check-only and --require-signing cannot be combined" >&2
  exit 2
fi

if [ -n "$CLI_EXPECTED_SHA" ] && [ -n "$ENV_EXPECTED_SHA" ] && [ "$CLI_EXPECTED_SHA" != "$ENV_EXPECTED_SHA" ]; then
  echo "ERROR: Conflicting --expected-sha ($CLI_EXPECTED_SHA) and EXPECTED_GIT_SHA ($ENV_EXPECTED_SHA)" >&2
  exit 2
fi

EXPECTED_GIT_SHA="${CLI_EXPECTED_SHA:-$ENV_EXPECTED_SHA}"

REPO_ROOT=$(cd "$(dirname "$0")/.." && pwd -P)
cd "$REPO_ROOT"

# Pinned build contract
EXPECTED_FLUTTER_VERSION="3.50.2"
EXPECTED_FLUTTER_REV="7ba05ddf9b7af365a5d690bd7c42718d74a17a75"
EXPECTED_JBR_VERSION="21.0.10"
EXPECTED_ANDROID_PLATFORM="android-36"
EXPECTED_BUILD_TOOLS="36.0.0"
EXPECTED_PUBSPEC_LOCK_SHA256="0060db97665ee03dbe4a00baedf8e1545f516144cf90b15c4aae3917c25aa092"
EXPECTED_PACKAGE="com.ryderdavid.hermes_you"
EXPECTED_VERSION_NAME="2.1.31-you.114"
EXPECTED_BASE_CODE="2286"
EXPECTED_ARM64_CODE="22862"
EXPECTED_ABI="arm64-v8a"
EXPECTED_CERT_SHA256="e0d6ddb5d4098972dcf88dfd23df5e01552874614762413ee00bb98fa405bb24"

SHARED_FLUTTER_SDK="${SHARED_FLUTTER_SDK:-/Users/ryder/development/flutter-3.50.2}"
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

APK_OUTPUT_DIR="$REPO_ROOT/build/app/outputs/flutter-apk"
RAW_APK_OUTPUT_DIR="$REPO_ROOT/build/app/outputs/apk/release"
APK_PATH="$APK_OUTPUT_DIR/app-arm64-v8a-release.apk"

VERIFIED_GIT_SHA=""
BUILD_START_MARKER=""

purge_apk_outputs() {
  rm -rf -- "$APK_OUTPUT_DIR" "$RAW_APK_OUTPUT_DIR"
}

finish_build() {
  local status=$?
  if [ -n "$BUILD_START_MARKER" ]; then
    rm -f -- "$BUILD_START_MARKER"
  fi
  if [ "$status" -ne 0 ]; then
    purge_apk_outputs
  fi
  return "$status"
}

fail() {
  echo "ERROR: $*" >&2
  exit 1
}

# Signing: Gradle with repo-root key.properties, else Hermes. Decided before HOME
# is replaced with the private one below.
HERMES_SIGN_BIN="${HERMES_BIN:-$HOME/.local/bin/hermes}"
export HERMES_BIN="$HERMES_SIGN_BIN"
signing_mode() {
  if [ -f "$REPO_ROOT/key.properties" ]; then
    echo gradle
  elif [ -x "$HERMES_SIGN_BIN" ]; then
    echo hermes
  else
    echo none
  fi
}

fail_no_signing() {
  echo "ERROR: SIGNED_BUILD_BLOCKED: neither repo-root key.properties nor Hermes signing ($HERMES_SIGN_BIN) is available; artifact mode requires provisioned signing (pass --check-only for non-artifact verification). Refusing unsigned release build and not inspecting or relocating external credentials." >&2
  exit 3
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

verify_clean_pinned_source() {
  local phase="$1"
  local top_level top_level_phys actual_sha dirty_status actual_lock_sha

  top_level=$(git -C "$REPO_ROOT" rev-parse --show-toplevel 2>/dev/null || true)
  [ -n "$top_level" ] || fail "[$phase] $REPO_ROOT is not a git worktree"
  top_level_phys=$(cd "$top_level" && pwd -P)
  [ "$top_level_phys" = "$REPO_ROOT" ] || \
    fail "[$phase] git toplevel ($top_level_phys) does not match REPO_ROOT ($REPO_ROOT)"

  actual_sha=$(git -C "$REPO_ROOT" rev-parse --verify "HEAD^{commit}" 2>/dev/null || true)
  [ -n "$actual_sha" ] || fail "[$phase] Unable to resolve git HEAD commit"
  [ "$actual_sha" = "$EXPECTED_GIT_SHA" ] || \
    fail "[$phase] git HEAD $actual_sha != expected $EXPECTED_GIT_SHA"

  if ! git -C "$REPO_ROOT" diff --quiet --ignore-submodules=none 2>/dev/null; then
    fail "[$phase] Tracked working tree changes detected"
  fi
  if ! git -C "$REPO_ROOT" diff --cached --quiet --ignore-submodules=none 2>/dev/null; then
    fail "[$phase] Staged index changes detected"
  fi

  dirty_status=$(git -C "$REPO_ROOT" -c core.excludesFile=/dev/null status --porcelain=v1 --untracked-files=all 2>/dev/null) || \
    fail "[$phase] git status check failed"
  if [ -n "$dirty_status" ]; then
    fail "[$phase] Dirty or untracked non-ignored inputs detected:
$dirty_status"
  fi

  [ -f "$REPO_ROOT/pubspec.lock" ] || fail "[$phase] pubspec.lock missing"
  actual_lock_sha=$(shasum -a 256 "$REPO_ROOT/pubspec.lock" | awk '{print $1}')
  [ "$actual_lock_sha" = "$EXPECTED_PUBSPEC_LOCK_SHA256" ] || \
    fail "[$phase] pubspec.lock sha256 $actual_lock_sha != expected $EXPECTED_PUBSPEC_LOCK_SHA256"

  VERIFIED_GIT_SHA="$actual_sha"
}

echo "==> [1/6] Verifying source and toolchain pins"

[ -n "$EXPECTED_GIT_SHA" ] || \
  fail "Exact 40-character source SHA is mandatory (pass --expected-sha <40-hex-sha> or EXPECTED_GIT_SHA=<40-hex-sha>)"
printf '%s' "$EXPECTED_GIT_SHA" | grep -Eq '^[0-9a-f]{40}$' || \
  fail "Expected source SHA must be an exact 40-character lowercase hex commit SHA (got '$EXPECTED_GIT_SHA')"

verify_clean_pinned_source "entry"
echo "  source git SHA: $VERIFIED_GIT_SHA (clean worktree)"
echo "  pubspec.lock sha256: $EXPECTED_PUBSPEC_LOCK_SHA256"

grep -Eq "^version:[[:space:]]*${EXPECTED_VERSION_NAME}\+${EXPECTED_BASE_CODE}[[:space:]]*$" "$REPO_ROOT/pubspec.yaml" || \
  fail "pubspec.yaml version does not match ${EXPECTED_VERSION_NAME}+${EXPECTED_BASE_CODE}"
echo "  pubspec.yaml version: ${EXPECTED_VERSION_NAME}+${EXPECTED_BASE_CODE} (ARM64 code ${EXPECTED_ARM64_CODE})"

# In artifact mode, fail fast before SDK/build work if no signing is available.
# Never read, list, copy, symlink, or relocate credentials.
if [ "$CHECK_ONLY" = false ] && [ "$(signing_mode)" = none ]; then
  fail_no_signing
fi

[ -d "$SHARED_FLUTTER_SDK" ] || fail "Shared Flutter SDK not found at $SHARED_FLUTTER_SDK"
ACTUAL_FLUTTER_REV=$(git -C "$SHARED_FLUTTER_SDK" rev-parse HEAD)
[ "$ACTUAL_FLUTTER_REV" = "$EXPECTED_FLUTTER_REV" ] || \
  fail "Shared Flutter SDK rev $ACTUAL_FLUTTER_REV != expected $EXPECTED_FLUTTER_REV"
echo "  shared Flutter SDK rev: $ACTUAL_FLUTTER_REV ($SHARED_FLUTTER_SDK)"

[ -x "$ANDROID_STUDIO_JBR/bin/java" ] || fail "Android Studio JBR not found at $ANDROID_STUDIO_JBR"
JBR_OUT=$("$ANDROID_STUDIO_JBR/bin/java" -version 2>&1) || fail "JBR version probe failed"
JBR_VERSION=$(printf '%s\n' "$JBR_OUT" | awk -F '"' 'NR == 1 { print $2 }')
[ "$JBR_VERSION" = "$EXPECTED_JBR_VERSION" ] || \
  fail "JBR version $JBR_VERSION != expected $EXPECTED_JBR_VERSION"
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

POST_LOCK_SHA=$(shasum -a 256 "$REPO_ROOT/pubspec.lock" | awk '{print $1}')
[ "$POST_LOCK_SHA" = "$EXPECTED_PUBSPEC_LOCK_SHA256" ] || \
  fail "pubspec.lock mutated after pub get ($POST_LOCK_SHA != $EXPECTED_PUBSPEC_LOCK_SHA256)"

"$FLUTTER_BIN" --suppress-analytics --no-version-check analyze --no-pub

echo "==> [5/6] Running focused test/release_identity_test.dart"
"$FLUTTER_BIN" --suppress-analytics --no-version-check test --no-pub test/release_identity_test.dart

if [ "$CHECK_ONLY" = true ]; then
  verify_clean_pinned_source "handoff"
  echo "CHECKS_PASSED:"
  echo "  mode:        check-only"
  echo "  sourceSha:   $VERIFIED_GIT_SHA"
  echo "  package:     $EXPECTED_PACKAGE"
  echo "  versionName: $EXPECTED_VERSION_NAME"
  echo "  versionCode: $EXPECTED_ARM64_CODE"
  exit 0
fi

echo "==> [6/6] Checking provisioned signing and building signed ARM64 APK"
verify_clean_pinned_source "pre-build"

# Re-check signing immediately before build;
# never read, list, copy, symlink, or relocate credentials.
SIGNING_MODE=$(signing_mode)
[ "$SIGNING_MODE" != none ] || fail_no_signing
echo "  signing: $SIGNING_MODE"
HERMES_SIGNED_APK="$RAW_APK_OUTPUT_DIR/app-arm64-v8a-release-unsigned-signed.apk"

trap finish_build EXIT
purge_apk_outputs
BUILD_START_MARKER=$(mktemp "$PRIVATE_TMP/apk-build-start.XXXXXX")

# No --no-pub here: in Flutter 3.44+ it also skips regenerating the plugin
# registrant in release mode, so the debug registrant from step 4 would still
# name dev-only plugins (integration_test) that Gradle leaves out of release
# builds. pub get is already up to date at this point, and the handoff check
# below rejects any change to pubspec.lock or other tracked files.
"$FLUTTER_BIN" --suppress-analytics --no-version-check build apk \
  --release \
  --split-per-abi \
  --target-platform android-arm64

# Hermes signing leaves the signed copy beside Gradle's unsigned APK; it replaces
# Flutter's unsigned copy, and the checks below verify its signer like any other.
if [ "$SIGNING_MODE" = hermes ]; then
  [ -f "$HERMES_SIGNED_APK" ] && [ ! -L "$HERMES_SIGNED_APK" ] || \
    fail "Hermes did not sign the build (no $HERMES_SIGNED_APK); see hermesSignRelease output above"
  if [ "$HERMES_SIGNED_APK" -ot "$BUILD_START_MARKER" ]; then
    fail "Hermes-signed APK predates current build start marker (stale output rejected)"
  fi
  cp -f -- "$HERMES_SIGNED_APK" "$APK_PATH"
fi

[ -f "$APK_PATH" ] || fail "Expected ARM64 APK not found at $APK_PATH"
[ ! -L "$APK_PATH" ] || fail "Expected regular APK file at $APK_PATH, found symlink"
[ -s "$APK_PATH" ] || fail "Expected non-empty ARM64 APK at $APK_PATH"
if [ "$APK_PATH" -ot "$BUILD_START_MARKER" ]; then
  fail "APK at $APK_PATH predates current build start marker (stale output rejected)"
fi

FOUND_APKS=$(find "$APK_OUTPUT_DIR" -maxdepth 1 -name '*.apk' -print | sort)
[ "$FOUND_APKS" = "$APK_PATH" ] || \
  fail "Expected sole APK $APK_PATH in $APK_OUTPUT_DIR, found: ${FOUND_APKS:-<none>}"

BADGING=$("$BUILD_TOOLS_DIR/aapt2" dump badging "$APK_PATH" 2>&1) || \
  fail "aapt2 dump badging failed for $APK_PATH"

PACKAGE_LINE=$(printf '%s\n' "$BADGING" | grep -E '^package:' | head -n 1 || true)
printf '%s\n' "$PACKAGE_LINE" | grep -Fq "name='${EXPECTED_PACKAGE}'" || \
  fail "APK package name mismatch in badging (expected ${EXPECTED_PACKAGE}, got: ${PACKAGE_LINE:-<missing>})"
printf '%s\n' "$PACKAGE_LINE" | grep -Fq "versionCode='${EXPECTED_ARM64_CODE}'" || \
  fail "APK versionCode mismatch in badging (expected ${EXPECTED_ARM64_CODE}, got: ${PACKAGE_LINE:-<missing>})"
printf '%s\n' "$PACKAGE_LINE" | grep -Fq "versionName='${EXPECTED_VERSION_NAME}'" || \
  fail "APK versionName mismatch in badging (expected ${EXPECTED_VERSION_NAME}, got: ${PACKAGE_LINE:-<missing>})"

NATIVE_CODE_LINES=$(printf '%s\n' "$BADGING" | grep -E '^native-code:' || true)
NATIVE_CODE_COUNT=$(printf '%s\n' "$NATIVE_CODE_LINES" | sed '/^$/d' | wc -l | tr -d ' ')
if [ "$NATIVE_CODE_COUNT" -ne 1 ] || ! printf '%s\n' "$NATIVE_CODE_LINES" | grep -Eq "^native-code:[[:space:]]*'${EXPECTED_ABI}'[[:space:]]*$"; then
  fail "APK badging native-code mismatch (expected exclusively '${EXPECTED_ABI}', got: ${NATIVE_CODE_LINES:-<missing>})"
fi

ALT_NATIVE_LINES=$(printf '%s\n' "$BADGING" | grep -E '^alt-native-code:' || true)
if [ -n "$ALT_NATIVE_LINES" ]; then
  fail "APK badging unexpected alt-native-code present: $ALT_NATIVE_LINES"
fi

CERT_OUT=$("$BUILD_TOOLS_DIR/apksigner" verify --print-certs "$APK_PATH" 2>&1) || \
  fail "apksigner verification failed for $APK_PATH"
CERT_SHA=$(printf '%s\n' "$CERT_OUT" | sed -n 's/.*certificate SHA-256 digest: *\([0-9a-fA-F]*\).*/\1/p' | tr '[:upper:]' '[:lower:]' | sort -u)
[ "$CERT_SHA" = "$EXPECTED_CERT_SHA256" ] || \
  fail "APK signer cert SHA-256 mismatch (got '${CERT_SHA}', expected '${EXPECTED_CERT_SHA256}')"

verify_clean_pinned_source "handoff"

APK_SHA256=$(shasum -a 256 "$APK_PATH" | awk '{print $1}')
echo "SIGNED_ARM64_APK_VERIFIED:"
echo "  sourceSha:   $VERIFIED_GIT_SHA"
echo "  path:        $APK_PATH"
echo "  sha256:      $APK_SHA256"
echo "  abi:         $EXPECTED_ABI"
echo "  package:     $EXPECTED_PACKAGE"
echo "  versionName: $EXPECTED_VERSION_NAME"
echo "  versionCode: $EXPECTED_ARM64_CODE"
echo "  certSha256:  $CERT_SHA"
