#!/usr/bin/env python3
"""Sharing looks: an .irokai package (tar.gz) with estetica.conf and, optionally, its wallpapers.
Looks are loaded with "source" (bash), so importing someone else's .conf as is would run any $(…) inside it.
That's why importing does NOT copy it: a clean .conf is rewritten with only the known keys and values bash can't
execute. Wallpapers: only images and videos, no odd paths and no links.
Usage: esteticas_compartir.py exportar <estetica.conf> <destination.irokai> [wallpapers folder]
     esteticas_compartir.py importar <file.irokai> <user looks> <Wallpapers folder> [Irokai looks]
       → prints the imported look's name (slug); warnings go to stderr"""
import shutil, io, os, re, sys, tarfile

CLAVES = ["NOMBRE", "DESCRIPCION", "CARPETA", "COLORES", "ACENTO", "SIMBOLO", "PALETA", "SPICETIFY", "LOGO",
          "COLOR_TERMINAL", "ANIMACION", "REDONDEO", "BORDE", "HUECOS", "PALETA_IMAGEN", "KANJI", "FIJA"]   # the ones cargar_estilo reads
NUMERICAS = {"REDONDEO", "BORDE"}
# These end up inside ajustes.lua (and REDONDEO, BORDE and HUECOS go unquoted: Hyprland would run whatever they hold)
FORMATOS = {"REDONDEO": r"\d{1,3}", "BORDE": r"\d{1,3}", "HUECOS": r"\d{1,3}( \d{1,3})?", "ACENTO": r"[0-9a-fA-F]{6}", "ANIMACION": r"[a-z0-9_-]+", "KANJI": r"\S{1,2}", "FIJA": "si|no"}
MEDIOS = re.compile(r"\.(jpe?g|png|webp|gif|bmp|avif|jxl|mp4|webm|mkv|mov)$", re.I)
MAX_ARCHIVO, MAX_TOTAL, MAX_FONDOS = 300 << 20, 2 << 30, 500


def filtrar(texto):
    """→ (clean conf, dropped lines). Only KEY="value" with known keys and values free of $ ` \\ " and newlines."""
    limpio, fuera = {}, []
    for linea in texto.splitlines():
        l = linea.strip()
        if not l or l.startswith("#"):
            continue
        m = re.fullmatch(r'([A-Z_]+)=(?:"([^"$`\\\n]{0,300})"|([0-9]{1,3}))(?:\s+#.*)?', l)   # a trailing comment is dropped
        if not m or m.group(1) not in CLAVES or (m.group(3) is not None and m.group(1) not in NUMERICAS):
            fuera.append(linea[:80])
            continue
        valor = m.group(2) if m.group(2) is not None else m.group(3)
        if m.group(1) in FORMATOS and not re.fullmatch(FORMATOS[m.group(1)], valor):
            fuera.append(linea[:80])
            continue
        limpio[m.group(1)] = valor
    return limpio, fuera


def escribir_conf(d):
    return "".join(f'{k}={d[k]}\n' if k in NUMERICAS and d[k].isdigit() else f'{k}="{d[k]}"\n' for k in CLAVES if k in d)


def slug(nombre, ocupados):
    s = re.sub(r"[^a-z0-9]+", "-", nombre.lower()).strip("-")[:30] or "importada"
    final, n = s, 2
    while final in ocupados:
        final, n = f"{s}-{n}", n + 1
    return final


def exportar(conf, destino, fondos=None):
    d, _ = filtrar(open(conf, encoding="utf-8").read())   # exported already clean
    datos = escribir_conf(d).encode()
    with tarfile.open(destino, "w:gz") as t:
        i = tarfile.TarInfo("estetica.conf"); i.size = len(datos); i.mode = 0o644
        t.addfile(i, io.BytesIO(datos))
        if fondos and os.path.isdir(fondos):
            for f in sorted(os.listdir(fondos))[:MAX_FONDOS]:
                p = os.path.join(fondos, f)
                if MEDIOS.search(f) and os.path.isfile(p) and not os.path.islink(p):
                    t.add(p, arcname="fondos/" + f, recursive=False)


def importar(archivo, estilos, walls, sistema=None):
    with tarfile.open(archivo, "r:gz") as t:
        # one at a time and capped: getmembers() with 300,000 empty files took seconds and ate memory
        miembros = []
        for m in t:
            miembros.append(m)
            if len(miembros) > MAX_FONDOS + 10:
                sys.exit("El paquete tiene demasiados archivos")
        conf = next((m for m in miembros if m.name == "estetica.conf" and m.isreg() and m.size < 20000), None)
        if not conf:
            sys.exit("No es una estética de Irokai (falta estetica.conf)")
        d, fuera = filtrar(t.extractfile(conf).read().decode("utf-8", "replace"))
        for l in fuera:
            print(f"ignorado: {l}", file=sys.stderr)
        if "NOMBRE" not in d:
            sys.exit("La estética no tiene NOMBRE")
        ocupados = {f[:-5] for dd in (estilos, sistema) if dd and os.path.isdir(dd) for f in os.listdir(dd) if f.endswith(".conf")}
        ocupados |= {x for x in os.listdir(walls)} if os.path.isdir(walls) else set()
        s = slug(d["NOMBRE"], ocupados)
        d["CARPETA"] = s
        total, fondos = 0, []
        for m in miembros:
            nombre = m.name[len("fondos/"):] if m.name.startswith("fondos/") else ""
            # only regular files directly inside fondos/, with a normal name and an image or video extension
            if not nombre or "/" in nombre or nombre.startswith(".") or not m.isreg() or not MEDIOS.search(nombre):
                continue
            total += m.size
            if m.size > MAX_ARCHIVO or total > MAX_TOTAL or len(fondos) >= MAX_FONDOS:
                sys.exit("El paquete es demasiado grande")
            fondos.append((m, nombre))
        os.makedirs(estilos, exist_ok=True)
        if fondos:
            dest = os.path.join(walls, s); os.makedirs(dest, exist_ok=True)
            for m, nombre in fondos:
                with t.extractfile(m) as src, open(os.path.join(dest, nombre), "wb") as out:
                    shutil.copyfileobj(src, out, 1 << 20)   # in chunks (a 300 MB video used to be read into memory in one go)
    open(os.path.join(estilos, s + ".conf"), "w", encoding="utf-8").write(escribir_conf(d))
    return s, len(fondos)


if __name__ == "__main__":
    a = sys.argv[1:]
    if len(a) >= 3 and a[0] == "exportar":
        exportar(a[1], a[2], a[3] if len(a) > 3 else None)
    elif len(a) >= 4 and a[0] == "importar":
        s, n = importar(a[1], a[2], a[3], a[4] if len(a) > 4 else None)
        print(s, n)
    else:
        sys.exit(__doc__)
