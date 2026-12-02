#!/usr/bin/env bash
# Unified installer for KDE Plasma 6 Extensions Suite
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

INSTALL_TILEWINDOWS=0
INSTALL_AURORAE=0
INSTALL_THEMES=0

usage() {
    cat <<'EOF'
Usage: ./install.sh [OPTIONS]

Install all or selected modules of the KDE Plasma 6 Extensions suite.
If no option is provided, all modules are installed.

Options:
  --all          Install all modules (default)
  --tilewindows  Install TileWindows KWin script
  --themes       Install BreezeBlack & BreezeAnthracite color schemes
  --aurorae      Install BreezeAccent Aurorae decorations & systemd auto-sync
  -h, --help     Show this help message
EOF
}

if [[ $# -eq 0 ]]; then
    INSTALL_TILEWINDOWS=1
    INSTALL_THEMES=1
    INSTALL_AURORAE=1
else
    for arg in "$@"; do
        case "$arg" in
            --all)
                INSTALL_TILEWINDOWS=1
                INSTALL_THEMES=1
                INSTALL_AURORAE=1
                ;;
            --tilewindows)
                INSTALL_TILEWINDOWS=1
                ;;
            --themes)
                INSTALL_THEMES=1
                ;;
            --aurorae)
                INSTALL_AURORAE=1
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

if [[ "$INSTALL_THEMES" -eq 1 ]]; then
    echo "==> Installing custom KDE color schemes (BreezeBlack & BreezeAnthracite)..."
    bash "$SCRIPT_DIR/tema-kde/install.sh"
fi

if [[ "$INSTALL_AURORAE" -eq 1 ]]; then
    echo "==> Installing BreezeAccent Aurorae window decorations & auto-sync..."
    bash "$SCRIPT_DIR/breeze-accent-aurorae/install.sh"
fi

if [[ "$INSTALL_TILEWINDOWS" -eq 1 ]]; then
    echo "==> Installing TileWindows KWin script..."
    bash "$SCRIPT_DIR/tilewindows/scripts/install.sh"
fi

echo ""
echo "Done! Remember to enable TileWindows in:"
echo "  System Settings -> Window Management -> KWin Scripts -> TileWindows"
