# Guida all'Installazione (Linux — KDE Plasma 6)

Questa guida spiega come installare, verificare, aggiornare e disinstallare la **Suite Estensioni KDE Plasma 6** (`TileWindows`, `BreezeAccent Aurorae` e `Tema KDE`).

> **Nota sul sistema operativo:** Tutti i moduli di questo repository sono componenti nativi per **KDE Plasma 6** e funzionano esclusivamente su **Linux** (Wayland e X11).

---

## 1. Prerequisiti

Assicurati di utilizzare **KDE Plasma 6** e di avere disponibili gli strumenti da riga di comando standard di Plasma e Python 3:

```bash
command -v kpackagetool6 kreadconfig6 kwriteconfig6 qdbus6 plasma-apply-colorscheme python3
```

Non è necessario installare pacchetti Python esterni: `breeze-accent-aurorae` usa solo la libreria standard di Python 3.

> **Nota per Arch / CachyOS:** Sulle distribuzioni basate su Arch, `qdbus6` è fornito dal pacchetto `qt6-tools`, mentre `kpackagetool6`, `kreadconfig6` e `kwriteconfig6` sono già inclusi in KDE Plasma 6.

---

## 2. Metodi di Installazione

### Metodo A — Installazione Completa o Modulare da Terminale (Consigliato)

1. Scarica il repository (con `git` oppure estraendo l'archivio `.tar.gz` da **GitHub Releases**):

   ```bash
   git clone https://github.com/Castore1977/kde-plasma6-extensions.git
   cd kde-plasma6-extensions
   ```

2. Avvia l'installer unificato:

   ```bash
   # Installa tutti e 3 i moduli (consigliato)
   ./install.sh
   ```

   Oppure seleziona solo i moduli desiderati:

   ```bash
   ./install.sh --tilewindows            # Solo lo script KWin TileWindows
   ./install.sh --themes                 # Solo gli schemi colori BreezeBlack e BreezeAnthracite
   ./install.sh --aurorae                # Solo decorazioni Aurorae + sincronizzazione systemd
   ./install.sh --themes --aurorae       # Puoi combinare più opzioni
   ```

3. **Attiva TileWindows in KDE Plasma 6:**
   - Apri **Impostazioni di sistema → Gestione delle finestre → Script di KWin**.
   - Spunta la casella accanto a **TileWindows**.
   - Fai clic su **Applica**.

---

### Metodo B — Installazione solo grafica di TileWindows (`.kwinscript`)

Se vuoi installare solo **TileWindows** senza usare il terminale:

1. Scarica `tilewindows-vX.Y.Z.kwinscript` dalla pagina **[GitHub Releases](../../releases/latest)**.
2. Apri **Impostazioni di sistema → Gestione delle finestre → Script di KWin**.
3. Fai clic su **Installa da file...** e seleziona il file `.kwinscript` scaricato.
4. Spunta **TileWindows** nell'elenco e fai clic su **Applica**.

---

## 3. Dove vengono installati i file

Tutti i file vengono installati esclusivamente nella tua cartella utente (non serve `sudo`):

| Modulo | Percorsi di installazione |
| :--- | :--- |
| **TileWindows** | `~/.local/share/kwin/scripts/tilewindows/` |
| **BreezeAccent Aurorae** | `~/.local/share/breeze-accent-aurorae/generate_theme.py`<br>`~/.local/share/aurorae/themes/BreezeAccent/`<br>`~/.local/share/aurorae/themes/BreezeAnthraciteAccent/`<br>`~/.config/systemd/user/breeze-accent-aurorae.service`<br>`~/.config/systemd/user/breeze-accent-aurorae.path` |
| **Tema KDE** | `~/.local/share/color-schemes/BreezeAnthracite.colors`<br>`~/.local/share/color-schemes/BreezeBlack.colors` |

---

## 4. Verifica dell'Installazione

Esegui questi controlli rapidi nel terminale:

```bash
# 1. Verifica che TileWindows sia registrato in KWin
kpackagetool6 -t KWin/Script -s tilewindows

# 2. Verifica che il watcher del colore d'accento sia attivo
systemctl --user status breeze-accent-aurorae.path

# 3. Verifica la presenza degli schemi colori personalizzati
ls -l ~/.local/share/color-schemes/Breeze*.colors
```

---

## 5. Aggiornamento

Per aggiornare a una nuova versione (o sincronizzare un secondo PC):

```bash
cd kde-plasma6-extensions
git pull
./install.sh --tilewindows   # oppure ./install.sh per tutta la suite
```

Lo script aggiorna automaticamente `tilewindows` tramite `kpackagetool6 -u`, rigenera i temi Aurorae e aggiorna gli schemi colori.

Per ricaricare subito **TileWindows** in KWin senza disconnetterti (in alternativa al toggle manuale in *Impostazioni di sistema → Script di KWin*):

```bash
kwriteconfig6 --file kwinrc --group Plugins --key tilewindowsEnabled false && qdbus6 org.kde.KWin /KWin reconfigure
sleep 0.5
kwriteconfig6 --file kwinrc --group Plugins --key tilewindowsEnabled true && qdbus6 org.kde.KWin /KWin reconfigure
```

---

## 6. Disinstallazione

Per rimuovere tutti i moduli in modo pulito e ripristinare la decorazione finestre Breeze predefinita:

```bash
./uninstall.sh
```

Oppure per rimuovere un singolo modulo:

```bash
./uninstall.sh --tilewindows
./uninstall.sh --aurorae
./uninstall.sh --themes
```
