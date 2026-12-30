#!/usr/bin/env python3
"""色界 Irokai · prepares other Wayland compositors for Irokai Shell: its keybinds and autostart.

    compositores.py lista | ver <name> | preparar <name> | quitar <name>

niri and sway: an "irokai" file of our own plus one include line in the user's config.
labwc and Wayfire have no includes: the lines go inside their files, marked, and "quitar" takes out only those.
The first time, each file touched is kept as <file>.antes-de-irokai. Hyprland has its own config (config/hypr)."""
import os, re, shutil, sys, tempfile
from pathlib import Path
from xml.sax.saxutils import quoteattr

CFG = Path(os.environ.get("XDG_CONFIG_HOME") or Path.home() / ".config")
IROKAI = "~/.local/bin/irokai"
QS = "qs -c irokai ipc call "

# (modifiers, key, command, description). Only what works on any compositor; window and workspace keys stay the compositor's.
ATAJOS = [
    ("S", "space", QS + "panel alternar lanzador ''", "Lanzador"),
    ("S", "s", QS + "panel alternar lanzador ''", "Buscar apps"),
    ("S", "period", QS + "panel alternar lanzador .", "Emojis"),
    ("S", "v", QS + "panel alternar lanzador :", "Portapapeles"),
    ("S", "m", QS + "panel alternar centro inicio", "Centro Irokai"),
    ("S", "i", QS + "panel abrir centro ajustes", "Ajustes de Irokai"),
    ("S", "y", QS + "panel abrir centro estetica", "Elegir estética"),
    ("S", "x", QS + "panel alternar rapidos ''", "Ajustes rápidos"),
    ("S", "a", QS + "panel alternar notificaciones ''", "Avisos y calendario"),
    ("S", "k", QS + "panel alternar rueda ''", "Rueda de acciones"),
    ("S", "o", QS + "panel alternar hoy ''", "Hoy"),
    ("S", "grave", QS + "panel alternar vista ''", "Vista general"),
    ("S", "Escape", QS + "panel cerrar", "Cerrar el panel"),
    ("S", "l", QS + "sesion bloquear", "Bloquear"),
    ("SA", "c", QS + "panel alternar sesion ''", "Apagar, reiniciar o salir"),
    ("S", "n", IROKAI + " fondo siguiente", "Siguiente fondo"),
    ("SC", "n", QS + "panel alternar fondos ''", "Elegir fondo"),
    ("SS", "s", QS + "captura editar", "Captura con editor"),
    ("", "Print", IROKAI + " captura zona", "Captura de una zona"),
    ("S", "Print", IROKAI + " captura pantalla", "Captura de toda la pantalla"),
    ("S", "p", IROKAI + " color", "Cuentagotas: copiar un color"),
    ("SA", "r", IROKAI + " grabar", "Grabar la pantalla"),
    ("SS", "e", QS + "widgets editar", "Mover los widgets"),
    ("SS", "l", QS + "ajuste lookSiguiente", "Siguiente look"),
    ("SA", "t", IROKAI + " tema alternar", "Modo claro / oscuro"),
    ("SA", "d", QS + "notificaciones noMolestar ''", "No molestar"),
    ("SA", "k", QS + "pantalla cafeina ''", "Cafeína"),
    ("SA", "h", QS + "panel alternar atajos ''", "Ver todos los atajos (con buscador)"),
    ("SA", "e", QS + "panel alternar escritorios ''", "Cambiar de escritorio entero, viéndolos (ejemplos y los tuyos)"),
    ("SS", "a", QS + "panel alternar anotar ''", "Anotar la pantalla (dibujar encima)"),
    ("SS", "o", QS + "panel alternar enfoque ''", "Enfoque: rondas de trabajo, tareas y temporizadores"),
    ("SS", "t", IROKAI + " texto", "Copiar el texto de una zona de la pantalla"),
    ("CS", "Escape", QS + "panel alternar sistema ''", "Administrador de tareas"),
    ("", "XF86AudioRaiseVolume", "wpctl set-volume -l 1.5 @DEFAULT_AUDIO_SINK@ 5%+", "Subir volumen"),
    ("", "XF86AudioLowerVolume", "wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-", "Bajar volumen"),
    ("", "XF86AudioMute", "wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle", "Silenciar"),
    ("", "XF86AudioMicMute", "wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle", "Silenciar el micrófono"),
    ("", "XF86AudioPlay", QS + "musica alternar", "Reproducir / pausa"),
    ("", "XF86AudioNext", QS + "musica siguiente", "Siguiente canción"),
    ("", "XF86AudioPrev", QS + "musica anterior", "Canción anterior"),
    ("", "XF86MonBrightnessUp", QS + "pantalla brillo +0.05", "Subir brillo"),
    ("", "XF86MonBrightnessDown", QS + "pantalla brillo -0.05", "Bajar brillo"),
]
REPITEN = ("XF86AudioRaiseVolume", "XF86AudioLowerVolume", "XF86MonBrightnessUp", "XF86MonBrightnessDown")     # holding any other key does it once
ARRANQUE = IROKAI + " _escritorio"
# Again a little later: a swaybar still starting misses the change (sway says "invisible" and the bar stays), and sway only
# tells it when the mode actually changes, hence the step through "hide"
SIN_BARRA = "swaymsg -q bar mode invisible" + "".join(f"; sleep {n}; swaymsg -q bar mode hide; swaymsg -q bar mode invisible" for n in (2, 6))
AVISO = "Generado por «irokai compositor preparar». No lo edites: se vuelve a escribir."


