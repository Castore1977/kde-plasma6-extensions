# User Guide

This manual covers daily usage, keyboard shortcuts, settings, and troubleshooting for all three modules in the **KDE Plasma 6 Extensions Suite**.

---

## 1. TileWindows (KWin Tiling Script)

**TileWindows** brings a clean Master/Stack tiling workflow (inspired by the GNOME `TileWindows` extension) to KDE Plasma 6.

### Layout Behavior (Max 3 Tiled Windows per Virtual Desktop)

- **1 window:** Occupies the full usable work area (respecting the configured gap).
- **2 windows:** Left **Main** area (**2/3** by default, or **1/2** via settings) and right **Stack** area.
- **3 windows:** Left **Main** area + right **Stack** split vertically in two (top/bottom), automatically respecting each window's minimum height.
- **4th window (Overflow):** Automatically moved to an empty virtual desktop, or triggers creation of a new virtual desktop.
- **Dynamic Virtual Desktops (GNOME-style):** Keeps an empty virtual desktop on the right and automatically cleans up empty intermediate desktops when windows close.
- **Auto-switch to Occupied Desktop on Close:** When you close the last application on the current desktop, automatically switches to the nearest non-empty desktop to the left (falling back to the nearest non-empty desktop to the right if none exist to the left; stays put if all desktops are empty or if you manually navigated to an empty desktop).
- **Floating & Dialog Windows:** Dialogs, utility popups, and windows that do not fit minimum size constraints are kept floating and automatically centered.
- **Mouse Drag & Drop:** Dragging one tiled window onto another on the same desktop swaps their positions.

### Keyboard Shortcuts

All shortcuts can be customized in **System Settings → Keyboard → Shortcuts → KWin**:

| Shortcut | Action |
| :--- | :--- |
| `Meta + Return` | Swap focused window with the Main window |
| `Meta + Shift + F` | Toggle floating mode on the focused window |
| `Meta + Shift + T` | Pause / Resume automatic tiling |
| `Meta + Alt + Left / Right / Up / Down` | Move focus in the chosen direction |
| `Meta + Shift + Left / Right / Up / Down` | Swap focused window with the neighbor in that direction |

> **Tip:** `Meta + Shift + Arrows` is used instead of `Meta + Arrows` so it does not conflict with KDE Plasma's built-in Quick Tile shortcuts.

### Configuration Options

Open **System Settings → Window Management → KWin Scripts**, click the **gear icon** next to **TileWindows**:

| Setting | Default | Description |
| :--- | :---: | :--- |
| **Tiling enabled** | `On` | Enables or disables automatic tiling |
| **Window gap (px)** | `8 px` | Space around and between tiled windows (`0–64 px`) |
| **4th-window overflow** | `On` | Creates a new virtual desktop when a desktop already has 3 tiled windows |
| **Floating windows** | `On` | Automatically centers dialogs and floating windows |
| **Dynamic desktops** | `On` | GNOME-style dynamic desktops (keeps an empty desktop on the right, removes empty ones) |
| **Empty desktop after close** | `On` | Switches to the nearest non-empty desktop (left first, fallback right) when the last app on the current desktop closes |
| **Main window ratio** | `2/3 (67%)` | Choose between `2/3 (67%)` and `1/2 (50%)` for the left Main column |

---

## 2. BreezeAccent Aurorae (Dynamic Accent Window Decorations)

**BreezeAccent Aurorae** generates two dark, rounded (6 px radius, 2 px accent border) Aurorae v2 window decorations whose borders and circular titlebar buttons match your current KDE Plasma accent color:

- **`BreezeAccent`** — Pure black titlebar paired with `BreezeBlack`.
- **`BreezeAnthraciteAccent`** — Dark anthracite titlebar paired with `BreezeAnthracite`.

### Automatic Sync

Once installed, the `systemd --user` path unit (`breeze-accent-aurorae.path`) watches `~/.config/kdeglobals`. Whenever you change your accent color in **System Settings → Colors & Themes → Colors**, the SVG decorations regenerate automatically and KWin refreshes them within a second.

### Manual CLI Usage

You can also invoke the generator manually at any time:

```bash
# Regenerate both themes and refresh KWin if one of them is active
python3 ~/.local/share/breeze-accent-aurorae/generate_theme.py --sync-all --reconfigure

# Force a full KWin decoration cache refresh
python3 ~/.local/share/breeze-accent-aurorae/generate_theme.py --sync-all --reconfigure --force-reconfigure

# Generate only a single named theme
python3 ~/.local/share/breeze-accent-aurorae/generate_theme.py --name BreezeAccent
```

---

## 3. Tema KDE (Color Schemes, Quick Switcher & Backup)

### Switching Between Anthracite and Pure Black

Use `tema-kde/cambia_tema.sh` to toggle between **BreezeAnthracite** and **BreezeBlack** while keeping your current accent color, fonts, and icons intact:

```bash
# Switch to dark anthracite (BreezeAnthracite + BreezeAnthraciteAccent)
./tema-kde/cambia_tema.sh antracite

# Switch to pure black (BreezeBlack + BreezeAccent)
./tema-kde/cambia_tema.sh nero
```

### Backing Up & Restoring Your KDE Theme

Before experimenting with new Plasma themes, save a timestamped snapshot of your current visual configuration (`kdeglobals`, `plasmarc`, `kwinrc`, `kcminputrc`, `kscreenlockerrc`, `konsolerc`, GTK 3/4 settings, and active `.colors` file):

```bash
# Save snapshot under ./tema-kde/backups/tema_YYYY-MM-DD_HH-MM-SS/
./tema-kde/recupera_tema_kde.sh

# Or specify a custom backup directory
./tema-kde/recupera_tema_kde.sh ~/my-kde-backups
```

Each snapshot automatically includes:
- `riepilogo.txt` — human-readable summary of all active theme settings and fonts.
- `ripristina.sh` — one-command restore script:

```bash
./tema-kde/backups/tema_YYYY-MM-DD_HH-MM-SS/ripristina.sh
```

> **Privacy note:** The `backups/` directory is listed in `.gitignore` so personal KDE config snapshots are never committed to Git.

---

## 4. Troubleshooting

| Issue | Solution |
| :--- | :--- |
| **TileWindows does not react after installing** | Ensure it is checked in *System Settings → Window Management → KWin Scripts* and click **Apply**. Toggle off/on if upgrading an older version. |
| **Window border color did not update after changing KDE accent** | Run `systemctl --user status breeze-accent-aurorae.path` to verify the watcher is running, or trigger a forced refresh with `python3 ~/.local/share/breeze-accent-aurorae/generate_theme.py --sync-all --reconfigure --force-reconfigure`. |
| **`cambia_tema.sh` reports missing color scheme** | Run `./install.sh --themes` to install `BreezeAnthracite.colors` and `BreezeBlack.colors` into `~/.local/share/color-schemes/`. |
| **Need active-window visual contrast without Aurorae** | You can alternatively use KDE's built-in **Dim Inactive** desktop effect (*System Settings → Window Management → Desktop Effects*). |
