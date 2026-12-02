# Suite Estensioni KDE Plasma 6

> **[Read in English](README.md)** | **Piattaforma:** Linux — KDE Plasma 6 (Wayland & X11) | **Licenza:** GPL-3.0-or-later

**Download Diretti (Ultima Release):**
- **[Scarica Manuale Completo — Italiano (PDF)](https://github.com/Castore1977/kde-plasma6-extensions/releases/latest/download/Manuale_IT.pdf)**
- **[Download Complete Manual — English (PDF)](https://github.com/Castore1977/kde-plasma6-extensions/releases/latest/download/Manual_EN.pdf)**
- **[Tutti i pacchetti della Release (`.kwinscript`, `.tar.gz`, PDF)](https://github.com/Castore1977/kde-plasma6-extensions/releases/latest)**

Una raccolta modulare di estensioni e utility per **KDE Plasma 6** pensata per un flusso di lavoro scuro, pulito e produttivo:

| Modulo | Cosa fa | Cartella |
| :--- | :--- | :--- |
| **TileWindows** | Script KWin leggero di tiling Master/Stack (finestra principale 2/3 o 1/2, colonna destra divisa in due, overflow alla 4ª finestra, desktop virtuali dinamici stile GNOME, scambio con drag & drop e scorciatoie da tastiera). | [`tilewindows/`](tilewindows/) |
| **BreezeAccent Aurorae** | Generatore Python + watcher `systemd --user` che crea decorazioni finestre Aurorae v2 scure con bordi arrotondati (`BreezeAccent` e `BreezeAnthraciteAccent`) sincronizzate automaticamente con il colore d'accento KDE. | [`breeze-accent-aurorae/`](breeze-accent-aurorae/) |
| **Tema KDE** | Schemi colori scuri `BreezeBlack` e `BreezeAnthracite`, script di cambio rapido tema (`cambia_tema.sh`) e strumento di snapshot/ripristino del tema Plasma 6 (`recupera_tema_kde.sh`). | [`tema-kde/`](tema-kde/) |

---

## Documentazione

Puoi leggere le guide direttamente qui su GitHub oppure scaricare i **Manuali PDF completi** (`Manuale_IT.pdf` / `Manual_EN.pdf`) dalla pagina **[Releases](../../releases)**:

- **Italiano:** [Guida all'Installazione](docs/it/installazione.md) · [Guida all'Uso](docs/it/guida-uso.md)
- **English:** [Installation Guide](docs/en/installation.md) · [User Guide](docs/en/user-guide.md)

---

## Avvio Rapido (Linux / KDE Plasma 6)

### Opzione 1 — Clona e installa tutto
```bash
git clone https://github.com/Castore1977/kde-plasma6-extensions.git
cd kde-plasma6-extensions
./install.sh
```

Oppure installa solo i moduli che preferisci:
```bash
./install.sh --tilewindows
./install.sh --themes --aurorae
```

Dopo aver installato **TileWindows**, attivalo da:
**Impostazioni di sistema → Gestione delle finestre → Script di KWin → TileWindows**

### Opzione 2 — Scarica da GitHub Releases (senza `git`)
1. Apri l'**[ultima Release](../../releases/latest)**.
2. Scarica `kde-plasma6-extensions-vX.Y.Z.tar.gz` (suite completa) oppure `tilewindows-vX.Y.Z.kwinscript` (installabile direttamente da *Impostazioni di sistema → Script di KWin → Installa da file...*).
3. Scarica `Manuale_IT.pdf` (o `Manual_EN.pdf`) per avere il manuale offline.

### Disinstallazione
```bash
./uninstall.sh             # rimuove tutti i moduli
./uninstall.sh --aurorae   # rimuove un solo modulo
```

---

## Requisiti

- **Linux** con **KDE Plasma 6** (testato su CachyOS / Arch Linux; compatibile con Fedora KDE, openSUSE, KDE Neon, Kubuntu 24.10+, ecc.)
- Strumenti KDE inclusi in Plasma 6: `kpackagetool6`, `kreadconfig6`, `kwriteconfig6`, `qdbus6`, `plasma-apply-colorscheme`
- `python3` (solo libreria standard — nessuna dipendenza `pip` esterna)
- `systemd --user` (opzionale, per l'aggiornamento automatico del colore d'accento in `breeze-accent-aurorae`)
