#!/usr/bin/env python3
"""Screen-size copies of the wallpapers (originals are left untouched).

Decoding a 6000×4000 image costs ~0.8 s of CPU on every wallpaper change and uploads a huge texture
to the GPU, only to be shown at 1920×1080. This keeps a scaled copy (covering the screen, same relative
path and extension); if the wallpaper already fits, a link is enough.

Usage: pantalla.py <wallpapers folder> <copies folder> <width> <height> [single file | --miniaturas [single file]]
With --miniaturas it always downscales (never links) and writes light .jpg files for the wallpaper picker.
"""
import os
import subprocess
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import miniatura

EXT = (".jpg", ".jpeg", ".png", ".webp")
orig, dest, W, H = sys.argv[1], sys.argv[2], int(sys.argv[3]), int(sys.argv[4])
solo = sys.argv[5] if len(sys.argv) > 5 else None
MINI = solo == "--miniaturas"
if MINI:   # "--miniaturas <file>": only that wallpaper's (when generating one, so the picker doesn't load the original)
    solo = sys.argv[6] if len(sys.argv) > 6 else None


def tam(p):
    o = subprocess.run(["magick", "identify", "-format", "%w %h", p + "[0]"], capture_output=True, text=True).stdout.split()
    return (int(o[0]), int(o[1])) if len(o) == 2 else (0, 0)


VERSION = "4"   # 4: cover the screen (like any desktop); only very different ones (portrait…) are fitted


def temporal(dst):
    """A temp name unique to this process: if two create the same copy at once (start-up sync and a Super+N),
    a shared name mixed their bytes and left the copy half-written for good."""
    return f"{dst}.{os.getpid()}.tmp{os.path.splitext(dst)[1]}"


def borrar(f):
    try:
        os.remove(f)
    except OSError:
        pass


def encajar(src, dst):
    """Wallpaper with a different aspect ratio: shown whole and centred, with the gaps filled by the same image
    enlarged, blurred and darkened (no black bars, no cropping)."""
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
        vieja, rel = miniatura.antigua(orig, rel), miniatura.nombre(rel)
        if vieja and not os.path.exists(os.path.join(dest, rel)) and os.path.isfile(os.path.join(dest, vieja)):
            os.replace(os.path.join(dest, vieja), os.path.join(dest, rel))       # made by 3.0: renamed, not made again
    dst = os.path.join(dest, rel)
    if os.path.lexists(dst) and os.path.getmtime(dst if not os.path.islink(dst) else src) >= os.path.getmtime(src):
        return
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    if os.path.lexists(dst):
        os.remove(dst)
    w, h = (W * 9, H * 9) if MINI else tam(src)
    if not MINI and w and h and abs(w / h - W / H) / (W / H) >= 0.45:   # e.g. portrait on a landscape screen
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
    except FileExistsError:                  # another process created it at the same time: done
        pass                     # already fits the screen: a link, takes no space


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
            vistos.add(miniatura.nombre(r) if MINI else r)
            try:
                preparar(p)
            except Exception as e:
                print("aviso:", p, e, file=sys.stderr)
# remove copies of deleted wallpapers
for d, _, fs in os.walk(dest):
    for f in fs:
        rel = os.path.relpath(os.path.join(d, f), dest)
        if ".tmp." in f:                     # being created by another process (Super+N at the same time): leave it
            continue
        if f.lower().endswith(EXT) and rel not in vistos:
            os.remove(os.path.join(d, f))
if not MINI and not solo:
    open(marca, "w").write(VERSION + "\n")