def mods(m, nombres):
    """"SA" → the compositor's names. The first S is Super; a second one, or one after a leading C, is Shift ("SC" is
    Super+Ctrl: it came out as Ctrl+Shift, and Ctrl+Shift+N is the browsers' private window)."""
    r, visto = [], m.startswith("C")
    for c in m:
        if c == "S":
            r.append(nombres["shift" if visto else "super"]); visto = True
        else:
            r.append(nombres[{"A": "alt", "C": "ctrl"}[c]])
    return r


def tecla(m, k, nombres, union="+"):
    return union.join(mods(m, nombres) + [k])


def con_super(texto):
    """The user's niri binds written with a literal Super, as {(modifiers, key)}. For niri "Super+Alt+C" and "Mod+Alt+C" are two
    different binds and the first one read wins: niri 26.12's example config has that very one and our power menu never opened."""
    if re.search(r'(?m)^\s*mod-key\s+"(?!super")', texto, re.I):       # Mod is another key: they don't collide
        return set()
    r = set()
    for t in re.findall(r"(?m)^\s*((?:[A-Za-z]+\+)*(?:Super|Win)\+[^\s{]+)[^\n{]*\{", texto, re.I):
        *m, k = t.lower().split("+")
        r.add((frozenset({"win": "super", "control": "ctrl"}.get(x, x) for x in m), k))
    return r


def niri(texto=""):
    n = {"super": "Mod", "alt": "Alt", "ctrl": "Ctrl", "shift": "Shift"}
    q = lambda s: '"' + s.replace("\\", "\\\\").replace('"', '\\"') + '"'
    f = [f"// {AVISO}", f'spawn-at-startup "sh" "-c" {q(ARRANQUE)}',
         "// niri's own list of keys would cover Irokai's welcome at every login (Mod+Shift+/ still opens it)", "hotkey-overlay {", "    skip-at-startup", "}", "binds {"]
    ocupadas = con_super(texto)
    for m, k, o, d in ATAJOS:
        extra = (" allow-when-locked=true" if k.startswith("XF86") else "") + ("" if k in REPITEN else " repeat=false")
        hace = f'{extra} hotkey-overlay-title={q(d)} {{ spawn "sh" "-c" {q(o)}; }}'
        f.append(f"    {tecla(m, k, n)}{hace}")
        s = n | {"super": "Super"}
        if (frozenset(x.lower() for x in mods(m, s)), k.lower()) in ocupadas: f.append(f"    {tecla(m, k, s)}{hace}")
    return "\n".join(f + ["}", 'include "irokai-entrada.kdl"', 'include "irokai-ventanas.kdl"']) + "\n"


