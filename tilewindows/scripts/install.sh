#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PLUGIN_ID="tilewindows"

if ! command -v kpackagetool6 >/dev/null 2>&1; then
    echo "Errore: kpackagetool6 non trovato." >&2
    exit 1
fi

if kpackagetool6 -t KWin/Script -s "$PLUGIN_ID" >/dev/null 2>&1; then
    kpackagetool6 -t KWin/Script -u "$SCRIPT_DIR"
    echo "TileWindows aggiornato."
else
    kpackagetool6 -t KWin/Script -i "$SCRIPT_DIR"
    echo "TileWindows installato."
fi

echo "Abilitalo in: Impostazioni di sistema -> Gestione delle finestre -> Script di KWin"
