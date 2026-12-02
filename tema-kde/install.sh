#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
COLOR_DIR="$HOME/.local/share/color-schemes"

mkdir -p "$COLOR_DIR"
install -m 644 "$SCRIPT_DIR/color-schemes/BreezeAnthracite.colors" "$COLOR_DIR/BreezeAnthracite.colors"
install -m 644 "$SCRIPT_DIR/color-schemes/BreezeBlack.colors" "$COLOR_DIR/BreezeBlack.colors"

echo "Color schemes installed in $COLOR_DIR:"
echo "  - BreezeAnthracite.colors"
echo "  - BreezeBlack.colors"
echo "Switch anytime with: $SCRIPT_DIR/cambia_tema.sh [antracite|nero]"
