# KDE Plasma 6 Extensions Suite

> **[Leggi in Italiano](README.it.md)** | **Platform:** Linux — KDE Plasma 6 (Wayland & X11) | **License:** GPL-3.0-or-later

**Direct Downloads (Latest Release):**
- **[Download Complete Manual — English (PDF)](https://github.com/Castore1977/kde-plasma6-extensions/releases/latest/download/Manual_EN.pdf)**
- **[Scarica Manuale Completo — Italiano (PDF)](https://github.com/Castore1977/kde-plasma6-extensions/releases/latest/download/Manuale_IT.pdf)**
- **[All Release Packages (`.kwinscript`, `.tar.gz`, PDFs)](https://github.com/Castore1977/kde-plasma6-extensions/releases/latest)**

A clean, modular collection of **KDE Plasma 6** extensions and desktop utilities designed for a fast, distraction-free dark workflow:

| Module | What it does | Path |
| :--- | :--- | :--- |
| **TileWindows** | Lightweight Master/Stack KWin tiling script (2/3 or 1/2 main area, right stack split in two, 4th-window overflow, GNOME-style dynamic virtual desktops, drag-and-drop swap, full keyboard shortcuts). | [`tilewindows/`](tilewindows/) |
| **BreezeAccent Aurorae** | Python generator + `systemd --user` watcher that builds dark rounded Aurorae v2 window decorations (`BreezeAccent` and `BreezeAnthraciteAccent`) automatically synced to your KDE accent color. | [`breeze-accent-aurorae/`](breeze-accent-aurorae/) |
| **Tema KDE** | `BreezeBlack` & `BreezeAnthracite` dark color schemes, one-command theme switcher (`cambia_tema.sh`), and a Plasma 6 theme snapshot/restore script (`recupera_tema_kde.sh`). | [`tema-kde/`](tema-kde/) |

---

## Documentation

Read directly on GitHub or download the complete printable **PDF Manuals** (`Manual_EN.pdf` / `Manuale_IT.pdf`) from the **[Releases](../../releases)** page:

- **English:** [Installation Guide](docs/en/installation.md) · [User Guide](docs/en/user-guide.md)
- **Italiano:** [Guida all'Installazione](docs/it/installazione.md) · [Guida all'Uso](docs/it/guida-uso.md)

---

## Quick Start (Linux / KDE Plasma 6)

### Option 1 — Clone & install everything
```bash
git clone https://github.com/Castore1977/kde-plasma6-extensions.git
cd kde-plasma6-extensions
./install.sh
```

Or install only the modules you want:
```bash
./install.sh --tilewindows
./install.sh --themes --aurorae
```

After installing **TileWindows**, enable it in:
**System Settings → Window Management → KWin Scripts → TileWindows**

### Option 2 — Download from GitHub Releases (no `git` required)
1. Open the **[Latest Release](../../releases/latest)**.
2. Download `kde-plasma6-extensions-vX.Y.Z.tar.gz` (full suite) or `tilewindows-vX.Y.Z.kwinscript` (installable directly from *System Settings → KWin Scripts → Install from File...*).
3. Download `Manual_EN.pdf` or `Manuale_IT.pdf` if you want offline manuals.

### Uninstall
```bash
./uninstall.sh             # removes all modules
./uninstall.sh --aurorae   # removes a single module
```

---

## Requirements

- **Linux** with **KDE Plasma 6** (tested on CachyOS / Arch Linux; works on Fedora KDE, openSUSE, Kubuntu 24.10+, Neon, etc.)
- KDE CLI tools included with Plasma 6: `kpackagetool6`, `kreadconfig6`, `kwriteconfig6`, `qdbus6`, `plasma-apply-colorscheme`
- `python3` (standard library only — zero external pip packages required)
- `systemd --user` (optional, for automatic accent-color watching in `breeze-accent-aurorae`)
