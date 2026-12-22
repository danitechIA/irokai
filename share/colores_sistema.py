#!/usr/bin/env python3
"""Irokai's colours in the system's own apps: GTK 3 and 4 (Nautilus, file dialogs), Qt (qt5ct/qt6ct), KDE apps (Dolphin,
Kate), btop and cava. Works on any distribution: it needs nothing but Python and the palette.

  colores_sistema.py aplicar <palette.json> <dark|light>    writes the themes and points each app at them
  colores_sistema.py quitar                                 takes them out again (uninstaller)

Each app keeps its own settings file: only the line that chooses the theme changes. The GTK names are libadwaita's public
ones, the Qt roles are QPalette's and the KDE groups are KColorScheme's; every value is worked out here from the palette."""
import json, os, re, shutil, subprocess, sys, tempfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from paleta_formato import normalizar  # noqa: E402

CASA = os.path.expanduser("~")
CFG = os.environ.get("XDG_CONFIG_HOME") or f"{CASA}/.config"
DATOS = os.environ.get("XDG_DATA_HOME") or f"{CASA}/.local/share"
HEX = re.compile(r"#[0-9a-fA-F]{6}$")
NECESARIAS = ("primary", "on_primary", "secondary", "tertiary", "error", "on_error", "surface", "on_surface", "on_surface_variant",
              "surface_container", "surface_container_high", "outline", "outline_variant")


def rgb(h): return tuple(int(h[i:i + 2], 16) for i in (1, 3, 5))
def mezcla(a, b, t): return "#" + "".join(f"{round(x + (y - x) * t):02x}" for x, y in zip(rgb(a), rgb(b)))
def luz(h):
    r = [x / 255 for x in rgb(h)]; r = [x / 12.92 if x <= 0.03928 else ((x + 0.055) / 1.055) ** 2.4 for x in r]
    return 0.2126 * r[0] + 0.7152 * r[1] + 0.0722 * r[2]
def contraste(a, b): a, b = sorted((luz(a), luz(b)), reverse=True); return (a + 0.05) / (b + 0.05)
def tinte(fondo, color, texto):
    """As much of the colour over the background as the text on top allows (WCAG AA)."""
    return next((m for t in (0.5, 0.45, 0.4, 0.35, 0.3, 0.25, 0.2) if contraste(m := mezcla(fondo, color, t), texto) >= 4.5), mezcla(fondo, color, 0.15))


def leer(ruta):
    try:
        with open(ruta, encoding="utf-8") as f: return f.read()
    except (OSError, UnicodeDecodeError): return None


def escribir(ruta, texto):
    """Writes only if it changes, in one go, and through a symlink (dotfiles kept elsewhere stay linked)."""
    if leer(ruta) == texto: return False
    ruta = os.path.realpath(ruta); d = os.path.dirname(ruta)
    os.makedirs(d, exist_ok=True)
    fd, t = tempfile.mkstemp(dir=d, prefix=".irokai-")
    with os.fdopen(fd, "w", encoding="utf-8") as f: f.write(texto)
    if os.path.exists(ruta): shutil.copymode(ruta, t)
    else: os.chmod(t, 0o644)
    os.replace(t, ruta)
    return True


