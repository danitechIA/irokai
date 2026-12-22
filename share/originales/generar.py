#!/usr/bin/env python3
"""Irokai's original wallpapers, ready for this computer. All of them are Irokai's own art, drawn from code.

They are drawn at 4K with Irokai's own renderer (dev/fondos, C++: light, haze, depth) and travel compressed in "fondos/" and
"animados/". Here they are only unpacked: scaled to the biggest screen, and with a fine grain so the skies show no bands.

Usage: generar.py <wallpapers folder> [--solo category] [--sin-animados] [--rapido]
           creates <folder>/<category>/irokai-<category>-N.png and <folder>/animados/irokai-*.mp4 (never overwrites)
       generar.py <wallpapers folder> --renovar
           swaps Irokai's wallpapers from before 3.2 for the new ones, under the same name. Prints the ones it swapped.
           Only the ones that are still there and still as Irokai made them: a retouched one, or another picture under that
           name, stays; one that was deleted does not come back.
"""
import concurrent.futures as cf
import glob
import os
import shutil
import subprocess
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
VARIANTES = {"japon": 3, "sakura": 3, "shonen": 6, "manga": 3, "anime": 3, "lofi": 3, "retro": 3, "pixel": 3, "mecha": 3,
             "calma": 3, "montana": 3, "cachyos": 3, "irokai": 5}
