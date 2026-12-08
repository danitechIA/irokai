#!/usr/bin/env python3
"""Busca y descarga fondos animados de MotionBGs (https://motionbgs.com, vídeos en bucle) a petición del usuario,
en Full HD (1920×1080: el 4K gasta mucha más gráfica como fondo). Sin cuentas ni claves: como un navegador.
Uso: buscar_animados.py <carpeta_destino> <búsqueda> [cantidad]"""
import os, re, sys, time, urllib.parse, urllib.request

WEB = "https://motionbgs.com"
UA = {"User-Agent": "Irokai-animados/1.0 (escritorio para Linux)"}   # sin hacerse pasar por un navegador


def leer(url):
    with urllib.request.urlopen(urllib.request.Request(url, headers=UA), timeout=30) as r:
        return r.geturl(), r.read().decode("utf-8", "ignore")


def resultados(html):
    """Fondos de una página de resultados: «<a title="… live wallpaper" href=/nombre>» (lo demás es el menú)."""
    vistos = []
    for nombre in re.findall(r'<a title="[^"]*live wallpaper" href="?/([a-z0-9-]+)', html):
        if nombre not in vistos:
            vistos.append(nombre)
    return vistos


def descarga_hd(html):
    m = re.search(r'href="?(/dl/hd/\d+)', html)
    return WEB + m.group(1) + "/" if m else None


if __name__ == "__main__":
    if len(sys.argv) < 3:
        sys.exit(__doc__)
    dest, q = sys.argv[1], sys.argv[2]
    n = int(sys.argv[3]) if len(sys.argv) > 3 else 8
    os.makedirs(dest, exist_ok=True)
    try:
        base, html = leer(f"{WEB}/search?q={urllib.parse.quote(q)}")
    except Exception as e:
        sys.exit(f"    no se pudo buscar: {e}")
    nombres, pagina = resultados(html), 2
    while len(nombres) < n and pagina <= 5 and re.search(rf'href="?{re.escape(urllib.parse.urlparse(base).path)}{pagina}/', html):
        try:
            _, html = leer(f"{base.rstrip('/')}/{pagina}/")
        except Exception:
            break
        nombres += [x for x in resultados(html) if x not in nombres]; pagina += 1
    if not nombres:
        sys.exit(f"    no hay fondos animados para «{q}». Prueba en inglés (rain, city, space, anime…)")
    bajados = 0
    for nombre in nombres:
        if bajados >= n:
            break
        out = os.path.join(dest, nombre + ".mp4")
        if os.path.exists(out) and os.path.getsize(out) > 100000:
            bajados += 1; continue
        try:
            url = descarga_hd(leer(f"{WEB}/{nombre}")[1])
            if not url:
                continue
            tmp = out + ".parte"
            with urllib.request.urlopen(urllib.request.Request(url, headers=UA), timeout=120) as r, open(tmp, "wb") as f:
                if "video" not in r.headers.get("Content-Type", ""):
                    raise ValueError("no es un vídeo")
                while bloque := r.read(1 << 20):
                    f.write(bloque)
            os.replace(tmp, out)
            bajados += 1
            print(f"    ↓ {nombre}.mp4  ({os.path.getsize(out) // 1048576} MB)", flush=True)
        except Exception:
            try: os.remove(out + ".parte")
            except OSError: pass
        time.sleep(1)   # sin prisas: no cargar la web
    print(f"    {bajados} fondos animados en {dest}")