# ───────────── The themes ─────────────
def gtk(c, version):
    barra, tarjeta = c["surface_container"], mezcla(c["surface"], c["surface_container_high"], 0.6)
    n = {"accent_color": c["primary"], "accent_bg_color": c["primary"], "accent_fg_color": c["on_primary"],
         "window_bg_color": c["surface"], "window_fg_color": c["on_surface"], "view_bg_color": mezcla(c["surface"], c["surface_container"], 0.35), "view_fg_color": c["on_surface"],
         "headerbar_bg_color": barra, "headerbar_fg_color": c["on_surface"], "headerbar_border_color": c["outline_variant"], "headerbar_backdrop_color": c["surface"],
         "card_bg_color": tarjeta, "card_fg_color": c["on_surface"], "popover_bg_color": c["surface_container_high"], "popover_fg_color": c["on_surface"],
         "dialog_bg_color": c["surface_container"], "dialog_fg_color": c["on_surface"], "sidebar_bg_color": barra, "sidebar_fg_color": c["on_surface"],
         "sidebar_backdrop_color": c["surface"], "secondary_sidebar_bg_color": tarjeta, "secondary_sidebar_fg_color": c["on_surface"],
         "thumbnail_bg_color": c["surface_container_high"], "thumbnail_fg_color": c["on_surface"]}
    for k, h in (("destructive", c["error"]), ("error", c["error"]), ("warning", c["aviso"]), ("success", c["bien"])):
        n |= {f"{k}_color": h, f"{k}_bg_color": h, f"{k}_fg_color": c["on_error"] if h == c["error"] else c["surface"]}
    if version == 3:      # the older names, for apps and themes from before libadwaita
        n |= {"theme_bg_color": c["surface"], "theme_fg_color": c["on_surface"], "theme_base_color": n["view_bg_color"], "theme_text_color": c["on_surface"],
              "theme_selected_bg_color": c["primary"], "theme_selected_fg_color": c["on_primary"], "insensitive_bg_color": c["surface"],
              "insensitive_fg_color": mezcla(c["on_surface"], c["surface"], 0.5), "borders": c["outline_variant"], "unfocused_borders": c["outline_variant"]}
    return "/* 色界 Irokai: written on every colour change; your own rules go in gtk.css */\n" + "".join(f"@define-color {k} {v};\n" for k, v in n.items())


def qt(c):
    fondo, texto = c["surface"], c["on_surface"]
    # QPalette's order: WindowText Button Light Midlight Dark Mid Text BrightText ButtonText Base Window Shadow Highlight
    # HighlightedText Link LinkVisited AlternateBase NoRole ToolTipBase ToolTipText PlaceholderText Accent
    def fila(t, marca, marca_t):
        return ", ".join([t, c["surface_container_high"], mezcla(c["surface_container_high"], texto, 0.2), mezcla(c["surface_container_high"], texto, 0.1), mezcla(fondo, "#000000", 0.4),
                          c["outline_variant"], t, c["error"], t, mezcla(fondo, c["surface_container"], 0.35), fondo, "#000000", marca, marca_t, c["primary"], c["secondary"],
                          c["surface_container"], fondo, c["surface_container_high"], texto, c["on_surface_variant"], c["primary"]])
    apagado = mezcla(texto, fondo, 0.55)
    return ("[ColorScheme]\n" + f"active_colors={fila(texto, c['primary'], c['on_primary'])}\n" + f"inactive_colors={fila(texto, mezcla(fondo, c['primary'], 0.6), texto)}\n"
            + f"disabled_colors={fila(apagado, c['surface_container_high'], apagado)}\n")


def kde(c):
    """KColorScheme's groups as {group: {key: value}}."""
    v = lambda h: ",".join(map(str, rgb(h)))
    texto = {"DecorationFocus": v(c["primary"]), "DecorationHover": v(c["primary"]), "ForegroundActive": v(c["primary"]), "ForegroundInactive": v(c["on_surface_variant"]),
             "ForegroundLink": v(c["primary"]), "ForegroundNegative": v(c["error"]), "ForegroundNeutral": v(c["aviso"]), "ForegroundNormal": v(c["on_surface"]),
             "ForegroundPositive": v(c["bien"]), "ForegroundVisited": v(c["secondary"])}
    def grupo(fondo, otro, **mas): return {"BackgroundAlternate": v(otro), "BackgroundNormal": v(fondo)} | texto | mas
    # Dolphin's side panel writes over the selection with the window's text colour: a soft tint both kinds of text can be read on
    elegido = tinte(c["surface"], c["primary"], c["on_surface"]); en_marca = {k: v(c["on_surface"]) for k in texto if k.startswith("Foreground")}
    return {
        "ColorEffects:Disabled": {"Color": v(c["surface"]), "ColorAmount": "0.5", "ColorEffect": "3", "ContrastAmount": "0.5", "ContrastEffect": "0", "IntensityAmount": "0", "IntensityEffect": "0"},
        "ColorEffects:Inactive": {"ChangeSelectionColor": "false", "ColorAmount": "0", "ColorEffect": "0", "ContrastAmount": "0", "ContrastEffect": "0", "Enable": "false", "IntensityAmount": "0", "IntensityEffect": "0"},
        "Colors:Button": grupo(c["surface_container_high"], c["surface_container"]),
        "Colors:Complementary": grupo(c["surface_container"], c["surface_container_high"]),
        "Colors:Header": grupo(c["surface_container"], c["surface"]),
        "Colors:Header][Inactive": grupo(c["surface"], c["surface_container"]),
        "Colors:Selection": grupo(elegido, elegido, **en_marca),
        "Colors:Tooltip": grupo(c["surface_container_high"], c["surface_container"]),
        "Colors:View": grupo(mezcla(c["surface"], c["surface_container"], 0.35), c["surface_container"]),
        "Colors:Window": grupo(c["surface"], c["surface_container"]),
        "WM": {"activeBackground": v(c["surface_container"]), "activeBlend": v(c["on_surface"]), "activeForeground": v(c["on_surface"]),
               "inactiveBackground": v(c["surface"]), "inactiveBlend": v(c["on_surface_variant"]), "inactiveForeground": v(c["on_surface_variant"])}}


