#!/usr/bin/env python3
"""Irokai profiles: the desktop (shell.json) inside a profile, and .irokai packages for sharing.

  perfil_escritorio.py exportar <shell.json>                    → JSON with the shareable settings (stdout)
  perfil_escritorio.py aplicar <shell.json> <escritorio.json>   → merges the shareable settings into shell.json (desktop not running)
  perfil_escritorio.py paquete <profile-folder> <destination> [--fondo]
  perfil_escritorio.py desempaquetar <file.irokai> <destination>
  perfil_escritorio.py firma <profile-folder>                   → a hash of what the profile sets (not its picture or its name)
  perfil_escritorio.py igual <profiles> <profile-folder> [id]   → the saved profile that is already this one, if any
  perfil_escritorio.py repetidos <profiles> [name to keep…]     → the names of the exact copies that can go

Security (packages come from other people, e.g. from the Store):
  - only files from a fixed list get in, each with a size limit; no paths, links or folders;
  - escritorio.json: only shareable keys from the schema (Esquema.js), nothing that looks like a command, path, URL or secret;
  - irokai.conf: only the known appearance keys, with simple values;
  - images are checked by their header (JPEG/PNG/WebP).
"""
import hashlib, io, json, os, re, shutil, sys, tarfile
from pathlib import Path

AQUI = Path(__file__).resolve().parent
ESQUEMA = AQUI.parent / "shell" / "nucleo" / "Esquema.js"
PELIGROSO = re.compile(r"(command|cmd|exec|script|path|ruta|dir|carpeta|file|archivo|url|uri|token|password|clave|secret|key)$", re.I)
CONF_PERMITIDAS = {"ESTETICA_AUTO", "PALETA_POR_FONDO", "ANIMACIONES", "RENDIMIENTO", "SONIDOS", "SONIDOS_NIVEL", "TERMINAL_LEGIBLE",
                   "COLORES_INTENSIDAD", "COLORES_ACENTO", "REDUCIR_ANIM", "SPOTIFY_COLORES",
                   "COLORES_ELEGIDOS", "COLORES_ROTAR_CADA", "COLORES_TERMINAL"}
ARCHIVOS = {  # name: maximum size in bytes
    "escritorio.json": 256 * 1024, "ficha.json": 16 * 1024, "estilo": 200, "irokai.conf": 8 * 1024,
    "colores-fijos": 8 * 1024, "paleta.json": 64 * 1024, "modo-color": 16, "vista.jpg": 2 * 1024 * 1024, "fondo.jpg": 25 * 1024 * 1024, "fondo.png": 25 * 1024 * 1024,
    "fondo.webp": 25 * 1024 * 1024,
}
MAX_TOTAL = 40 * 1024 * 1024


def esquema():
    """{key: shareable} read from Esquema.js (no node needed: each entry is one `{ k: "…", … }` line)."""
    claves = {}
    for linea in ESQUEMA.read_text(encoding="utf-8").splitlines():
        m = re.match(r'\s*\{\s*k:\s*"([a-zA-Z0-9]+)"', linea)
        if m:
            claves[m.group(1)] = "comp: false" not in linea
    return claves


def limpio(v, prof=0):
    """A preset value: no huge strings, shallow nesting, short lists."""
    if prof > 6:
        raise ValueError("demasiado anidado")
    if isinstance(v, str):
        if len(v) > 300:
            raise ValueError("texto demasiado largo")
        return v
    if isinstance(v, bool) or v is None or isinstance(v, (int, float)):
        return v
    if isinstance(v, list):
        if len(v) > 100:
            raise ValueError("lista demasiado larga")
        return [limpio(x, prof + 1) for x in v]
    if isinstance(v, dict):
        return {str(k)[:60]: limpio(x, prof + 1) for k, x in v.items() if not PELIGROSO.search(str(k))}
    raise ValueError("tipo raro")


# widget options that tend to be personal: the greeting's name, the polaroid caption, the countdown (someone's
# birthday and its date), the cities and the list of apps. They're dropped when sharing (each goes back to its default), and
# so is the id, which names the file of someone's notes and tasks: whoever puts the desktop on keeps their own
WIDGET_PRIVADO = {"nombre", "pie", "titulo", "fecha", "ciudadExtra", "zonaExtra", "ciudades", "pista", "uid"}


def compartible(datos):
    comp = esquema()
    out = {}
    for k, v in (datos or {}).items():
        if comp.get(k) is True and not PELIGROSO.search(k):
            try:
                out[k] = limpio(v)
            except ValueError:
                continue
            if k == "widgets" and isinstance(out[k], list):
                out[k] = [{a: b for a, b in w.items() if a not in WIDGET_PRIVADO and not (a == "apps" and isinstance(b, str))} if isinstance(w, dict) else w for w in out[k]]
    return out


