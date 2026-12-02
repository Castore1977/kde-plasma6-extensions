#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DATA_DIR="$HOME/.local/share/breeze-accent-aurorae"
SYSTEMD_USER_DIR="$HOME/.config/systemd/user"

mkdir -p "$DATA_DIR" "$SYSTEMD_USER_DIR"
install -m 755 "$SCRIPT_DIR/generate_theme.py" "$DATA_DIR/generate_theme.py"

CURRENT_THEME=""
CURRENT_SCHEME=""
if command -v kreadconfig6 >/dev/null 2>&1; then
    CURRENT_THEME="$(kreadconfig6 --file kwinrc --group org.kde.kdecoration2 --key theme 2>/dev/null || true)"
    CURRENT_SCHEME="$(kreadconfig6 --file kdeglobals --group General --key ColorScheme 2>/dev/null || true)"
fi

if [[ "$CURRENT_THEME" == "__aurorae__svg__BreezeAnthraciteAccent" || "$CURRENT_THEME" == "__aurorae__svg__BreezeAccent" ]]; then
    TARGET_THEME="$CURRENT_THEME"
elif [[ "$CURRENT_SCHEME" == "BreezeAnthracite" ]]; then
    TARGET_THEME="__aurorae__svg__BreezeAnthraciteAccent"
else
    TARGET_THEME="__aurorae__svg__BreezeAccent"
fi

kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key library org.kde.kwin.aurorae.v2
kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key theme "$TARGET_THEME"

python3 "$DATA_DIR/generate_theme.py" --sync-all --reconfigure --force-reconfigure

cat > "$SYSTEMD_USER_DIR/breeze-accent-aurorae.service" <<EOF
[Unit]
Description=Sync BreezeAccent and BreezeAnthraciteAccent Aurorae themes with KDE accent color
After=graphical-session.target

[Service]
Type=oneshot
ExecStart=/usr/bin/python3 %h/.local/share/breeze-accent-aurorae/generate_theme.py --sync-all --reconfigure

[Install]
WantedBy=graphical-session.target
EOF

cat > "$SYSTEMD_USER_DIR/breeze-accent-aurorae.path" <<EOF
[Unit]
Description=Watch KDE kdeglobals for accent color changes

[Path]
PathChanged=%h/.config/kdeglobals

[Install]
WantedBy=default.target
EOF

if command -v systemctl >/dev/null 2>&1; then
    systemctl --user daemon-reload
    systemctl --user enable breeze-accent-aurorae.service
    systemctl --user enable --now breeze-accent-aurorae.path
fi

echo "Temi Aurorae aggiornati, tema attivo '${TARGET_THEME}' applicato e sincronizzazione automatica attivata."
