#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
MODE="${1:-full}"

cd "$ROOT"

echo "== Foundation and asset validation =="
python3 tools/validate_original_project.py
python3 tools/extract_game_assets.py
git diff --exit-code -- app/assets/game

echo "== Rust formatting, lint and tests =="
cd "$ROOT/rust"
cargo fmt --all -- --check
cargo clippy --workspace --all-targets -- -D warnings
cargo test --workspace

echo "== Flutter formatting, analysis and tests =="
cd "$ROOT/app"
flutter pub get
dart format --output=none --set-exit-if-changed lib test integration_test
flutter analyze
flutter test

if [ "$MODE" = "full" ]; then
  echo "== Dart-Rust boundary integration =="
  cd "$ROOT"
  tool/test_integration.sh
fi

echo "QA regression checks passed ($MODE)"
