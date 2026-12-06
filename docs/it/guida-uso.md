# Guida all'Uso

Questo manuale descrive l'utilizzo quotidiano, le scorciatoie da tastiera, le opzioni di configurazione e la risoluzione dei problemi per tutti e tre i moduli della **Suite Estensioni KDE Plasma 6**.

---

## 1. TileWindows (Script di Tiling per KWin)

**TileWindows** porta su KDE Plasma 6 un tiling Master/Stack essenziale e prevedibile, ispirato all'omonima estensione GNOME.

### Comportamento del Layout (max 3 finestre per desktop virtuale)

- **1 finestra:** Occupa l'intera area utile dello schermo (rispettando il gap configurato).
- **2 finestre:** Colonna sinistra **Principale (Main)** (**2/3** predefinito, oppure **1/2** da impostazioni) e colonna destra **Stack**.
- **3 finestre:** Colonna sinistra **Main** + colonna destra **Stack** divisa verticalmente in due (sopra/sotto), adattandosi automaticamente all'altezza minima delle finestre.
- **4ª finestra (Overflow):** Viene spostata automaticamente su un desktop virtuale vuoto oppure crea un nuovo desktop virtuale.
- **Desktop virtuali dinamici (stile GNOME):** Mantiene sempre un desktop vuoto a destra e rimuove automaticamente i desktop vuoti intermedi quando chiudi le finestre.
- **Ritorno automatico a un desktop occupato:** Quando chiudi l'ultima applicazione sul desktop corrente, passa automaticamente al primo desktop non vuoto a sinistra (con fallback al primo desktop non vuoto a destra se a sinistra non ce ne sono; resta fermo se tutti i desktop sono vuoti o se ti sei spostato manualmente su un desktop vuoto).
- **Finestre floating e dialoghi:** Dialoghi, finestre di utilità e finestre non ridimensionabili vengono lasciate flottanti e centrate automaticamente.
- **Drag & Drop con il mouse:** Trascinando una finestra tiled sopra un'altra sullo stesso desktop, le due finestre si scambiano di posizione.

### Scorciatoie da Tastiera

Tutte le scorciatoie sono personalizzabili in **Impostazioni di sistema → Tastiera → Scorciatoie → KWin**:

| Scorciatoia | Azione |
| :--- | :--- |
| `Meta + Invio` | Scambia la finestra attiva con la finestra principale (`Main`) |
| `Meta + Shift + F` | Attiva/disattiva la modalità floating sulla finestra attiva |
| `Meta + Shift + T` | Mette in pausa / riprende il tiling automatico |
| `Meta + Alt + Frecce` | Sposta il focus nella direzione scelta (Sinistra/Destra/Su/Giù) |
| `Meta + Shift + Frecce` | Scambia la finestra attiva con la finestra adiacente nella direzione scelta |

> **Nota:** Viene usato `Meta + Shift + Frecce` invece di `Meta + Frecce` per non entrare in conflitto con il Quick Tile nativo di KDE Plasma.

### Opzioni di Configurazione

Apri **Impostazioni di sistema → Gestione delle finestre → Script di KWin** e clicca sull'**icona ingranaggio** accanto a **TileWindows**:

| Opzione | Predefinito | Descrizione |
| :--- | :---: | :--- |
| **Tiling abilitato** | `Attivo` | Attiva o disattiva il tiling automatico |
| **Spazio tra le finestre (px)** | `8 px` | Spaziatura intorno e tra le finestre (`0–64 px`) |
| **Overflow 4ª finestra** | `Attivo` | Crea un nuovo desktop virtuale quando un desktop ha già 3 finestre |
| **Finestre floating** | `Attivo` | Centra automaticamente dialoghi e finestre floating |
| **Desktop dinamici** | `Attivo` | Comportamento stile GNOME (desktop vuoto a destra, rimozione automatica dei vuoti) |
| **Desktop vuoto dopo chiusura** | `Attivo` | Passa al primo desktop non vuoto (a sinistra, con fallback a destra) quando chiudi l'ultima app sul desktop corrente |
| **Quota finestra principale** | `2/3 (67%)` | Scegli tra `2/3 (67%)` e `1/2 (50%)` per la colonna principale |

---

## 2. BreezeAccent Aurorae (Decorazioni Finestre con Colore d'Accento)

