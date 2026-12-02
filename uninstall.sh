#!/usr/bin/env bash
# Unified uninstaller for KDE Plasma 6 Extensions Suite
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

REMOVE_TILEWINDOWS=0
REMOVE_AURORAE=0
REMOVE_THEMES=0

usage() {
    cat <<'EOF'
Usage: ./uninstall.sh [OPTIONS]

Uninstall all or selected modules of the KDE Plasma 6 Extensions suite.
If no option is provided, all modules are uninstalled.

Options:
  --all          Uninstall all modules (default)
  --tilewindows  Uninstall TileWindows KWin script
  --aurorae      Uninstall BreezeAccent Aurorae decorations & systemd auto-sync
  --themes       Uninstall BreezeBlack & BreezeAnthracite color schemes
  -h, --help     Show this help message
EOF
}

if [[ $# -eq 0 ]]; then
    REMOVE_TILEWINDOWS=1
    REMOVE_AURORAE=1
    REMOVE_THEMES=1
else
    for arg in "$@"; do
        case "$arg" in
            --all)
                REMOVE_TILEWINDOWS=1
                REMOVE_AURORAE=1
                REMOVE_THEMES=1
                ;;
            --tilewindows)
                REMOVE_TILEWINDOWS=1
                ;;
            --aurorae)
                REMOVE_AURORAE=1
                ;;
            --themes)
                REMOVE_THEMES=1
                ;;
            -h|--help)
                usage
                exit 0
                ;;
            *)
                echo "Unknown option: $arg" >&2
                usage >&2
                exit 1
                ;;
        esac
    done
fi

if [[ "$REMOVE_TILEWINDOWS" -eq 1 ]]; then
    echo "==> Removing TileWindows KWin script..."
    bash "$SCRIPT_DIR/tilewindows/scripts/uninstall.sh"
fi

if [[ "$REMOVE_AURORAE" -eq 1 ]]; then
    echo "==> Removing BreezeAccent Aurorae window decorations & auto-sync..."
    bash "$SCRIPT_DIR/breeze-accent-aurorae/uninstall.sh"
fi

if [[ "$REMOVE_THEMES" -eq 1 ]]; then
    echo "==> Removing custom KDE color schemes..."
    bash "$SCRIPT_DIR/tema-kde/uninstall.sh"
fi

echo ""
echo "Uninstallation complete."
