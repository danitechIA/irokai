#!/usr/bin/env python3
"""Busca y descarga fondos SFW de Wallhaven (API pública, https://wallhaven.cc/help/api) a petición del usuario.
Uso: buscar_fondos.py <carpeta_destino> <búsqueda> [cantidad] [anime|general|todo]"""
import json, os, sys, time, urllib.parse, urllib.request

dest, q = sys.argv[1], sys.argv[2]
n = int(sys.argv[3]) if len(sys.argv) > 3 else 24
cat = {"anime": "010", "general": "100", "todo": "111"}.get(sys.argv[4] if len(sys.argv) > 4 else "todo", "111")
os.makedirs(dest, exist_ok=True)
UA = {"User-Agent": "Irokai-wallpapers/1.0"}
bajados, pagina = 0, 1
while bajados < n and pagina <= 5:
    url = os.environ.get("IROKAI_WALLHAVEN", "https://wallhaven.cc") + "/api/v1/search?" + urllib.parse.urlencode(
        {"q": q, "categories": cat, "purity": "100", "sorting": "relevance", "atleast": "1920x1080", "ratios": "16x9,16x10,21x9", "page": pagina})
    try:
        datos = json.load(urllib.request.urlopen(urllib.request.Request(url, headers=UA), timeout=30)).get("data", [])
    except Exception as e:
        sys.exit(f"    no se pudo buscar: {e}")
    if not datos:
        break
    for d in datos:
        if bajados >= n: break
        ruta = d.get("path")
        if not ruta: continue
        out = os.path.join(dest, "wallhaven-" + os.path.basename(ruta).split("wallhaven-")[-1])
        if os.path.exists(out) and os.path.getsize(out) > 10000:   # uno vacío o cortado se vuelve a bajar
            bajados += 1; continue
        parte = out + ".parte"
        try:
            with urllib.request.urlopen(urllib.request.Request(ruta, headers=UA), timeout=60) as r, open(parte, "wb") as f:
                if not r.headers.get("Content-Type", "").startswith("image/"): raise ValueError("no es una imagen")
                total = r.headers.get("Content-Length")
                escritos = 0
                while bloque := r.read(65536):
                    f.write(bloque); escritos += len(bloque)
                if total and escritos != int(total): raise ValueError("descarga cortada")
            os.replace(parte, out)   # el fondo aparece entero o no aparece
            bajados += 1
            print(f"    ↓ {os.path.basename(out)}  ({d.get('resolution', '')})", flush=True)
        except Exception:
            try: os.remove(parte)
            except OSError: pass
        time.sleep(0.3)
    pagina += 1
    time.sleep(1.4)   # respeta el límite de la API (45 peticiones/min)
print(f"    {bajados} fondos en {dest}")