def sway():
    n = {"super": "Mod4", "alt": "Mod1", "ctrl": "Ctrl", "shift": "Shift"}
    f = [f"# {AVISO}", f"exec {ARRANQUE}", "# Irokai trae su barra: la de sway se esconde", f'exec_always "{SIN_BARRA}"']
    for m, k, o, d in ATAJOS:
        t = tecla(m, k, n); locked = ("--locked " if k.startswith("XF86") else "") + ("" if k in REPITEN else "--no-repeat ")
        # --no-warn: it replaces the user's own binding for that key, on purpose
        f += [f"# {d}", f"bindsym --no-warn {locked}{t} exec {o}"]
    return "\n".join(f + ["include irokai-entrada.conf", "include irokai-ventanas.conf"]) + "\n"


def labwc():
    n = {"super": "W", "alt": "A", "ctrl": "C", "shift": "S"}
    f = [f"<!-- irokai:inicio · {AVISO} -->"]
    for m, k, o, d in ATAJOS:
        f.append(f'<keybind key={quoteattr(tecla(m, k, n, "-"))}><action name="Execute" command={quoteattr("sh -c " + comillas(o))}/></keybind>')
    return "\n".join("    " + x for x in f + ["<!-- irokai:fin -->"]) + "\n"


def comillas(s):
    return "'" + s.replace("'", "'\\''") + "'"


def wayfire():
    n = {"super": "<super>", "alt": "<alt>", "ctrl": "<ctrl>", "shift": "<shift>"}
    codigo = {"space": "SPACE", "period": "DOT", "grave": "GRAVE", "Escape": "ESC", "XF86AudioRaiseVolume": "VOLUMEUP", "XF86AudioLowerVolume": "VOLUMEDOWN",
              "XF86AudioMute": "MUTE", "XF86AudioMicMute": "MICMUTE", "XF86AudioPlay": "PLAYPAUSE", "XF86AudioNext": "NEXTSONG", "XF86AudioPrev": "PREVIOUSSONG",
              "XF86MonBrightnessUp": "BRIGHTNESSUP", "XF86MonBrightnessDown": "BRIGHTNESSDOWN"}
    ordenes = []
    for i, (m, k, o, d) in enumerate(ATAJOS):
        # volume and brightness: held down they go on, and they work with the screen locked
        tipo = "repeatable_" if k in REPITEN else "always_" if k.startswith("XF86Audio") else ""
        ordenes += [f"{tipo}binding_irokai{i} = " + " ".join(mods(m, n) + ["KEY_" + codigo.get(k, k.upper())]), f"command_irokai{i} = {o}"]
    return {"command": ordenes, "autostart": [f"irokai = {ARRANQUE}"]}


# ── files ──
def escribir(p, texto):
    p = Path(os.path.realpath(p)); p.parent.mkdir(parents=True, exist_ok=True)
    fd, t = tempfile.mkstemp(dir=p.parent, prefix=".irokai-")
    with os.fdopen(fd, "w", encoding="utf-8") as f:
        f.write(texto)
    os.chmod(t, p.stat().st_mode & 0o777 if p.exists() else 0o644)
    os.replace(t, p)


def cambiar(p, f):
    """Applies f to the file, keeping the original once. Nothing is written if nothing changes."""
    antes = p.read_text(encoding="utf-8"); despues = f(antes)
    if despues == antes:
        return
    copia = p.with_name(p.name + ".antes-de-irokai")
    if not copia.exists():
        shutil.copy2(p, copia)
    escribir(p, despues)


