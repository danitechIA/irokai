#!/usr/bin/env python3
"""Default apps: what opens a link, a folder, a photo, a PDF… (Centre → Apps y arranque, or "irokai predeterminadas").
Reads the installed .desktop files, offers the ones that say they can open each kind and applies the choice with xdg-mime
(~/.config/mimeapps.list, which every desktop and app respects).

Usage: predeterminadas.py listar                 (JSON: [{id, actual, opciones: [[file.desktop, name]…]}])
     … poner <kind> <file.desktop>"""
import json, os, re, subprocess, sys
from concurrent.futures import ThreadPoolExecutor

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import fichas

HOME = os.path.expanduser("~")
MAXIMO = 8
# kind: (the type asked about, other types that go with it; only those the chosen app declares are set)
TIPOS = {
    "navegador": ("x-scheme-handler/https", ["x-scheme-handler/http", "text/html", "application/xhtml+xml"]),
    "correo": ("x-scheme-handler/mailto", []),
    "archivos": ("inode/directory", []),
    "texto": ("text/plain", ["text/markdown", "text/x-log", "application/json", "text/csv"]),
    "imagenes": ("image/png", ["image/jpeg", "image/webp", "image/gif", "image/bmp", "image/tiff", "image/avif", "image/svg+xml"]),
    "video": ("video/mp4", ["video/x-matroska", "video/webm", "video/quicktime", "video/x-msvideo", "video/mpeg"]),
    "musica": ("audio/mpeg", ["audio/flac", "audio/ogg", "audio/x-wav", "audio/mp4", "audio/x-opus+ogg", "audio/aac"]),
    "pdf": ("application/pdf", []),
}
# The terminal has no file type: the choice goes in ~/.config/xdg-terminals.list, first line first (freedesktop spec).
# Only the ones Irokai knows how to call: the same list, in the same order, as TERMINALES in lib/irokai/12-terminal.sh
TERMINALES = ["kitty", "foot", "Alacritty", "com.mitchellh.ghostty", "org.wezfurlong.wezterm", "org.kde.konsole", "org.gnome.Ptyxis", "org.gnome.Terminal", "xterm"]
LISTA = os.path.join(os.environ.get("XDG_CONFIG_HOME") or os.path.join(HOME, ".config"), "xdg-terminals.list")


def instaladas():
    return {b: {"nombre": fichas.texto(d, "Name", b[:-8]), "tipos": {t for t in d.get("MimeType", "").split(";") if t}, "oculta": fichas.si(d, "NoDisplay")}
            for b, (_, d) in fichas.instaladas().items()}


def actual(tipo):
    try:
        return subprocess.run(["xdg-mime", "query", "default", tipo], capture_output=True, text=True, timeout=5).stdout.strip().split(";")[0]
    except (OSError, subprocess.TimeoutExpired):
        return ""


def opciones(apps, tipo, puesta):
    """[[file, name]…] by name, one per app: the one in use first in line when two files are the same program."""
    visibles = {a["nombre"] for a in apps.values() if not a["oculta"]}
    por_nombre = {}
    for b, a in sorted(apps.items(), key=lambda x: (x[0] != puesta, x[1]["oculta"], x[0])):
        if b != puesta and tipo not in a["tipos"]: continue
        # a hidden file counts if it's a door to an app that IS in the menu (Okular opens PDFs through one of those)
        if b != puesta and a["oculta"] and a["nombre"] not in visibles: continue
        por_nombre.setdefault(a["nombre"].lower(), [b, a["nombre"]])
    todas = list(por_nombre.values())
    return sorted(todas[:MAXIMO], key=lambda x: x[1].lower())


def terminales(apps):
    """(the one in use, [[file, name]…])"""
    hay = [t + ".desktop" for t in TERMINALES if t + ".desktop" in apps]
    puesta = next((l for l in lineas_terminal() if l.split(":")[0] in hay), hay[0] if hay else "").split(":")[0]
    return puesta, sorted(([b, apps[b]["nombre"]] for b in hay), key=lambda x: x[1].lower())


def lineas_terminal():
    try:
        with open(LISTA, encoding="utf-8") as f: return [l.strip() for l in f if l.strip()]
    except OSError:
        return []


def poner_terminal(archivo):
    apps = instaladas()
    if archivo not in [o[0] for o in terminales(apps)[1]]: raise ValueError(f"Irokai no sabe usar «{archivo}» como terminal, o no está instalada")
    otras = [l for l in lineas_terminal() if l.split(":")[0] != archivo]
    os.makedirs(os.path.dirname(LISTA), exist_ok=True)
    with open(LISTA + ".tmp", "w", encoding="utf-8") as f: f.write("\n".join([archivo, *otras]) + "\n")
    os.replace(LISTA + ".tmp", LISTA)
    print(f"Ahora se abre con {apps[archivo]['nombre']}")


def listar():
    apps = instaladas()
    with ThreadPoolExecutor(4) as h:                      # xdg-mime takes ~50 ms each
        puestas = list(h.map(lambda t: actual(t[0]), TIPOS.values()))
    r = []
    for (id_, (tipo, _)), p in zip(TIPOS.items(), puestas):
        o = opciones(apps, tipo, p)
        if o: r.append({"id": id_, "actual": p if p in apps else "", "opciones": o})
    puesta, o = terminales(apps)
    if o: r.append({"id": "terminal", "actual": puesta, "opciones": o})
    return r


def poner(id_, archivo):
    if id_ == "terminal": return poner_terminal(archivo)
    if id_ not in TIPOS: raise ValueError(f"«{id_}» no es un tipo: {', '.join([*TIPOS, 'terminal'])}")
    a = instaladas().get(archivo) if re.fullmatch(r"[^/\x00-\x1f]+\.desktop", archivo) else None
    if not a: raise ValueError(f"No encuentro la app «{archivo}»")
    tipo, otros = TIPOS[id_]
    if tipo not in a["tipos"] and archivo != actual(tipo): raise ValueError(f"{a['nombre']} no dice que sepa abrir eso")
    try:
        r = subprocess.run(["xdg-mime", "default", archivo, tipo, *[t for t in otros if t in a["tipos"]]], capture_output=True, text=True, timeout=15)
    except FileNotFoundError:
        raise ValueError("Falta xdg-utils (xdg-mime)")
    if r.returncode or actual(tipo) != archivo: raise ValueError((r.stderr.strip().split("\n")[-1:] or [""])[0] or "No se pudo cambiar")
    print(f"Ahora se abre con {a['nombre']}")


if __name__ == "__main__":
    a = sys.argv[1:]
    try:
        if a == ["listar"]: print(json.dumps(listar(), ensure_ascii=False))
        elif len(a) == 3 and a[0] == "poner": poner(a[1], a[2])
        else: sys.exit(__doc__)
    except ValueError as e:
        sys.exit(str(e))