**BreezeAccent Aurorae** genera due decorazioni finestre Aurorae v2 scure con angoli arrotondati (6 px), bordo colorato (2 px) e pulsanti circolari coordinati con il colore d'accento di KDE Plasma:

- **`BreezeAccent`** — Barra del titolo nera pura, abbinata a `BreezeBlack`.
- **`BreezeAnthraciteAccent`** — Barra del titolo antracite scura, abbinata a `BreezeAnthracite`.

### Sincronizzazione Automatica

Dopo l'installazione, l'unità `systemd --user` (`breeze-accent-aurorae.path`) monitora `~/.config/kdeglobals`. Appena cambi il colore d'accento da **Impostazioni di sistema → Colori e temi → Colori**, i file SVG vengono rigenerati e KWin aggiorna le finestre in automatico entro un secondo.

### Uso Manuale da Terminale

Puoi rilanciare il generatore manualmente quando vuoi:

```bash
# Rigenera entrambi i temi e ricarica KWin se uno dei due è attivo
python3 ~/.local/share/breeze-accent-aurorae/generate_theme.py --sync-all --reconfigure

# Forza il ricaricamento completo della cache SVG di KWin
python3 ~/.local/share/breeze-accent-aurorae/generate_theme.py --sync-all --reconfigure --force-reconfigure

# Genera un solo tema specifico
python3 ~/.local/share/breeze-accent-aurorae/generate_theme.py --name BreezeAccent
```

---

## 3. Tema KDE (Schemi Colori, Switch Rapido e Backup)

### Passare tra Antracite e Nero Puro

Usa `tema-kde/cambia_tema.sh` per alternare tra **BreezeAnthracite** e **BreezeBlack** mantenendo invariati colore d'accento, font e icone:

```bash
# Applica il tema antracite (BreezeAnthracite + BreezeAnthraciteAccent)
./tema-kde/cambia_tema.sh antracite

# Applica il tema nero puro (BreezeBlack + BreezeAccent)
./tema-kde/cambia_tema.sh nero
```

### Salvare e Ripristinare uno Snapshot del Tema KDE

Prima di testare nuovi temi su Plasma, salva una fotografia completa della configurazione visiva attuale (`kdeglobals`, `plasmarc`, `kwinrc`, `kcminputrc`, `kscreenlockerrc`, `konsolerc`, impostazioni GTK 3/4 e file `.colors` attivo):

```bash
# Salva lo snapshot in ./tema-kde/backups/tema_YYYY-MM-DD_HH-MM-SS/
./tema-kde/recupera_tema_kde.sh

# Oppure indica una cartella di backup personalizzata
./tema-kde/recupera_tema_kde.sh ~/miei-backup-kde
```

Ogni snapshot contiene automaticamente:
- `riepilogo.txt` — riepilogo leggibile di tema, colori e font attivi.
- `ripristina.sh` — script di ripristino in un solo comando:

```bash
./tema-kde/backups/tema_YYYY-MM-DD_HH-MM-SS/ripristina.sh
```

> **Nota privacy:** La cartella `backups/` è esclusa in `.gitignore`, così gli snapshot personali non vengono mai caricati su Git.

---

## 4. Risoluzione dei Problemi

| Problema | Soluzione |
| :--- | :--- |
| **TileWindows non risponde dopo l'installazione** | Controlla che sia spuntato in *Impostazioni di sistema → Gestione delle finestre → Script di KWin* e clicca **Applica**. In caso di aggiornamento, disattivalo e riattivalo una volta. |
| **Il bordo colorato non cambia dopo aver modificato il colore d'accento** | Controlla il watcher con `systemctl --user status breeze-accent-aurorae.path` oppure forza l'aggiornamento con `python3 ~/.local/share/breeze-accent-aurorae/generate_theme.py --sync-all --reconfigure --force-reconfigure`. |
| **`cambia_tema.sh` dice che lo schema colori non esiste** | Esegui `./install.sh --themes` per installare `BreezeAnthracite.colors` e `BreezeBlack.colors` in `~/.local/share/color-schemes/`. |
| **Vuoi evidenziare la finestra attiva senza usare Aurorae** | Puoi attivare l'effetto nativo di KDE **Oscura finestre inattive** (*Impostazioni di sistema → Gestione delle finestre → Effetti del desktop*). |