def sin_bloque(t):
    return re.sub(r"[ \t]*<!-- irokai:inicio.*?<!-- irokai:fin -->\n?", "", t, flags=re.S)


def en_labwc(t):
    t = sin_bloque(t)
    if re.search(r"</keyboard>", t):
        return re.sub(r"([ \t]*)</keyboard>", lambda m: labwc() + m.group(0), t, count=1)
    # an empty <keyboard/> or none at all; <default/> keeps labwc's own keys, which any <keybind> would replace
    bloque = "<keyboard>\n    <default/>\n" + labwc() + "  </keyboard>"
    if re.search(r"<keyboard\s*/>", t):
        return re.sub(r"<keyboard\s*/>", lambda m: bloque, t, count=1)
    if not re.search(r"</(labwc_config|openbox_config)>", t):
        raise SystemExit("rc.xml no tiene la forma esperada: no se ha tocado")
    return re.sub(r"</(labwc_config|openbox_config)>", lambda m: "  " + bloque + "\n" + m.group(0), t, count=1)


# What Irokai needs from Wayfire: keys, start-up and lock, and its IPC to see workspaces and move windows (MotorWayfire.qml)
PIEZAS = "command autostart foreign-toplevel session-lock vswitch wm-actions ipc ipc-rules".split()
# the ones it loads when the file has no "plugins"
SERIE_WAYFIRE = ("alpha animate autostart command cube decoration expo fast-switcher fisheye foreign-toplevel grid gtk-shell idle invert move oswitch "
                 "place resize session-lock shortcuts-inhibit switcher vswitch wayfire-shell window-rules wobbly wrot zoom").split()


def opciones_wayfire(t):
    """[(section, option, value, first line, last line)…]; a value ending in "\\" goes on in the next line."""
    r, sec, ls, i = [], "", t.splitlines(), 0
    while i < len(ls):
        l, n = ls[i], i
        if m := re.match(r"\s*\[([^\]]+)\]", l):
            sec = m[1]
        elif (m := re.match(r"\s*([\w.:-]+)\s*=\s*(.*)$", l)):
            v = m[2]
            while v.endswith("\\") and n + 1 < len(ls):
                n += 1; v = v[:-1] + " " + ls[n].strip()
            r.append((sec, m[1], " ".join(v.split()), i, n))
        i = n + 1
    return r


def tecla_wayfire(s):
    m = re.fullmatch(r"\s*((?:<\w+>\s*)*)(KEY_\w+)\s*", s)
    return (frozenset(re.findall(r"<(\w+)>", m[1])), m[2]) if m else None


def teclas_de_serie(puestas):
    """Wayfire's own keys for options that aren't in the file: [(section, option, value)…], from its metadata."""
    import xml.etree.ElementTree as ET
    for d in (os.environ.get("WAYFIRE_PLUGIN_XML_PATH", "").split(":") + ["/usr/share/wayfire/metadata", "/usr/local/share/wayfire/metadata"]):
        fs = sorted(Path(d).glob("*.xml")) if d else []
        if fs: break
    for f in fs:
        try: raiz = ET.parse(f).getroot()
        except (ET.ParseError, OSError): continue
        for pl in raiz.iter("plugin"):
            for o in pl.iter("option"):
                v = (o.findtext("default") or "").strip()
                if o.get("type") in ("activator", "key") and "KEY_" in v and (pl.get("name"), o.get("name")) not in puestas:
                    yield pl.get("name"), o.get("name"), v


