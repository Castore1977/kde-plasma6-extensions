#!/usr/bin/env bash
set -euo pipefail

DATA_DIR="$HOME/.local/share/breeze-accent-aurorae"
AURORAE_DIR="$HOME/.local/share/aurorae/themes"
SYSTEMD_USER_DIR="$HOME/.config/systemd/user"

if command -v systemctl >/dev/null 2>&1; then
    systemctl --user disable --now breeze-accent-aurorae.path 2>/dev/null || true
    systemctl --user disable breeze-accent-aurorae.service 2>/dev/null || true
fi

rm -f "$SYSTEMD_USER_DIR/breeze-accent-aurorae.path" \
      "$SYSTEMD_USER_DIR/breeze-accent-aurorae.service"

if command -v systemctl >/dev/null 2>&1; then
    systemctl --user daemon-reload 2>/dev/null || true
fi

rm -rf "$DATA_DIR" \
       "$AURORAE_DIR/BreezeAccent" \
       "$AURORAE_DIR/BreezeAnthraciteAccent"

# Reset to standard Breeze window decoration if one of our Aurorae themes was active
if command -v kreadconfig6 >/dev/null 2>&1 && command -v kwriteconfig6 >/dev/null 2>&1; then
    CURRENT_THEME="$(kreadconfig6 --file kwinrc --group org.kde.kdecoration2 --key theme 2>/dev/null || true)"
    if [[ "$CURRENT_THEME" == "__aurorae__svg__BreezeAccent" || "$CURRENT_THEME" == "__aurorae__svg__BreezeAnthraciteAccent" ]]; then
        kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key library org.kde.breeze
        kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key theme Breeze
        if command -v qdbus6 >/dev/null 2>&1; then
            qdbus6 org.kde.KWin /KWin reconfigure >/dev/null 2>&1 || true
        fi
    fi
fi

echo "breeze-accent-aurorae removed and default Breeze decoration restored (if active)."