def escribir_atomico(ruta, texto):
    ruta = Path(ruta)
    ruta.parent.mkdir(parents=True, exist_ok=True)
    tmp = ruta.with_name(ruta.name + ".irokai-tmp")
    tmp.write_text(texto, encoding="utf-8")
    os.replace(tmp, ruta)


def es_imagen(b):
    return b[:3] == b"\xff\xd8\xff" or b[:8] == b"\x89PNG\r\n\x1a\n" or (b[:4] == b"RIFF" and b[8:12] == b"WEBP")


def cmd_exportar(shell_json):
    try:
        d = json.loads(Path(shell_json).read_text(encoding="utf-8"))
    except (OSError, ValueError):
        d = {}
    print(json.dumps(compartible(d)))


def cmd_aplicar(shell_json, escritorio):
    try:
        d = json.loads(Path(shell_json).read_text(encoding="utf-8"))
    except (OSError, ValueError):
        d = {}
    nuevo = compartible(json.loads(Path(escritorio).read_text(encoding="utf-8")))
    comp = esquema()
    for k, c in comp.items():   # shareable settings the preset doesn't carry go back to their defaults (removed: the desktop fills them in)
        if c and k not in nuevo:
            d.pop(k, None)
    d.update(nuevo)
    escribir_atomico(shell_json, json.dumps(d, indent=2) + "\n")


def cmd_paquete(carpeta, destino, fondo=False):
    carpeta, destino = Path(carpeta), Path(destino)
    destino.mkdir(parents=True, exist_ok=True)
    if (carpeta / "escritorio.json").is_file():
        escribir_atomico(destino / "escritorio.json", json.dumps(compartible(json.loads((carpeta / "escritorio.json").read_text(encoding="utf-8")))))
    if (carpeta / "irokai.conf").is_file():
        lineas = [l for l in (carpeta / "irokai.conf").read_text(encoding="utf-8").splitlines()
                  if re.match(r"^([A-Z_]+)=([A-Za-z0-9_.-]*)$", l) and l.split("=")[0] in CONF_PERMITIDAS]
        (destino / "irokai.conf").write_text("\n".join(lineas) + "\n", encoding="utf-8")
    # NOT vista.jpg: it's a screenshot taken when saving and may show whatever you had open
    for f in ("estilo", "colores-fijos", "modo-color", "paleta.json"):
        if (carpeta / f).is_file():
            shutil.copy2(carpeta / f, destino / f)
    if fondo and (carpeta / "fondo").is_file():
        partes = (carpeta / "fondo").read_text(encoding="utf-8").split(" ", 1)
        if len(partes) == 2 and partes[0] == "fijo" and Path(partes[1].strip()).is_file():
            src = Path(partes[1].strip())
            ext = src.suffix.lower().lstrip(".").replace("jpeg", "jpg")
            if ext in ("jpg", "png", "webp") and es_imagen(src.read_bytes()[:16]):
                shutil.copy2(src, destino / f"fondo.{ext}")
    ficha = {"formato": 1, "nombre": carpeta.name, "irokai": (AQUI.parent / "VERSION").read_text().strip() if (AQUI.parent / "VERSION").is_file() else ""}
    (destino / "ficha.json").write_text(json.dumps(ficha), encoding="utf-8")