def sin_wayfire(t):
    """Takes out what's ours: "#irokai# line" keeps the user's, above the one that stands in for it, and "#irokai+" says the
    next one (an option, or a section if it's still empty) is only ours."""
    t = re.sub(r"(?m)^#irokai\+\n(?!\[)[^\n]*\n", "", t)
    t = re.sub(r"(?m)^((?:#irokai# [^\n]*\n)+)[^\n]*\n", lambda m: re.sub(r"(?m)^#irokai# (.*?)(?:(\\) ⏎)?$", lambda x: x[1] + (x[2] or ""), m[1]), t)
    t = "".join(l for l in t.splitlines(True) if not re.match(r"\s*((\w+_)?(binding|command)_irokai\d+|irokai)\s*=", l))
    while (n := re.sub(r"(?m)^#irokai\+\n\[[^\n]*\n(?=\s*(?:\[|#irokai\+\n\[|\Z))", "", t)) != t:
        t = n
    return t.replace("#irokai+\n", "")


def en_wayfire(t):
    t = sin_wayfire(t)
    if t and not t.endswith("\n"):
        t += "\n"
    ls, ops = t.splitlines(), opciones_wayfire(t)
    cambios, nuevas = {}, {}                    # (first, last line) → replacement · section → lines
    # one key, one thing: Wayfire runs every binding of a key (Super+I opened the settings and inverted the colours, Super+Esc
    # closed the panel and asked to log out)
    mias = {tecla_wayfire(l.split("=", 1)[1]) for l in wayfire()["command"] if "binding_" in l}
    def sin_mias(v):
        quedan = [x.strip() for x in v.split("|") if tecla_wayfire(x) not in mias]
        return None if len(quedan) == len(v.split("|")) else " | ".join(quedan) or "none"
    for sec, op, v, a, b in ops:
        if "KEY_" in v and (r := sin_mias(v)) is not None:
            cambios[a, b] = f"{op} = {r}"
    for sec, op, v in teclas_de_serie({(s, o) for s, o, *_ in ops}):
        if (r := sin_mias(v)) is not None:
            nuevas.setdefault(sec, []).append(f"{op} = {r}")
    pl = next((x for x in ops if x[:2] == ("core", "plugins")), None)
    tiene = pl[2].split() if pl else SERIE_WAYFIRE
    if faltan := [x for x in PIEZAS if x not in tiene]:
        l = "plugins = " + " ".join(tiene + faltan)
        if pl: cambios[pl[3], pl[4]] = l
        else: nuevas.setdefault("core", []).append(l)
    # its own panel and wallpaper would be under ours
    wf = next((x for x in ops if x[:2] == ("autostart", "autostart_wf_shell")), None)
    if not wf: nuevas.setdefault("autostart", []).append("autostart_wf_shell = false")
    elif wf[2] != "false": cambios[wf[3], wf[4]] = "autostart_wf_shell = false"
    for (a, b), l in sorted(cambios.items(), reverse=True):
        ls[a:b + 1] = ["#irokai# " + x + (" ⏎" if x.endswith("\\") else "") for x in ls[a:b + 1]] + [l]      # (a comment ending in "\\" could swallow the next line)
    t = "\n".join(ls) + "\n" if ls else ""
    cuerpos = {s: ["#irokai+\n" + x for x in l] for s, l in nuevas.items()}
    for s, l in wayfire().items():
        cuerpos[s] = l + cuerpos.get(s, [])
    for seccion, lineas in cuerpos.items():
        cuerpo = "\n".join(lineas) + "\n"
        if re.search(rf"(?m)^\[{re.escape(seccion)}\][ \t]*\n", t):
            t = re.sub(rf"(?m)^\[{re.escape(seccion)}\][ \t]*\n", lambda m: m.group(0) + cuerpo, t, count=1)
        else:
            t += f"#irokai+\n[{seccion}]\n{cuerpo}"
    return t