ANIMADOS = ["lofi-lluvia", "mecha-hud", "retro-rejilla", "sakura-noche"]
# rows of antiguos.png: 80×45 pixels of each wallpaper from before 3.2, in this order
ANTIGUOS = [f"{c}/irokai-{c}-{n}.png" for c in sorted(VARIANTES) for n in range(1, VARIANTES[c] + 1)] + [f"animados/irokai-{a}.mp4" for a in ANIMADOS]
MW, MH = 80, 45
# Highest difference (of 255) allowed in any square. The same picture drawn in another computer moves 1 or 2; even a small
# signature, more. When in doubt it stays: better an old wallpaper than someone's work lost.
MARGEN = 4
MAGICK = shutil.which("magick") or shutil.which("convert")   # ImageMagick 6 (Debian, Ubuntu) only has "convert"
# half the cores and low priority: the desktop stays smooth
HILOS = max(2, (os.cpu_count() or 4) // 2)
os.environ["MAGICK_THREAD_LIMIT"] = "1"     # (one per wallpaper: ImageMagick would take every core for each)


def ancho_pantalla():
    """2560 px, or the full 3840 if a connected screen is bigger than that (a 4K file is twice the size)."""
    for f in glob.glob(os.environ.get("IROKAI_DRM", "/sys/class/drm") + "/*/modes"):
        try:
            with open(f) as m:
                if int(m.readline().split("x")[0] or 0) > 2560:
                    return 3840
        except (OSError, ValueError):
            pass
    return 2560


def temporal(out):
    return f"{out}.{os.getpid()}.tmp"


def crear(rel, out, ancho):
    """Writes the wallpaper in one go (a cut halfway never leaves half a file). True if it could."""
    raiz = os.path.join(AQUI, "animados" if rel.startswith("animados/") else "fondos", os.path.splitext(os.path.basename(rel))[0].removeprefix("irokai-"))
    os.makedirs(os.path.dirname(out), exist_ok=True)
    tmp = temporal(out)
    try:
        for tal_cual in (raiz + ".mp4", raiz + ".png"):       # videos and pixel art (scaling it would blur its squares)
            if os.path.exists(tal_cual):
                shutil.copyfile(tal_cual, tmp)
                break
        else:
            tam = f"{ancho}x{ancho * 9 // 16}"
            subprocess.run([MAGICK, raiz + ".webp", "-resize", tam + "!", "(", "-size", tam, "tile:" + os.path.join(AQUI, "grano.png"), ")",
                            "-compose", "mathematics", "-define", "compose:args=0,0.007,1,-0.0035", "-composite", "-strip", "-depth", "8",
                            "-define", "png:compression-level=6", "PNG24:" + tmp], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        os.replace(tmp, out)
        return True
    except (OSError, subprocess.CalledProcessError) as e:
        print("aviso: no se pudo crear", rel, getattr(e, "strerror", None) or "(ImageMagick)", file=sys.stderr)
        return False
    finally:
        if os.path.exists(tmp):
            os.remove(tmp)


def puntos(archivo, *antes):
    """The picture as 80×45 colours."""
    r = subprocess.run([MAGICK, archivo, "-filter", "box", "-resize", f"{MW}x{MH}!", "-depth", "8", "rgb:-"], capture_output=True, input=antes[0] if antes else None)
    return r.stdout if r.returncode == 0 else b""


def medidas(p):
    if p.endswith(".mp4"):
        o = subprocess.run(["ffprobe", "-v", "error", "-select_streams", "v:0", "-show_entries", "stream=width,height", "-of", "csv=p=0:s=x", p], capture_output=True, text=True).stdout
        return o.strip()
    return subprocess.run([MAGICK, p, "-format", "%wx%h", "info:"], capture_output=True, text=True).stdout.strip()


def es_antiguo(p, referencia, letras):
    """Is it one of Irokai's from before 3.2, untouched? `letras` marks where its lettering goes: each distro drew it with its
    own font (Debian, Fedora and openSUSE gave 24-27 of the 48 a different look), so only the rest is compared."""
    video = p.endswith(".mp4")
    try:
        if medidas(p) != ("1920x1080" if video else "2560x1440"):
            return False
        if video:
            f = subprocess.run(["ffmpeg", "-v", "error", "-nostdin", "-i", p, "-frames:v", "1", "-f", "image2pipe", "-c:v", "ppm", "-"], capture_output=True).stdout
            vista = puntos("ppm:-", f)
        else:
            vista = puntos(p)
    except OSError:                 # no ffmpeg: it can't be told, so it stays
        return False
    return len(vista) == len(referencia) > 0 and all(letras[i // 3] or abs(a - b) <= MARGEN for i, (a, b) in enumerate(zip(vista, referencia)))


def renovar(dest):
    todo = subprocess.run([MAGICK, os.path.join(AQUI, "antiguos.png"), "-depth", "8", "rgb:-"], capture_output=True).stdout
    paso = MW * MH * 3
    letras = subprocess.run([MAGICK, os.path.join(AQUI, "antiguos-letras.png"), "-depth", "8", "gray:-"], capture_output=True).stdout
    if len(todo) != paso * len(ANTIGUOS) or len(letras) * 3 != len(todo):
        sys.exit("aviso: no se pudo leer la hoja de los fondos anteriores")
    ancho = ancho_pantalla()

    def uno(i):
        rel = ANTIGUOS[i]
        p = os.path.join(dest, rel)
        if os.path.islink(p) or not os.path.isfile(p) or not es_antiguo(p, todo[i * paso:(i + 1) * paso], letras[i * MW * MH:(i + 1) * MW * MH]):
            return True
        if not crear(rel, p, ancho):
            return False
        print(rel, flush=True)
        return True
    with cf.ThreadPoolExecutor(HILOS) as ex:
        return all(list(ex.map(uno, range(len(ANTIGUOS)))))


def main(args):
    if not args or args[0].startswith("-"):
        sys.exit(__doc__)
    if not MAGICK:
        sys.exit("aviso: falta ImageMagick")
    dest = os.path.abspath(os.path.expanduser(args[0]))
    os.nice(10)
    if "--renovar" in args:
        sys.exit(0 if renovar(dest) else 1)
    solo = args[args.index("--solo") + 1] if "--solo" in args else None
    trabajos = [f"{c}/irokai-{c}-{n}.png" for c in VARIANTES if solo in (None, c) for n in range(1, (1 if "--rapido" in args else VARIANTES[c]) + 1)]
    if "--sin-animados" not in args and solo in (None, "animados"):
        trabajos += [f"animados/irokai-{a}.mp4" for a in ANIMADOS]
    ancho = ancho_pantalla()

    def uno(rel):
        out = os.path.join(dest, rel)
        return rel, os.path.exists(out) or crear(rel, out, ancho)
    bien = True
    with cf.ThreadPoolExecutor(HILOS) as ex:
        for rel, ok in ex.map(uno, trabajos):
            bien = bien and ok
            if ok:
                print("  ✓", rel, flush=True)
    sys.exit(0 if bien else 1)


if __name__ == "__main__":
    main(sys.argv[1:])
