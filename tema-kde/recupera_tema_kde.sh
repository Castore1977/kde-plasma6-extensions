#!/usr/bin/env bash
# Recupera e salva la configurazione attuale del tema KDE Plasma 6
# Uso: ./recupera_tema_kde.sh [cartella_output]

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
TIMESTAMP="$(date +%Y-%m-%d_%H-%M-%S)"
OUT_BASE="${1:-${SCRIPT_DIR}/backups}"
OUT_DIR="${OUT_BASE}/tema_${TIMESTAMP}"

for cmd in kreadconfig6; do
    if ! command -v "$cmd" >/dev/null 2>&1; then
        echo "Errore: comando '$cmd' non trovato." >&2
        exit 1
    fi
done

read_cfg() {
    local file="$1" group="$2" key="$3" default_val="${4:-}"
    local val
    val="$(kreadconfig6 --file "$file" --group "$group" --key "$key" --default "$default_val" 2>/dev/null || true)"
    printf '%s' "${val:-$default_val}"
}

LOOK_AND_FEEL="$(read_cfg kdeglobals KDE LookAndFeelPackage 'non impostato')"
COLOR_SCHEME="$(read_cfg kdeglobals General ColorScheme 'BreezeLight')"
ACCENT_COLOR="$(read_cfg kdeglobals General AccentColor 'predefinito')"
WIDGET_STYLE="$(read_cfg kdeglobals KDE widgetStyle 'breeze')"
ICON_THEME="$(read_cfg kdeglobals Icons Theme 'breeze')"
PLASMA_STYLE="$(read_cfg plasmarc Theme name 'default')"
CURSOR_THEME="$(read_cfg kcminputrc Mouse cursorTheme 'breeze_cursors')"
CURSOR_SIZE="$(read_cfg kcminputrc Mouse cursorSize '24')"
KWIN_LIB="$(read_cfg kwinrc org.kde.kdecoration2 library 'org.kde.breeze')"
KWIN_THEME="$(read_cfg kwinrc org.kde.kdecoration2 theme 'Breeze')"

FONT_GENERAL="$(read_cfg kdeglobals General font 'predefinito')"
FONT_FIXED="$(read_cfg kdeglobals General fixed 'predefinito')"
FONT_SMALL="$(read_cfg kdeglobals General smallestReadableFont 'predefinito')"
FONT_TOOLBAR="$(read_cfg kdeglobals General toolBarFont 'predefinito')"
FONT_MENU="$(read_cfg kdeglobals General menuFont 'predefinito')"
FONT_WM="$(read_cfg kdeglobals WM activeFont 'predefinito')"

GTK3_FONT="$(grep -E '^gtk-font-name=' "${HOME}/.config/gtk-3.0/settings.ini" 2>/dev/null | cut -d= -f2- || echo 'non impostato')"
GTK3_THEME="$(grep -E '^gtk-theme-name=' "${HOME}/.config/gtk-3.0/settings.ini" 2>/dev/null | cut -d= -f2- || echo 'non impostato')"

mkdir -p "$OUT_DIR/config"

SUMMARY_FILE="${OUT_DIR}/riepilogo.txt"
cat > "$SUMMARY_FILE" <<EOF
=== Tema KDE Plasma Attuale (${TIMESTAMP}) ===
Look & Feel (Tema globale) : ${LOOK_AND_FEEL}
Schema colori              : ${COLOR_SCHEME}
Colore d'accento           : ${ACCENT_COLOR}
Stile applicazioni (Qt)    : ${WIDGET_STYLE}
Stile di Plasma            : ${PLASMA_STYLE}
Decorazione finestre       : ${KWIN_LIB} / ${KWIN_THEME}
Icone                      : ${ICON_THEME}
Cursore                    : ${CURSOR_THEME} (size: ${CURSOR_SIZE})

--- Font ---
Generale                   : ${FONT_GENERAL}
Larghezza fissa (Mono)     : ${FONT_FIXED}
Carattere più piccolo      : ${FONT_SMALL}
Barra degli strumenti      : ${FONT_TOOLBAR}
Menu                       : ${FONT_MENU}
Titolo finestre (WM)       : ${FONT_WM}
GTK 3/4 Font               : ${GTK3_FONT}
GTK 3/4 Tema               : ${GTK3_THEME}
EOF

# Copia file di configurazione rilevanti
for cfg in kdeglobals plasmarc kwinrc kcminputrc kscreenlockerrc konsolerc; do
    if [[ -f "${HOME}/.config/${cfg}" ]]; then
        cp -a "${HOME}/.config/${cfg}" "${OUT_DIR}/config/${cfg}"
    fi
done

for gtk_ver in gtk-3.0 gtk-4.0; do
    if [[ -f "${HOME}/.config/${gtk_ver}/settings.ini" ]]; then
        cp -a "${HOME}/.config/${gtk_ver}/settings.ini" "${OUT_DIR}/config/${gtk_ver}-settings.ini"
    fi
done

# Copia il file .colors attivo se trovato
COLOR_FILE_USER="${HOME}/.local/share/color-schemes/${COLOR_SCHEME}.colors"
COLOR_FILE_SYS="/usr/share/color-schemes/${COLOR_SCHEME}.colors"
if [[ -f "$COLOR_FILE_USER" ]]; then
    cp -a "$COLOR_FILE_USER" "${OUT_DIR}/${COLOR_SCHEME}.colors"
elif [[ -f "$COLOR_FILE_SYS" ]]; then
    cp -a "$COLOR_FILE_SYS" "${OUT_DIR}/${COLOR_SCHEME}.colors"
fi

# Crea script di ripristino rapido
cat > "${OUT_DIR}/ripristina.sh" <<'RESTORE_EOF'
#!/usr/bin/env bash
set -euo pipefail
SNAP_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

for cfg in kdeglobals plasmarc kwinrc kcminputrc kscreenlockerrc konsolerc; do
    if [[ -f "${SNAP_DIR}/config/${cfg}" ]]; then
        cp -a "${SNAP_DIR}/config/${cfg}" "${HOME}/.config/${cfg}"
    fi
done

for gtk_ver in gtk-3.0 gtk-4.0; do
    if [[ -f "${SNAP_DIR}/config/${gtk_ver}-settings.ini" ]]; then
        mkdir -p "${HOME}/.config/${gtk_ver}"
        cp -a "${SNAP_DIR}/config/${gtk_ver}-settings.ini" "${HOME}/.config/${gtk_ver}/settings.ini"
    fi
done

if command -v qdbus6 >/dev/null 2>&1; then
    qdbus6 org.kde.KWin /KWin reconfigure >/dev/null 2>&1 || true
fi

echo "Configurazione ripristinata da: ${SNAP_DIR}"
echo "Per applicare completamente eventuali cambi di font o stile, potrebbe essere necessario riavviare la sessione."
RESTORE_EOF
chmod +x "${OUT_DIR}/ripristina.sh"

cat "$SUMMARY_FILE"
echo ""
echo "Snapshot salvato in: ${OUT_DIR}"
echo "Per ripristinare in futuro: ${OUT_DIR}/ripristina.sh"
