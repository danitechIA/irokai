# Irokai architecture

How the pieces fit together, for anyone about to change the code. User-facing docs are in `docs/guia/`
(Spanish); contribution rules are in [CONTRIBUTING.md](CONTRIBUTING.md).

Irokai is three layers on top of CachyOS/Arch:

```
 Hyprland (compositor)          config/hypr/irokai.lua, irokai-atajos.lua
      ▲  hyprctl / Lua
 irokai CLI (bash)              bin/irokai + lib/irokai/*.sh + share/*.py
      ▲  qs -c irokai ipc call …          ▼  writes irokai.conf, palettes, Hyprland config
 Irokai Shell (Quickshell/QML)  shell/  — bar, dock, panels, widgets, lock screen, wallpaper
```

The shell draws everything you see; the CLI does everything that needs the system (packages, files, Hyprland,
colour palettes, updates). They talk in both directions: the CLI calls the shell over IPC, and the shell runs
`irokai …` for system work.

## Naming

Identifiers are Spanish (the project started that way: `Ajustes`, `Paneles`, `barra`, `fondo`). New helpers and all
comments are English. Don't rename existing identifiers: settings keys are stored in users' files and in shared
profiles, so renaming one breaks installed machines.

## The CLI

- `bin/irokai` — globals (`CFG`, `STATE`, `CACHE`, `CONF`…), `aviso`/`die`/`tiene`, loads every
  `lib/irokai/[0-9]*.sh` in order, then dispatches the sub-command (`case "$1" in …`).
- `lib/irokai/NN-topic.sh` — one file per topic. The number only fixes load order:
  `10-desktop` (helpers to talk to the shell: `shell_panel_open`, `wallpaper_set`, `color_scheme_set`, `dpms`…),
  `20-29` picker and sounds, `30` Hyprland, `40-53` looks, wallpapers, packs, animated wallpapers, motion,
  `60-74` modes, devices, energy and settings, `80-85` menu and profiles, `90-92` diagnostics, updates, misc.
- `share/*.py` — heavier work in Python (palette generation, wallpaper colours, safe updates, displays…).
- Links: `fondo`, `estilo`, `menu`, `animado`, `pantallas` are symlinks to `irokai`.

Rule: a function that touches the desktop goes through the `10-desktop.sh` helpers, never through raw
`qs ipc` strings scattered around. If the shell isn't running (`shell_vivo` false) the helpers fail quietly.

## The shell (`shell/`)

| Folder | What it holds |
|---|---|
| `shell.qml` | Entry point: one bar/dock/widget layer per screen (`Variants`), every panel, IPC targets |
| `nucleo/` | Singletons used everywhere: `Ajustes` (settings), `Esquema.js` (settings schema), `Paleta` (colours), `Estilo` (sizes, fonts, radii), `Paneles` (which panel is open), `Looks.js` (one-tap looks), `Rendimiento` |
| `servicios/` | Data sources as singletons: `Sistema` (CPU/RAM/disk), `Tiempo` (weather), `Musica`, `Red`, `Bluetooth`, `Notificaciones`, `Fondo`… They only poll while someone uses them (`usuarios` counters) |
| `componentes/` | Shared visual pieces: `Panel`, `Tarjeta`, `Boton`, `Interruptor`, `Deslizador`, `Opciones`, `Texto`, `Icono`… **Use these instead of drawing new ones**: they carry the glass style, scaling and animations |
| `modulos/<name>/` | One folder per feature: `barra` (13 bar shapes), `dock`, `centro` (settings), `fondos` (wallpaper picker), `widgets`, `bloqueo`, `notificaciones`, `osd`, `lanzador`… |

### Settings: one schema

Every desktop setting is declared once in `shell/nucleo/Esquema.js`:

```js
{ k: "dockTam", av: true, mostrarSi: (a) => a.dockVisible, p: "barra", s: "DOCK", i: "󰍉",
  t: "Tamaño de los iconos", tipo: "num", def: 46, min: 28, max: 72, paso: 2, unidad: "px" }
```

From that line alone you get: the property `Ajustes.a.dockTam` (with change signal), validation when
`~/.config/irokai/shell.json` is read, the row in the Centre (tab `p`, section `s`), `irokai ajuste poner dockTam 50`,
inclusion in shared profiles (unless `comp: false`), and a CI test. `av: true` marks a fine-tuning row that the Centre
only shows with «Mostrar todas las opciones» (search always finds it). Never add loose properties to `Ajustes.qml`
or hand-written rows to `Filas.js` for a plain setting.

System-level settings that the CLI needs without the shell (energy profile, automatic profiles per display,
wallpaper rotation, update channel…) live in `~/.config/irokai/irokai.conf` (bash `KEY=value`) and are changed
with `irokai _ajuste`. The Centre shows those too (`Filas.js`, `aj("KEY")`). Rule of thumb: if the shell renders it,
it belongs in the schema; if a script needs it with the desktop off, it belongs in `irokai.conf`.

### Bars

`modulos/barra/Barra.qml` is the piece-based bar (pieces from `Piezas.js`, chosen in the Centre). The other shapes
(`BarraPastillas`, `BarraGrupos`, `BarraMono`…) each have their own fixed design, and all build on
`BarraBase.qml`, which holds what they share: the layer-shell window, auto-hide (`Ocultar.qml`), the default audio
device, registration in `Paneles` and the mouse-wheel volume. A new shape = a new `Barra<Name>.qml` starting with
`BarraBase {`, a value in the `barraCara` options of the schema and a branch in `shell.qml`.

### Panels

A panel is a `Panel` (from `componentes/`) with a name. `Paneles.abrir("centro")` opens it; only one is open at a time.
From outside: `qs -c irokai ipc call panel alternar centro ""` (the CLI: `shell_panel_toggle centro`).

### Widgets and profiles

Desktop widgets are stored as a list in the `widgets` setting (`tipo: "dato"`): each entry has its kind, variant
(several clocks, calendars, music players…), position and own options. A profile (`irokai perfil …`, Centre →
Perfiles) saves the whole look: shareable settings, widgets, colour scheme and wallpaper, so every profile keeps its
own widgets and layout.

## Testing

- `dev/ci/pruebas/` — unit tests (`python3 -m unittest discover dev/ci/pruebas`); some read the sources, some run
  CLI functions with fake commands, some run QML offscreen. `fuente_cli.py` gives the whole CLI source to tests.
- `dev/ci/qml.sh` — lints every QML file.
- `dev/render.sh` — draws any panel or bar offscreen into a PNG (compare before/after a visual refactor).
- `dev/prueba-anidada.sh` — the whole desktop inside a nested Hyprland window, without touching yours.
- CI runs on the public repository on every push; the full run (install on Arch and CachyOS + VM) weekly and
  on every release.

Every new function gets a test; every fixed bug gets a regression test, in the same commit.
