#!/usr/bin/env python3
"""Downloads one wallpaper from a link: only if it really is an image or a video, and whole or not at all.
Usage: bajar_fondo.py <folder> <http(s) link>  → prints the resulting path (exit 1 and a reason on stderr otherwise)
The extension comes from the file's own first bytes: many links have none, or lie (a web page saved as .jpg left a black wallpaper)."""
import os, re, sys, tempfile, urllib.parse, urllib.request

MAX = 400 * 1024 * 1024


def tipo(b):
    if b[:3] == b"\xff\xd8\xff": return ".jpg"
    if b[:8] == b"\x89PNG\r\n\x1a\n": return ".png"
    if b[:4] == b"RIFF" and b[8:12] == b"WEBP": return ".webp"
    if b[:6] in (b"GIF87a", b"GIF89a"): return ".gif"
    if b[:4] == b"\x1aE\xdf\xa3": return ".webm"
    if b[4:8] == b"ftyp": return None if b[8:12] in (b"avif", b"avis", b"heic", b"heix", b"mif1") else ".mp4"
    return None


def nombre(url):
    n = os.path.basename(urllib.parse.unquote(urllib.parse.urlsplit(url).path))
    n = re.sub(r"[^\w .()-]", "", os.path.splitext(n)[0]).strip(" .-")[:80]
    return n or "fondo"


def libre(carpeta, base, ext):
    """A name nobody uses: never on top of another wallpaper."""
    f, i = os.path.join(carpeta, base + ext), 2
    while os.path.exists(f):
        f, i = os.path.join(carpeta, f"{base}-{i}{ext}"), i + 1
    return f


def iguales(a, b):
    if os.path.getsize(a) != os.path.getsize(b): return False
    with open(a, "rb") as x, open(b, "rb") as y:
        while True:
            p, q = x.read(1 << 20), y.read(1 << 20)
            if p != q: return False
            if not p: return True


def bajar(carpeta, url):
    if not re.match(r"https?://", url, re.I): raise ValueError("enlace no válido")
    url = urllib.parse.quote(url, safe="%/:=&?~#+!$,;'@()*[]")      # spaces and accents pasted as they are
    fd, parte = tempfile.mkstemp(prefix=".bajando-", dir=carpeta)
    try:
        with os.fdopen(fd, "wb") as f, urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "Irokai-wallpapers/1.0"}), timeout=30) as r:
            total, n, ext = r.headers.get("Content-Length"), 0, None
            while b := r.read(1 << 16):
                if not n:
                    ext = tipo(b)
                    if not ext: raise ValueError("el enlace no es una imagen ni un vídeo")
                f.write(b); n += len(b)
                if n > MAX: raise ValueError("pesa demasiado")
            if not n or (total and n != int(total)): raise ValueError("descarga cortada")
        base = nombre(url); ya = os.path.join(carpeta, base + ext)
        if os.path.exists(ya) and iguales(ya, parte): return ya
        out = libre(carpeta, base, ext); os.chmod(parte, 0o644); os.rename(parte, out); return out
    finally:
        if os.path.exists(parte): os.remove(parte)


if __name__ == "__main__":
    try: print(bajar(sys.argv[1], sys.argv[2]))
    except (OSError, ValueError) as e: sys.exit(str(e))
