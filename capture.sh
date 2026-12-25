#!/usr/bin/env bash
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
: "${CAPTURE_URL:?Set CAPTURE_URL to the exact preview URL to capture.}"
: "${CAPTURE_DIR:?Set CAPTURE_DIR to the evidence output directory.}"
: "${RUNTIME_DIR:?RUNTIME_DIR must point to the worker runtime scripts.}"

/usr/bin/time -p mkdir -p "$CAPTURE_DIR"
CAPTURE_DIR="$(cd "$CAPTURE_DIR" && pwd)"
case "$CAPTURE_DIR/" in
  "$PROJECT_DIR/"*) echo "Capture evidence must be outside the project source tree." >&2; exit 1 ;;
esac

# The runtime capture helper opens this exact URL, waits for rendered content,
# writes final-desktop.png and final-mobile.png, and closes its own browser.
CAPTURE_URL="$CAPTURE_URL" CAPTURE_DIR="$CAPTURE_DIR" CAPTURE_STRICT=1 \
  /usr/bin/time -p node "$RUNTIME_DIR/scripts/default-capture.mjs"

for image in final-desktop.png final-mobile.png; do
  [[ -s "$CAPTURE_DIR/$image" ]] || { echo "Capture did not produce $CAPTURE_DIR/$image" >&2; exit 1; }
done