def cmd_desempaquetar(archivo, destino):
    destino = Path(destino)
    destino.mkdir(parents=True, exist_ok=True)
    total = 0
    with tarfile.open(archivo, "r:gz") as t:
        # one at a time and at most 50 entries: with getmembers() a package of 300,000 empty files (1.3 MB) took 4 s
        # and ate memory before anything was checked. A profile has fewer than 12.
        for n, m in enumerate(t):
            if n >= 50:
                raise SystemExit("demasiados archivos en el paquete")
            nombre = m.name[len("perfil/"):] if m.name.startswith("perfil/") else None
            if m.isdir() and m.name in ("perfil", "perfil/"):
                continue
            if nombre is None or not m.isfile() or "/" in nombre or nombre not in ARCHIVOS:
                print(f"ignorado: {m.name}", file=sys.stderr)
                continue
            if m.size > ARCHIVOS[nombre] or total + m.size > MAX_TOTAL:
                raise SystemExit(f"demasiado grande: {nombre}")
            datos = t.extractfile(m).read(ARCHIVOS[nombre] + 1)
            total += len(datos)
            if nombre.endswith((".jpg", ".png", ".webp")) and not es_imagen(datos[:16]):
                raise SystemExit(f"no es una imagen: {nombre}")
            if nombre.endswith(".json"):
                try:
                    obj = json.loads(datos.decode("utf-8"))
                except (UnicodeDecodeError, ValueError):
                    raise SystemExit(f"JSON roto: {nombre}")
                if nombre == "escritorio.json":
                    obj = compartible(obj)
                elif nombre == "paleta.json":   # only colours: lowercase keys with #rrggbb values
                    if not isinstance(obj, dict) or not isinstance(obj.get("dark"), dict):
                        continue
                    obj = {"nombre": str(obj.get("nombre", ""))[:40],
                           "dark": {k: v for k, v in obj["dark"].items() if re.match(r"^[a-z_]{2,40}$", k) and isinstance(v, str) and re.match(r"^#[0-9a-fA-F]{6}$", v)}}
                elif not isinstance(obj, dict):
                    raise SystemExit("ficha rota")
                else:
                    obj = {k: v for k, v in obj.items() if k in ("formato", "nombre", "irokai", "autor", "descripcion", "etiquetas") and isinstance(v, (str, int, list))}
                datos = json.dumps(obj).encode()
            if nombre == "irokai.conf":
                lineas = [l for l in datos.decode("utf-8", "replace").splitlines()
                          if re.match(r"^([A-Z_]+)=([A-Za-z0-9_.-]*)$", l) and l.split("=")[0] in CONF_PERMITIDAS]
                datos = ("\n".join(lineas) + "\n").encode()
            if nombre == "estilo" and not re.match(rb"^[a-z0-9_-]{1,40}\s*$", datos):
                continue
            if nombre == "colores-fijos" and not re.match(rb"^[\w .#,:=-]*$", datos):
                continue
            if nombre == "modo-color" and datos.strip() not in (b"claro", b"oscuro"):   # light or dark, nothing else
                continue
            (destino / nombre).write_bytes(datos)
    if not (destino / "escritorio.json").is_file() and not (destino / "estilo").is_file():
        raise SystemExit("el paquete no trae ningún escritorio")
    for f in ("fondo.jpg", "fondo.png", "fondo.webp"):   # the package's wallpaper: the profile sets it when applied
        if (destino / f).is_file():
            (destino / "fondo").write_text(f"fijo-local {f}\n", encoding="utf-8")   # relative: the folder moves when imported
            break


NO_CUENTAN = {"vista.jpg", "ficha.json", "origen", "motivo"}   # they say where a profile came from, not what it sets


def firma(carpeta):
    h = hashlib.sha256()
    for f in sorted(Path(carpeta).iterdir()):
        if f.is_file() and f.name not in NO_CUENTAN:
            h.update(f.name.encode() + b"\0" + hashlib.sha256(f.read_bytes()).digest())
    return h.hexdigest()


def guardados(perfiles):
    """The user's saved profiles, "cyber 2" before "cyber 10" (names starting with "_" are internal)."""
    def natural(d):
        return [int(x) if x.isdigit() else x.lower() for x in re.split(r"(\d+)", d.name)]
    return sorted((d for d in Path(perfiles).iterdir() if d.is_dir() and not d.name.startswith("_")), key=natural)


def igual(perfiles, carpeta, pid=""):
    """The same content already saved; or the same Store desktop in an older version that the user never touched."""
    if not Path(perfiles).is_dir():
        return ""
    nueva, anterior = firma(carpeta), ""
    for d in guardados(perfiles):
        f = firma(d)
        if f == nueva:
            return d.name
        try:
            if pid and (d / "origen").read_text(encoding="utf-8").split() == [pid, f]:
                anterior = d.name
        except (OSError, ValueError):
            pass
    return anterior


def repetidos(perfiles, conservar=()):
    if not Path(perfiles).is_dir():
        return []
    grupos = {}
    for d in guardados(perfiles):
        grupos.setdefault(firma(d), []).append(d.name)
    fuera = []
    for g in grupos.values():
        usados = [n for n in g if n in conservar] or g[:1]
        fuera += [n for n in g if n not in usados]
    return fuera


if __name__ == "__main__":
    a = sys.argv[1:]
    try:
        if a[:1] == ["exportar"] and len(a) == 2:
            cmd_exportar(a[1])
        elif a[:1] == ["aplicar"] and len(a) == 3:
            cmd_aplicar(a[1], a[2])
        elif a[:1] == ["paquete"] and len(a) >= 3:
            cmd_paquete(a[1], a[2], "--fondo" in a[3:])
        elif a[:1] == ["desempaquetar"] and len(a) == 3:
            cmd_desempaquetar(a[1], a[2])
        elif a[:1] == ["firma"] and len(a) == 2:
            print(firma(a[1]))
        elif a[:1] == ["igual"] and len(a) in (3, 4):
            print(igual(*a[1:]))
        elif a[:1] == ["repetidos"] and len(a) >= 2:
            print("".join(n + "\n" for n in repetidos(a[1], a[2:])), end="")
        else:
            raise SystemExit(__doc__)
    except (OSError, tarfile.TarError, ValueError) as e:
        raise SystemExit(f"error: {e}")
