#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ICON_DIR="$ROOT/Sources/Ack/Assets.xcassets/AppIcon.appiconset"
SOURCE="$ICON_DIR/Ack-AppIcon.svg"
OUTPUT="$ICON_DIR/Ack-AppIcon.png"

# The icon is a source file, not a binary: this renders the SVG at the one size the
# asset catalogue asks for. CairoSVG runs in a throwaway virtual environment so the
# runner's Homebrew Python stays untouched.
VENV_DIR="$(mktemp -d "${TMPDIR:-/tmp}/ack-icon.XXXXXX")"
trap 'rm -rf "$VENV_DIR"' EXIT

python3 -m venv "$VENV_DIR"
"$VENV_DIR/bin/python" -m pip install --quiet --disable-pip-version-check "CairoSVG==2.7.1"
"$VENV_DIR/bin/python" - "$SOURCE" "$OUTPUT" <<'PY'
import sys
import cairosvg

cairosvg.svg2png(
    url=sys.argv[1],
    write_to=sys.argv[2],
    output_width=1024,
    output_height=1024,
)
PY

file "$OUTPUT"
