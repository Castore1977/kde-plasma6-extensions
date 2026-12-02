#!/usr/bin/env bash
# Passa rapidamente tra il tema Antracite e il tema Nero originale,
# mantenendo font, stile Breeze, colore d'accento e icone.
# Uso: ./cambia_tema.sh [antracite|nero]

set -euo pipefail

MODE="${1:-}"
if [[ "$MODE" != "antracite" && "$MODE" != "nero" ]]; then
    echo "Uso: $0 [antracite|nero]" >&2
    exit 1
fi

for cmd in plasma-apply-colorscheme kwriteconfig6 qdbus6; do
    if ! command -v "$cmd" >/dev/null 2>&1; then
        echo "Errore: comando '$cmd' non trovato." >&2
        exit 1
    fi
done

if [[ "$MODE" == "antracite" ]]; then
    COLOR_SCHEME="BreezeAnthracite"
    AURORAE_THEME="__aurorae__svg__BreezeAnthraciteAccent"
else
    COLOR_SCHEME="BreezeBlack"
    AURORAE_THEME="__aurorae__svg__BreezeAccent"
fi

CURRENT_ACCENT=""
if command -v kreadconfig6 >/dev/null 2>&1; then
    CURRENT_ACCENT="$(kreadconfig6 --file kdeglobals --group General --key AccentColor 2>/dev/null || true)"
fi

plasma-apply-colorscheme "$COLOR_SCHEME"
if [[ -n "$CURRENT_ACCENT" ]]; then
    kwriteconfig6 --file kdeglobals --group General --key AccentColor "$CURRENT_ACCENT"
    kwriteconfig6 --file kdeglobals --group General --key LastUsedCustomAccentColor "$CURRENT_ACCENT"
fi
kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key library "org.kde.kwin.aurorae.v2"
kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key theme "$AURORAE_THEME"

SYNC_SCRIPT="$HOME/.local/share/breeze-accent-aurorae/generate_theme.py"
if [[ -f "$SYNC_SCRIPT" ]]; then
    python3 "$SYNC_SCRIPT" --sync-all --reconfigure --force-reconfigure
else
    qdbus6 org.kde.KWin /KWin reconfigure >/dev/null 2>&1 || true
fi

echo "Tema applicato: ${COLOR_SCHEME} (${AURORAE_THEME})"
