#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

cd "$ROOT/rust"
cargo build --workspace --release

case "$(uname -s)" in
  Darwin)
    LIB="$ROOT/rust/target/release/libmonolith_core.dylib"
    ;;
  MINGW* | MSYS* | CYGWIN*)
    LIB="$ROOT/rust/target/release/monolith_core.dll"
    ;;
  *)
    LIB="$ROOT/rust/target/release/libmonolith_core.so"
    ;;
esac

if [ ! -f "$LIB" ]; then
  echo "error: host Rust library not found at $LIB" >&2
  exit 1
fi

cd "$ROOT/app"
flutter pub get
MONOLITH_CORE_LIB="$LIB" flutter test \
  test/rust_boundary_test.dart \
  test/gameplay_boundary_test.dart \
  test/qa_replay_test.dart

echo "Dart-Rust boundary integration passed: $LIB"