def de_serie(c, t):
    """The compositor's example, for whoever has no config yet: with the terminal Irokai installs and without another bar."""
    if c == "niri":
        t = re.sub(r'(?m)^(\s*)(spawn-at-startup\s+"waybar")', r"\1// \2", t)
        t = t.replace('hotkey-overlay-title="Open a Terminal: alacritty" { spawn "alacritty"; }', 'hotkey-overlay-title="Terminal" { spawn "kitty"; }')
    elif c == "sway":
        t = re.sub(r"(?m)^set \$term (foot|alacritty)\b", "set $term kitty", t)
        t = re.sub(r"(?m)^(output \* bg )", r"# \1", t)          # the wallpaper is Irokai's (and it spares swaybg)
    elif c == "wayfire":
        t = re.sub(r"(?m)^command_terminal = alacritty$", "command_terminal = kitty", t)
    return t


INCLUIR = {"niri": 'include "irokai.kdl"', "sway": "include irokai.conf"}
PRINCIPAL = {"niri": CFG / "niri/config.kdl", "sway": CFG / "sway/config", "labwc": CFG / "labwc/rc.xml", "wayfire": CFG / "wayfire.ini"}
PROPIO = {"niri": CFG / "niri/irokai.kdl", "sway": CFG / "sway/irokai.conf"}
ENTRADA = {"niri": CFG / "niri/irokai-entrada.kdl", "sway": CFG / "sway/irokai-entrada.conf"}   # mouse and keyboard: share/entrada.py
VENTANAS = {"niri": CFG / "niri/irokai-ventanas.kdl", "sway": CFG / "sway/irokai-ventanas.conf"}   # how each app opens: share/reglas_ventanas.py
# with no config of their own yet, the compositor's example, so as not to lose its window keys
DE_SERIE = {"niri": ["/usr/share/doc/niri/default-config.kdl", "/usr/share/doc/packages/niri/default-config.kdl"],      # (packages/: openSUSE)
            "sway": ["/etc/sway/config", "/usr/etc/sway/config"], "labwc": [],
            "wayfire": ["/usr/share/doc/wayfire/wayfire.ini", "/usr/share/doc/wayfire/examples/wayfire.ini", "/usr/share/doc/packages/wayfire/wayfire.ini", "/usr/share/wayfire/wayfire.ini"]}

# and when the example is not on disk either (systems installed without documentation): the least you need to handle windows
MINIMA = {"niri": """// Configuración mínima de niri, escrita por Irokai porque este sistema no trae la de ejemplo. Es tuya: cámbiala.
binds {
    Mod+Return hotkey-overlay-title="Terminal" { spawn "kitty"; }
    Mod+Q repeat=false { close-window; }
    Mod+Left { focus-column-left; }
    Mod+Right { focus-column-right; }
    Mod+Down { focus-window-or-workspace-down; }
    Mod+Up { focus-window-or-workspace-up; }
    Mod+Ctrl+Left { move-column-left; }
    Mod+Ctrl+Right { move-column-right; }
    Mod+Page_Down { focus-workspace-down; }
    Mod+Page_Up { focus-workspace-up; }
    Mod+Ctrl+Page_Down { move-column-to-workspace-down; }
    Mod+Ctrl+Page_Up { move-column-to-workspace-up; }
""" + "".join(f"    Mod+{i} {{ focus-workspace {i}; }}\n    Mod+Ctrl+{i} {{ move-column-to-workspace {i}; }}\n" for i in range(1, 10)) + """    Mod+R { switch-preset-column-width; }
    Mod+F { maximize-column; }
    Mod+Shift+F { fullscreen-window; }
    Mod+Minus { set-column-width "-10%"; }
    Mod+Equal { set-column-width "+10%"; }
    Mod+Shift+Slash { show-hotkey-overlay; }
    Mod+Shift+Q { quit; }
}
""", "wayfire": """# Configuración mínima de Wayfire, escrita por Irokai porque este sistema no trae la de ejemplo. Es tuya: cámbiala.
[command]
binding_terminal = <super> KEY_ENTER
command_terminal = kitty
"""}


