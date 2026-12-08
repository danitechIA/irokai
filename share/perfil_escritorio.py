#!/usr/bin/env python3
"""Perfiles de Irokai 3: el escritorio (shell.json) dentro de un perfil y los paquetes .irokai para compartir.

  perfil_escritorio.py exportar <shell.json>                    → JSON con lo compartible (stdout)
  perfil_escritorio.py aplicar <shell.json> <escritorio.json>   → mezcla lo compartible en shell.json (sin el escritorio en marcha)
  perfil_escritorio.py paquete <carpeta-perfil> <destino> [--fondo]
  perfil_escritorio.py desempaquetar <archivo.irokai> <destino>

Seguridad (los paquetes vienen de otras personas, p. ej. de la Tienda):
  - solo entran archivos de una lista fija, con tamaño máximo; nada de rutas, enlaces ni carpetas;
  - escritorio.json: solo claves compartibles del esquema (Esquema.js), sin nada con pinta de orden, ruta, URL o secreto;
  - irokai.conf: solo las claves de aspecto conocidas, con valores simples;
  - las imágenes se comprueban por su cabecera (JPEG/PNG/WebP).
"""
import io, json, os, re, shutil, sys, tarfile
from pathlib import Path

AQUI = Path(__file__).resolve().parent
ESQUEMA = AQUI.parent / "shell" / "nucleo" / "Esquema.js"
PELIGROSO = re.compile(r"(command|cmd|exec|script|path|ruta|dir|carpeta|file|archivo|url|uri|token|password|clave|secret|key)$", re.I)
CONF_PERMITIDAS = {"ESTETICA_AUTO", "PALETA_POR_FONDO", "ANIMACIONES", "RENDIMIENTO", "SONIDOS", "SONIDOS_NIVEL", "TERMINAL_LEGIBLE",
                   "COLORES_INTENSIDAD", "COLORES_ACENTO", "REDUCIR_ANIM", "SPOTIFY_COLORES"}
ARCHIVOS = {  # nombre: tamaño máximo en bytes
    "escritorio.json": 256 * 1024, "ficha.json": 16 * 1024, "estilo": 200, "irokai.conf": 8 * 1024,
    "colores-fijos": 8 * 1024, "modo-color": 16, "vista.jpg": 2 * 1024 * 1024, "fondo.jpg": 25 * 1024 * 1024, "fondo.png": 25 * 1024 * 1024,
    "fondo.webp": 25 * 1024 * 1024,
}
MAX_TOTAL = 40 * 1024 * 1024


def esquema():
    """{clave: compartible} leído de Esquema.js (sin node: cada entrada es una línea `{ k: "…", … }`)."""
    claves = {}
    for linea in ESQUEMA.read_text(encoding="utf-8").splitlines():
        m = re.match(r'\s*\{\s*k:\s*"([a-zA-Z0-9]+)"', linea)
        if m:
            claves[m.group(1)] = "comp: false" not in linea
    return claves


def limpio(v, prof=0):
    """Un valor de un preset: sin cadenas enormes, anidado poco, listas cortas."""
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


# opciones de widgets que suelen ser personales: el nombre del saludo, el pie de la polaroid, la cuenta atrás («Cumple de
# mamá», su fecha) y la ciudad del segundo reloj. Al compartir se quitan (cada uno vuelve al valor de serie)
WIDGET_PRIVADO = {"nombre", "pie", "titulo", "fecha", "ciudadExtra", "zonaExtra"}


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
                out[k] = [{a: b for a, b in w.items() if a not in WIDGET_PRIVADO} if isinstance(w, dict) else w for w in out[k]]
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
    for k, c in comp.items():   # lo compartible que no viene vuelve al de fábrica (se borra: el escritorio pone el suyo)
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
    # vista.jpg NO: es una captura de la pantalla al guardar y puede llevar lo que tenías abierto (privacidad al compartir)
    for f in ("estilo", "colores-fijos", "modo-color"):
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
        # de una en una y como mucho 50 entradas: con getmembers() un paquete de 300.000 archivos vacíos (1,3 MB) tardaba
        # 4 s y comía memoria antes de mirar nada (auditoría de robustez, 05/12/2026). Un perfil trae menos de 12.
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
            if nombre == "modo-color" and datos.strip() not in (b"claro", b"oscuro"):   # claro u oscuro, nada más
                continue
            (destino / nombre).write_bytes(datos)
    if not (destino / "escritorio.json").is_file() and not (destino / "estilo").is_file():
        raise SystemExit("el paquete no trae ningún escritorio")
    for f in ("fondo.jpg", "fondo.png", "fondo.webp"):   # el fondo del paquete: el perfil lo pone al aplicarse
        if (destino / f).is_file():
            (destino / "fondo").write_text(f"fijo-local {f}\n", encoding="utf-8")   # relativo: la carpeta se mueve al importar
            break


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
        else:
            raise SystemExit(__doc__)
    except (OSError, tarfile.TarError, ValueError) as e:
        raise SystemExit(f"error: {e}")
