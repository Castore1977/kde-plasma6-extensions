# Installation Guide (Linux — KDE Plasma 6)

This guide explains how to install, verify, update, and uninstall the **KDE Plasma 6 Extensions Suite** (`TileWindows`, `BreezeAccent Aurorae`, and `Tema KDE`).

> **Note on Operating Systems:** All modules in this repository are native **KDE Plasma 6** components and target **Linux only** (Wayland and X11).

---

## 1. Prerequisites

Make sure you are running **KDE Plasma 6** and have standard Plasma CLI utilities and Python 3 available:

```bash
command -v kpackagetool6 kreadconfig6 kwriteconfig6 qdbus6 plasma-apply-colorscheme python3
```

No external Python packages are required — `breeze-accent-aurorae` uses only the Python 3 standard library.

> **Arch / CachyOS note:** On Arch-based distros, `qdbus6` is provided by `qt6-tools`, and `kpackagetool6`/`kreadconfig6`/`kwriteconfig6` are installed by default with KDE Plasma 6.

---

## 2. Installation Methods

### Method A — Full or Modular Installation via Terminal (Recommended)

1. Download the repository (either with `git` or by extracting the `.tar.gz` from **GitHub Releases**):

   ```bash
   git clone https://github.com/Castore1977/kde-plasma6-extensions.git
   cd kde-plasma6-extensions
   ```

2. Run the unified installer:

   ```bash
   # Install all 3 modules (recommended)
   ./install.sh
   ```

   Or select specific modules only:

   ```bash
   ./install.sh --tilewindows            # Only TileWindows KWin script
   ./install.sh --themes                 # Only BreezeBlack & BreezeAnthracite color schemes
   ./install.sh --aurorae                # Only BreezeAccent Aurorae decorations & systemd sync
   ./install.sh --themes --aurorae       # Combine multiple flags
   ```

3. **Enable TileWindows in KDE Plasma 6:**
   - Open **System Settings → Window Management → KWin Scripts**.
   - Check the box next to **TileWindows**.
   - Click **Apply**.

---

### Method B — GUI-Only Installation of TileWindows (`.kwinscript`)

If you only want **TileWindows** and prefer not to use the terminal:

1. Download `tilewindows-vX.Y.Z.kwinscript` from the **[GitHub Releases](../../releases/latest)** page.
2. Open **System Settings → Window Management → KWin Scripts**.
3. Click **Install from File...** and select the downloaded `.kwinscript` file.
4. Enable **TileWindows** in the list and click **Apply**.

---

## 3. What Gets Installed Where

All files are installed strictly in your user home directory (no `sudo` required):

| Module | Installed Paths |
| :--- | :--- |
| **TileWindows** | `~/.local/share/kwin/scripts/tilewindows/` |
| **BreezeAccent Aurorae** | `~/.local/share/breeze-accent-aurorae/generate_theme.py`<br>`~/.local/share/aurorae/themes/BreezeAccent/`<br>`~/.local/share/aurorae/themes/BreezeAnthraciteAccent/`<br>`~/.config/systemd/user/breeze-accent-aurorae.service`<br>`~/.config/systemd/user/breeze-accent-aurorae.path` |
| **Tema KDE** | `~/.local/share/color-schemes/BreezeAnthracite.colors`<br>`~/.local/share/color-schemes/BreezeBlack.colors` |

---

## 4. Verifying the Installation

Run these quick checks in your terminal:

```bash
# 1. Confirm TileWindows is registered with KWin
kpackagetool6 -t KWin/Script -s tilewindows

# 2. Confirm the Aurorae accent-color watcher is active
systemctl --user status breeze-accent-aurorae.path

# 3. Confirm custom color schemes are installed
ls -l ~/.local/share/color-schemes/Breeze*.colors
```

---

## 5. Updating

To update to a newer version (or sync a second PC):

```bash
cd kde-plasma6-extensions
git pull
./install.sh --tilewindows   # or ./install.sh for the full suite
```

The installer automatically updates `tilewindows` via `kpackagetool6 -u`, refreshes the Aurorae themes, and updates the color schemes safely.

To reload **TileWindows** immediately in KWin without logging out (as an alternative to toggling it in *System Settings → KWin Scripts*):

```bash
kwriteconfig6 --file kwinrc --group Plugins --key tilewindowsEnabled false && qdbus6 org.kde.KWin /KWin reconfigure
sleep 0.5
kwriteconfig6 --file kwinrc --group Plugins --key tilewindowsEnabled true && qdbus6 org.kde.KWin /KWin reconfigure
```

---

## 6. Uninstallation

To remove all modules cleanly and restore the default Breeze window decoration:

```bash
./uninstall.sh
```

Or remove a single module:

```bash
./uninstall.sh --tilewindows
./uninstall.sh --aurorae
./uninstall.sh --themes
```
