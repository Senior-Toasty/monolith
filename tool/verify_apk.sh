#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
MODE="${1:-debug}"
APK="${2:-$ROOT/app/build/app/outputs/flutter-apk/app-$MODE.apk}"
SPLIT_ABI="${3:-${APK_ABI:-}}"

if [ ! -f "$APK" ]; then
  echo "error: APK not found at $APK" >&2
  exit 1
fi

if [ "$MODE" = "release-split" ]; then
  if [ -z "$SPLIT_ABI" ]; then
    echo "error: release-split mode needs an ABI as the third argument or APK_ABI" >&2
    exit 1
  fi
  ABIS="$SPLIT_ABI"
else
  ABIS="arm64-v8a armeabi-v7a x86_64"
fi

for abi in $ABIS; do
  if ! unzip -l "$APK" | grep -F "lib/$abi/libmonolith_core.so" >/dev/null; then
    echo "error: APK is missing lib/$abi/libmonolith_core.so" >&2
    exit 1
  fi
  if ! unzip -l "$APK" | grep -F "lib/$abi/libflutter.so" >/dev/null; then
    echo "error: APK is missing lib/$abi/libflutter.so" >&2
    exit 1
  fi
done

if [ "$MODE" = "release" ] || [ "$MODE" = "release-split" ]; then
  for abi in $ABIS; do
    if ! unzip -l "$APK" | grep -F "lib/$abi/libapp.so" >/dev/null; then
      echo "error: release APK is missing lib/$abi/libapp.so" >&2
      exit 1
    fi
  done
fi

SDK="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-}}"
if [ -z "$SDK" ]; then
  echo "error: ANDROID_HOME or ANDROID_SDK_ROOT must point at the Android SDK" >&2
  exit 1
fi

AAPT="$(find "$SDK/build-tools" -name aapt -type f | sort -V | tail -1)"
if [ -z "$AAPT" ]; then
  echo "error: aapt not found under $SDK/build-tools" >&2
  exit 1
fi

BADGING="$("$AAPT" dump badging "$APK")"
if ! grep -Fq "package: name='com.seniortoasty.monolith'" <<<"$BADGING"; then
  echo "error: unexpected Android application id" >&2
  echo "$BADGING" | head -5 >&2
  exit 1
fi
if ! grep -Fq "application-label:'Monolith'" <<<"$BADGING"; then
  echo "error: unexpected Android application label" >&2
  echo "$BADGING" | head -5 >&2
  exit 1
fi

VERSION="$(sed -n 's/^version:[[:space:]]*//p' "$ROOT/app/pubspec.yaml" | head -1 | cut -d+ -f1)"
if ! grep -Fq "versionName='$VERSION'" <<<"$BADGING"; then
  echo "error: APK version does not match app/pubspec.yaml ($VERSION)" >&2
  exit 1
fi

if [ -n "${VERSION_CODE:-}" ]; then
  EXPECTED_CODE="$VERSION_CODE"
  if [ "$MODE" = "release-split" ]; then
    # Flutter offsets each ABI split's versionCode so the Play Store can
    # deliver the right split. These offsets are fixed by the Flutter tool.
    case "$SPLIT_ABI" in
      armeabi-v7a) ABI_OFFSET=1000 ;;
      arm64-v8a) ABI_OFFSET=2000 ;;
      x86_64) ABI_OFFSET=4000 ;;
      *)
        echo "error: unsupported split ABI $SPLIT_ABI" >&2
        exit 1
        ;;
    esac
    EXPECTED_CODE=$((VERSION_CODE + ABI_OFFSET))
  fi
  if ! grep -Fq "versionCode='$EXPECTED_CODE'" <<<"$BADGING"; then
    echo "error: APK versionCode does not match the expected $EXPECTED_CODE" >&2
    exit 1
  fi
fi

echo "APK verification passed: $APK"
echo "  package: com.seniortoasty.monolith"
echo "  label:   Monolith"
echo "  version: $VERSION"
if [ -n "${VERSION_CODE:-}" ]; then
  echo "  code:    ${EXPECTED_CODE:-$VERSION_CODE}"
fi
if [ "$MODE" = "release-split" ]; then
  echo "  abi:     $SPLIT_ABI"
fi
echo "  size:    $(stat -c '%s' "$APK" 2>/dev/null || stat -f '%z' "$APK") bytes"
sha256sum "$APK"