def ini(grupos): return "\n".join(f"[{g}]\n" + "".join(f"{k}={x}\n" for k, x in d.items()) for g, d in grupos.items())


def btop(c):
    suave, p, s, t, e = c["on_surface_variant"], c["primary"], c["secondary"], c["tertiary"], c["error"]
    n = {"main_bg": c["surface"], "main_fg": c["on_surface"], "title": c["on_surface"], "hi_fg": p, "selected_bg": c["surface_container_high"], "selected_fg": p,
         "inactive_fg": c["outline"], "graph_text": suave, "meter_bg": c["surface_container_high"], "proc_misc": s,
         "cpu_box": p, "mem_box": s, "net_box": t, "proc_box": c["outline"], "div_line": c["outline_variant"]}
    # from calm to alarming
    for g, a, b, z in (("temp", s, t, e), ("cpu", p, t, e), ("free", s, s, p), ("cached", t, t, p), ("available", s, p, t), ("used", p, t, e),
                       ("download", s, p, p), ("upload", t, p, p), ("process", p, t, e)):
        n |= {f"{g}_start": a, f"{g}_mid": b, f"{g}_end": z}
    return "# Irokai\n" + "".join(f'theme[{k}]="{x}"\n' for k, x in n.items())


def cava(c):
    pasos = [mezcla(c["primary"], c["tertiary"], i / 4) for i in range(5)]
    return "[color]\n" + f"foreground = '{c['primary']}'\ngradient = 1\n" + "".join(f"gradient_color_{i} = '{h}'\n" for i, h in enumerate(pasos, 1))


# ───────────── Pointing each app at its theme ─────────────
IMPORTA = re.compile(r"""^[ \t]*@import\s+(?:url\()?\s*["']?(?:noctalia|irokai)\.css["']?\s*\)?\s*;[ \t]*\n?""", re.M)


def en_gtk(texto, poner=True):
    """gtk.css with the import first (CSS ignores an @import after a rule) and only once; the rest of the file stays as it is."""
    resto = IMPORTA.sub("", texto or "")
    return ('@import url("irokai.css");\n' if poner else "") + resto


def en_ini(texto, grupo, claves):
    """The INI text with those keys in that group (None = take the key out); everything else, comments included, stays."""
    lineas, dentro, faltan, fin = (texto or "").splitlines(), False, dict(claves), None
    r = []
    for l in lineas:
        if l.strip().startswith("["):
            if dentro and fin is None: fin = len(r)
            dentro = l.strip() == f"[{grupo}]"
        elif dentro:
            k = l.split("=", 1)[0].strip()
            if "=" in l and k in claves:
                if k in faltan and faltan[k] is not None: r.append(f"{k}={faltan[k]}" if " = " not in l else f"{k} = {faltan[k]}")
                faltan.pop(k, None); continue
        r.append(l)
    if dentro and fin is None: fin = len(r)
    nuevas = [f"{k}={x}" for k, x in faltan.items() if x is not None]
    if nuevas:
        if fin is None: r += ([""] if r and r[-1].strip() else []) + [f"[{grupo}]"] + nuevas
        else:
            while fin > 0 and not r[fin - 1].strip(): fin -= 1
            r[fin:fin] = nuevas
    return "\n".join(r) + "\n"


