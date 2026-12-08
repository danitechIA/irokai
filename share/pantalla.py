#!/usr/bin/env python3
"""Copia de los fondos al tamaño de la pantalla (los originales no se tocan).

Noctalia decodifica la imagen entera en cada cambio de fondo: uno de 6000×4000 cuesta ~0,8 s de CPU
y sube a la GPU una textura enorme, solo para verse a 1920×1080. Aquí se guarda una copia escalada
(«cubrir» la pantalla, misma ruta relativa y extensión); si el fondo ya cabe, basta un enlace.

Uso: pantalla.py <carpeta fondos> <carpeta copia> <ancho> <alto> [archivo concreto | --miniaturas [archivo concreto]]
Con --miniaturas siempre reduce (nunca enlaza) y guarda .jpg ligeros: los usa el selector de fondos.
"""
import os
import subprocess
import sys

EXT = (".jpg", ".jpeg", ".png", ".webp")
orig, dest, W, H = sys.argv[1], sys.argv[2], int(sys.argv[3]), int(sys.argv[4])
solo = sys.argv[5] if len(sys.argv) > 5 else None
MINI = solo == "--miniaturas"
if MINI:   # «--miniaturas <archivo>»: solo la de ese fondo (al generar uno, para que el selector no cargue el original)
    solo = sys.argv[6] if len(sys.argv) > 6 else None


def tam(p):
    o = subprocess.run(["magick", "identify", "-format", "%w %h", p + "[0]"], capture_output=True, text=True).stdout.split()
    return (int(o[0]), int(o[1])) if len(o) == 2 else (0, 0)


VERSION = "4"   # 4: cubren la pantalla (como cualquier escritorio); solo las muy distintas (verticales…) se encajan


def temporal(dst):
    """Nombre temporal propio de este proceso: si dos crean la misma copia a la vez (la sincronización del arranque y un
    Super+N), con un nombre común mezclaban sus bytes y la copia quedaba a medias para siempre («fondo sin cargar del todo»)."""
    return f"{dst}.{os.getpid()}.tmp{os.path.splitext(dst)[1]}"


def borrar(f):
    try:
        os.remove(f)
    except OSError:
        pass


def encajar(src, dst):
    """Fondo con otra proporción: entero y centrado, con los huecos rellenos por la misma imagen
    ampliada, desenfocada y oscurecida (sin franjas negras ni recortes)."""
    tmp = temporal(dst)
    r = subprocess.run(["magick", src + "[0]",
                        "(", "-clone", "0", "-resize", f"{W}x{H}^", "-gravity", "center", "-extent", f"{W}x{H}",
                        "-resize", "10%", "-blur", "0x6", "-resize", f"{W}x{H}!", "-modulate", "68,90", ")",
                        "(", "-clone", "0", "-resize", f"{W}x{H}", ")",
                        "-delete", "0", "-gravity", "center", "-composite", "-quality", "92", tmp], capture_output=True)
    if r.returncode == 0:
        os.replace(tmp, dst)
        return True
    borrar(tmp)
    return False


def preparar(src):
    rel = os.path.relpath(src, orig)
    if MINI:
        rel = os.path.splitext(rel)[0] + ".jpg"
    dst = os.path.join(dest, rel)
    if os.path.lexists(dst) and os.path.getmtime(dst if not os.path.islink(dst) else src) >= os.path.getmtime(src):
        return
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    if os.path.lexists(dst):
        os.remove(dst)
    w, h = (W * 9, H * 9) if MINI else tam(src)
    if not MINI and w and h and abs(w / h - W / H) / (W / H) >= 0.45:   # p. ej. vertical en pantalla horizontal
        if encajar(src, dst):
            return
    if w and (w > W * 1.15 or h > H * 1.15):
        tmp = temporal(dst)
        args = ["-resize", f"{W}x{H}^", "-gravity", "center", "-extent", f"{W}x{H}", "-quality", "82"] if MINI else ["-resize", f"{W}x{H}^", "-gravity", "center", "-extent", f"{W}x{H}", "-quality", "92"]
        r = subprocess.run(["magick", src + "[0]", *args, tmp], capture_output=True)
        if r.returncode == 0:
            os.replace(tmp, dst)
            return
        borrar(tmp)
    try:
        os.symlink(src, dst)
    except FileExistsError:                  # otro proceso la creó a la vez: ya está
        pass                     # ya cabe en la pantalla: enlace, no ocupa espacio


marca = os.path.join(dest, ".version")
if not MINI and not solo and (not os.path.exists(marca) or open(marca).read().strip() != VERSION):
    for d, _, fs in os.walk(dest):
        for f in fs:
            if f != ".version":
                os.remove(os.path.join(d, f))
    os.makedirs(dest, exist_ok=True)

if solo:
    if solo.lower().endswith(EXT) and os.path.abspath(solo).startswith(os.path.abspath(orig)):
        preparar(solo)
    sys.exit(0)

vistos = set()
for d, _, fs in os.walk(orig):
    for f in fs:
        if f.lower().endswith(EXT):
            p = os.path.join(d, f)
            r = os.path.relpath(p, orig)
            vistos.add(os.path.splitext(r)[0] + ".jpg" if MINI else r)
            try:
                preparar(p)
            except Exception as e:
                print("aviso:", p, e, file=sys.stderr)
# quitar copias de fondos borrados
for d, _, fs in os.walk(dest):
    for f in fs:
        rel = os.path.relpath(os.path.join(d, f), dest)
        if ".tmp." in f:                     # a medio crear por otro proceso (Super+N a la vez): no se toca
            continue
        if f.lower().endswith(EXT) and rel not in vistos:
            os.remove(os.path.join(d, f))
if not MINI and not solo:
    open(marca, "w").write(VERSION + "\n")
