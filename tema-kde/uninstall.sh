#!/usr/bin/env bash
set -euo pipefail

COLOR_DIR="$HOME/.local/share/color-schemes"

rm -f "$COLOR_DIR/BreezeAnthracite.colors" \
      "$COLOR_DIR/BreezeBlack.colors"

echo "Custom color schemes (BreezeAnthracite, BreezeBlack) removed from $COLOR_DIR."