def preparar(c):
    p = PRINCIPAL[c]
    if not p.exists():
        serie = next((x for x in map(Path, os.environ.get("IROKAI_DE_SERIE", "").split(":") if os.environ.get("IROKAI_DE_SERIE") else DE_SERIE[c]) if x.is_file()), None)
        if serie:
            escribir(p, de_serie(c, serie.read_text(encoding="utf-8")))
        elif c == "labwc":
            escribir(p, '<?xml version="1.0"?>\n<labwc_config>\n  <desktops number="4"/>\n</labwc_config>\n')
        elif c in MINIMA:
            escribir(p, MINIMA[c])
        else:
            raise SystemExit(f"No encuentro la configuración de {c} ({p}). Entra una vez en {c} para que la cree y repite la orden.")
    if c in INCLUIR:
        for f in (ENTRADA[c], VENTANAS[c]):
            if not f.exists(): escribir(f, "")          # niri refuses a config that includes a missing file
        escribir(PROPIO[c], niri(p.read_text(encoding="utf-8")) if c == "niri" else sway())
        cambiar(p, lambda t: t if INCLUIR[c] in t.splitlines() else t.rstrip("\n") + "\n\n" + INCLUIR[c] + "\n")
    elif c == "labwc":
        cambiar(p, en_labwc)
        a = CFG / "labwc/autostart"
        linea = f"{ARRANQUE} &   # irokai\n"
        t = a.read_text(encoding="utf-8") if a.exists() else ""
        if linea not in t:
            if t:
                cambiar(a, lambda x: x.rstrip("\n") + "\n" + linea)
            else:
                escribir(a, linea)
    else:
        cambiar(p, en_wayfire)
    print(f"✔ {c} preparado: {len(ATAJOS)} atajos e Irokai al entrar ({p})")
    if c == "niri" and re.search(r'(?m)^\s*spawn-at-startup\s+"waybar"', p.read_text(encoding="utf-8")):
        print("! Tu niri también arranca Waybar: quita la línea spawn-at-startup \"waybar\" de config.kdl para no tener dos barras")


def quitar(c):
    p = PRINCIPAL[c]
    if p.exists():
        if c in INCLUIR:
            cambiar(p, lambda t: "\n".join(l for l in t.split("\n") if l != INCLUIR[c]))
        else:
            cambiar(p, sin_bloque if c == "labwc" else sin_wayfire)
    if c in PROPIO:
        PROPIO[c].unlink(missing_ok=True); ENTRADA[c].unlink(missing_ok=True); VENTANAS[c].unlink(missing_ok=True)
    a = CFG / "labwc/autostart"
    if c == "labwc" and a.exists():
        cambiar(a, lambda t: "".join(l for l in t.splitlines(True) if not l.endswith("# irokai\n")))
    print(f"✔ Irokai quitado de {c}")


def listo(c):
    t = PRINCIPAL[c].read_text(encoding="utf-8") if PRINCIPAL[c].exists() else ""
    return INCLUIR[c] in t.splitlines() if c in INCLUIR else "irokai" in t


def main(a):
    if not a or a[0] == "lista":
        for c in PRINCIPAL:
            print(f"{c}|{'instalado' if shutil.which(c) else 'no'}|{'preparado' if listo(c) else 'no'}")
        return
    if a == ["al-dia"]:           # after updating: this version's keys, only where Irokai was already set up
        for c in filter(listo, PRINCIPAL): preparar(c)
        return
    if len(a) != 2 or a[0] not in ("ver", "preparar", "quitar") or a[1] not in PRINCIPAL:
        raise SystemExit("Uso: compositores.py lista | ver|preparar|quitar " + "|".join(PRINCIPAL))
    if a[0] == "ver":
        r = {"niri": niri, "sway": sway, "labwc": labwc, "wayfire": wayfire}[a[1]]()
        print(r if isinstance(r, str) else "\n".join(f"[{s}]\n" + "\n".join(l) for s, l in r.items()))
    else:
        {"preparar": preparar, "quitar": quitar}[a[0]](a[1])


if __name__ == "__main__":
    main(sys.argv[1:])