def sin_grupos(texto, cuales):
    """The INI text without the groups whose name matches."""
    r, fuera = [], False
    for l in (texto or "").splitlines(True):
        if l.startswith("["): fuera = bool(cuales.match(l.strip()[1:-1]))
        if not fuera: r.append(l)
    return "".join(r)


KDE_GRUPOS = re.compile(r"Colors:|ColorEffects:|WM$")
def en_kdeglobals(texto, c):
    base = en_ini(sin_grupos(texto, KDE_GRUPOS), "General", {"ColorScheme": "irokai", "Name": "Irokai"})
    return base.rstrip("\n") + "\n\n" + ini(kde(c))


def hay(*ordenes): return any(shutil.which(o) for o in ordenes)
def orden(*a):
    try: return subprocess.run(a, capture_output=True, text=True, timeout=5).stdout.strip()
    except (OSError, subprocess.SubprocessError): return ""


def gnome(lado):
    """Dark or light for GTK and for every app that asks the portal; adw-gtk3 (GTK 3 with these colours) if it is installed."""
    if os.environ.get("IROKAI_PRUEBAS") or not hay("gsettings"): return
    esq = "org.gnome.desktop.interface"
    quiere = "prefer-dark" if lado == "dark" else "prefer-light"
    if orden("gsettings", "get", esq, "color-scheme").strip("'") != quiere: orden("gsettings", "set", esq, "color-scheme", quiere)
    tema = "adw-gtk3-dark" if lado == "dark" else "adw-gtk3"
    ahora = orden("gsettings", "get", esq, "gtk-theme").strip("'")
    sitios = [f"{CASA}/.themes", f"{DATOS}/themes"] + [d + "/themes" for d in (os.environ.get("XDG_DATA_DIRS") or "/usr/local/share:/usr/share").split(":") if d]
    # a theme chosen by hand stays
    if ahora != tema and ahora in ("", "Adwaita", "Adwaita-dark", "adw-gtk3", "adw-gtk3-dark", "Default") and any(os.path.isdir(f"{d}/{tema}") for d in sitios):
        orden("gsettings", "set", esq, "gtk-theme", tema)


