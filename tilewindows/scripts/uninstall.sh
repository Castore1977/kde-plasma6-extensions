#!/usr/bin/env bash
set -euo pipefail

PLUGIN_ID="tilewindows"

if ! command -v kpackagetool6 >/dev/null 2>&1; then
    echo "Error: kpackagetool6 not found." >&2
    exit 1
fi

if kpackagetool6 -t KWin/Script -s "$PLUGIN_ID" >/dev/null 2>&1; then
    kpackagetool6 -t KWin/Script -r "$PLUGIN_ID"
    echo "TileWindows removed."
else
    echo "TileWindows is not installed."
fi
