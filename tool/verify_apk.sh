#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
MODE="${1:-debug}"
APK="${2:-$ROOT/app/build/app/outputs/flutter-apk/app-$MODE.apk}"

if [ ! -f "$APK" ]; then
  echo "error: APK not found at $APK" >&2
  exit 1
fi

for abi in arm64-v8a armeabi-v7a x86_64; do
  if ! unzip -l "$APK" | grep -F "lib/$abi/libmonolith_core.so" >/dev/null; then
    echo "error: APK is missing lib/$abi/libmonolith_core.so" >&2
    exit 1
  fi
  if ! unzip -l "$APK" | grep -F "lib/$abi/libflutter.so" >/dev/null; then
    echo "error: APK is missing lib/$abi/libflutter.so" >&2
    exit 1
  fi
done

if [ "$MODE" = "release" ]; then
  for abi in arm64-v8a armeabi-v7a x86_64; do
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
  if ! grep -Fq "versionCode='$VERSION_CODE'" <<<"$BADGING"; then
    echo "error: APK versionCode does not match the release versionCode ($VERSION_CODE)" >&2
    exit 1
  fi
fi

echo "APK verification passed: $APK"
echo "  package: com.seniortoasty.monolith"
echo "  label:   Monolith"
echo "  version: $VERSION"
if [ -n "${VERSION_CODE:-}" ]; then
  echo "  code:    $VERSION_CODE"
fi
sha256sum "$APK"