def aplicar(paleta, lado):
    d = json.load(open(paleta, encoding="utf-8"))
    if isinstance(d.get("colors"), dict): d = d["colors"]
    c = normalizar(d, lado if isinstance(d.get(lado), dict) else "dark" if isinstance(d.get("dark"), dict) else "light")
    malas = [k for k in NECESARIAS if not HEX.match(str(c.get(k, "")))]
    if malas:   # the previous theme is better than one with made-up colours
        print("colores_sistema: a la paleta le faltan " + ", ".join(malas[:5]), file=sys.stderr); return 1
    # green and amber as the terminal has them (already in tune with the wallpaper); palettes without a terminal use their own colours
    for k, t, otro in (("bien", "terminal_normal_green", "secondary"), ("aviso", "terminal_normal_yellow", "tertiary")):
        c[k] = c[t] if HEX.match(str(c.get(t, ""))) else c[otro]
    fallos = 0
    def paso(f):
        nonlocal fallos
        try: f()
        except OSError as e: fallos += 1; print(f"colores_sistema: {e}", file=sys.stderr)      # a read-only file (NixOS, dotfiles) does not stop the rest

    def p_gtk(v):
        d = f"{CFG}/gtk-{v}.0"
        escribir(f"{d}/irokai.css", gtk(c, v)); escribir(f"{d}/gtk.css", en_gtk(leer(f"{d}/gtk.css")))
    for v in (3, 4): paso(lambda: p_gtk(v))

    def p_qt(n):
        d = f"{CFG}/{n}"
        if not (os.path.isdir(d) or hay(n)): return
        escribir(f"{d}/colors/irokai.conf", qt(c))
        escribir(f"{d}/{n}.conf", en_ini(leer(f"{d}/{n}.conf"), "Appearance", {"color_scheme_path": f"{d}/colors/irokai.conf", "custom_palette": "true"}))
    for n in ("qt5ct", "qt6ct"): paso(lambda: p_qt(n))

    def p_kde():
        escribir(f"{DATOS}/color-schemes/irokai.colors", ini({"General": {"ColorScheme": "irokai", "Name": "Irokai"}} | kde(c)))
        g = f"{CFG}/kdeglobals"
        if os.path.exists(g) or hay("dolphin", "kate", "okular", "gwenview", "ark", "kwriteconfig6"):
            if escribir(g, en_kdeglobals(leer(g), c)) and not os.environ.get("IROKAI_PRUEBAS") and hay("dbus-send"):
                orden("dbus-send", "--session", "--type=signal", "/KGlobalSettings", "org.kde.KGlobalSettings.notifyChange", "int32:0", "int32:0")   # open KDE apps repaint
    paso(p_kde)

    def p_btop():
        f = f"{CFG}/btop/btop.conf"; t = leer(f)
        if t is None and not hay("btop"): return
        cambia = escribir(f"{CFG}/btop/themes/irokai.theme", btop(c)); linea = 'color_theme = "irokai"'
        t = t or ""; nuevo = re.sub(r"(?m)^color_theme\s*=.*$", linea, t) if re.search(r"(?m)^color_theme\s*=", t) else (t.rstrip("\n") + "\n" if t.strip() else "") + linea + "\n"
        if (escribir(f, nuevo) or cambia) and not os.environ.get("IROKAI_PRUEBAS") and hay("pkill"): orden("pkill", "-USR2", "-x", "btop")   # its signal to reload
    paso(p_btop)

    def p_cava():
        f = f"{CFG}/cava/config"; t = leer(f)
        if t is None: return
        cambia = escribir(f"{CFG}/cava/themes/irokai", cava(c))
        if (escribir(f, en_ini(t, "color", {"theme": '"irokai"'})) or cambia) and not os.environ.get("IROKAI_PRUEBAS") and hay("pkill"): orden("pkill", "-USR2", "-x", "cava")   # colours only
    paso(p_cava)
    gnome(lado)
    return 1 if fallos else 0


def quitar():
    for v in (3, 4):
        f = f"{CFG}/gtk-{v}.0/gtk.css"; t = leer(f)
        if t is not None and "irokai.css" in t:
            t = en_gtk(t, False)
            if t.strip() or os.path.islink(f): escribir(f, t)
            else: os.remove(f)
    for n in ("qt5ct", "qt6ct"):
        f = f"{CFG}/{n}/{n}.conf"; t = leer(f)
        if t and "colors/irokai.conf" in t: escribir(f, en_ini(t, "Appearance", {"color_scheme_path": None, "custom_palette": "false"}))
    f = f"{CFG}/kdeglobals"; t = leer(f)
    if t and re.search(r"(?m)^ColorScheme=irokai$", t): escribir(f, en_ini(sin_grupos(t, KDE_GRUPOS), "General", {"ColorScheme": None, "Name": None}))
    f = f"{CFG}/btop/btop.conf"; t = leer(f)
    if t and 'color_theme = "irokai"' in t: escribir(f, t.replace('color_theme = "irokai"', 'color_theme = "Default"'))
    f = f"{CFG}/cava/config"; t = leer(f)
    if t and re.search(r'(?m)^theme\s*=\s*"irokai"', t): escribir(f, en_ini(t, "color", {"theme": None}))
    for f in (f"{CFG}/gtk-3.0/irokai.css", f"{CFG}/gtk-4.0/irokai.css", f"{CFG}/qt5ct/colors/irokai.conf", f"{CFG}/qt6ct/colors/irokai.conf",
              f"{DATOS}/color-schemes/irokai.colors", f"{CFG}/btop/themes/irokai.theme", f"{CFG}/cava/themes/irokai"):
        try: os.remove(f)
        except OSError: pass
    return 0


if __name__ == "__main__":
    a = sys.argv[1:]
    if a[:1] == ["aplicar"] and len(a) == 3 and a[2] in ("dark", "light"): sys.exit(aplicar(a[1], a[2]))
    if a == ["quitar"]: sys.exit(quitar())
    print(__doc__, file=sys.stderr); sys.exit(2)
