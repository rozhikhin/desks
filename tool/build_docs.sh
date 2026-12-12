#!/usr/bin/env bash
set -euo pipefail

WITH_SCREENSHOTS=0
PLATFORM_ARG=()

usage() {
  cat <<'EOF'
Usage: ./tool/build_docs.sh [--with-screenshots] [--platform <slug>]

Rebuilds documentation diagrams and renders PDF files from all Markdown guides
under docs/{user,developer}/<platform>/. Pass --with-screenshots to also
regenerate Flutter UI screenshots via tool/capture_screenshots_test.dart.
EOF
}

while (($# > 0)); do
  case "$1" in
    --with-screenshots)
      WITH_SCREENSHOTS=1
      shift
      ;;
    --platform)
      if (($# < 2)); then
        echo "Missing value for --platform" >&2
        exit 2
      fi
      PLATFORM_ARG=(--platform "$2")
      shift 2
      ;;
    -h | --help)
      usage
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      usage >&2
      exit 2
      ;;
  esac
done

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO_ROOT"

if [[ "$WITH_SCREENSHOTS" -eq 1 ]]; then
  if ! command -v flutter >/dev/null 2>&1; then
    echo "flutter binary not found in PATH" >&2
    exit 1
  fi
  flutter test tool/capture_screenshots_test.dart
fi

python3 tool/generate_diagrams.py
python3 tool/build_docs_pdf.py "${PLATFORM_ARG[@]}"
