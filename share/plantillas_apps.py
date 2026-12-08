#!/usr/bin/env python3
"""Apps a juego en Irokai 3.0 (sin Noctalia): plantillas de color de la comunidad, renderizadas por Irokai.

Las plantillas NO van en Irokai: se descargan en el equipo del usuario (como hacía Noctalia) desde
github.com/noctalia-dev/community-templates a ~/.local/share/irokai/plantillas-comunidad.

Uso:
  plantillas_apps.py descargar [--forzar]          → baja o refresca las plantillas (cada 14 días)
  plantillas_apps.py aplicar <paleta.json> [<paleta-clara.json>]
                                                   → renderiza las de las apps INSTALADAS (lista de apps_color.py)
  plantillas_apps.py lista                         → qué apps se pintan ahora
Escribe solo si el contenido cambia (no despierta a quien vigila el archivo) y lanza el post_hook de cada
plantilla en segundo plano (recargar el tema de la app)."""
import json
import os
import re
import subprocess
import sys
import tarfile
import tempfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from paleta_formato import normalizar  # noqa: E402
import time
import tomllib
import urllib.request

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from apps_color import AUTO, instalada   # noqa: E402  (la lista revisada a mano de apps seguras)

HOME = os.path.expanduser("~")
DIR = os.path.join(os.environ.get("XDG_DATA_HOME", HOME + "/.local/share"), "irokai", "plantillas-comunidad")
# Versión FIJA de las plantillas de la comunidad (sus «post_hook» ejecutan scripts que vienen dentro): nunca «main», que
# cualquiera con acceso a ese repositorio podría cambiar. Para actualizar: revisar el cambio y poner aquí el commit y la huella
# (sha256sum del .tar.gz de codeload). Fijado el 02/12/2026.
COMMIT = "955dcefc6076c78e686da3b03d68c4da6ea4b956"
HUELLA = "59cee8f8d6e9c70242144483e7178061b5140ee4e61a099a264f30425e706e3d"
URL = "https://codeload.github.com/noctalia-dev/community-templates/tar.gz/" + COMMIT
MARCA = re.compile(r"\{\{\s*colors\.([a-z0-9_]+)\.(default|dark|light)\.(hex_stripped|hex|rgb_csv|red|green|blue|rgba|rgb)\s*(\|[^}]*)?\}\}")
PALETA = re.compile(r"\{\{\s*palettes\.([a-z]+)\.(\d+)\.hex\s*\}\}")


def descargar(forzar=False):
    marca = os.path.join(DIR, ".descargado")
    try:
        al_dia = open(marca).read().strip() == COMMIT
    except OSError:
        al_dia = False
    if al_dia and not forzar:
        return "al día"
    os.makedirs(os.path.dirname(DIR), exist_ok=True)
    with tempfile.TemporaryDirectory(dir=os.path.dirname(DIR)) as tmp:
        tgz = os.path.join(tmp, "p.tgz")
        urllib.request.urlretrieve(URL, tgz)
        import hashlib
        with open(tgz, "rb") as f:
            if hashlib.sha256(f.read()).hexdigest() != HUELLA:
                return "huella distinta: no se cambia nada"     # (descarga alterada o cortada: se quedan las de antes)
        with tarfile.open(tgz) as t:
            t.extractall(tmp, filter="data")        # sin enlaces ni rutas fuera de la carpeta
        raiz = next(os.path.join(tmp, d) for d in os.listdir(tmp) if d.startswith("community-templates"))
        viejo = DIR + ".viejo"
        if os.path.exists(DIR):
            os.replace(DIR, viejo)
        os.replace(raiz, DIR)
        subprocess.run(["rm", "-rf", viejo])
    with open(marca, "w") as f:
        f.write(COMMIT + "\n")
    return "descargado"


def rgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


VARIABLE = re.compile(r"\{\{\s*(config_dir|mode)\s*\}\}")


def variables(texto, carpeta, modo):
    """{{ config_dir }} (con o sin espacios) = la carpeta de la PROPIA plantilla (README de community-templates); {{ mode }} = dark|light."""
    return VARIABLE.sub(lambda m: carpeta if m.group(1) == "config_dir" else modo, texto)


def renderizar(texto, pal, clara, modo, carpeta=""):
    def color(m):
        clave, variante, forma = m.group(1), m.group(2), m.group(3)
        p = clara if (variante == "light" and clara) else pal
        h = p.get(clave) or pal.get(clave) or "#ff00ff"
        if forma == "hex":
            return h
        if forma == "hex_stripped":
            return h.lstrip("#")
        r, g, b = rgb(h)
        if forma == "rgb_csv":
            return f"{r},{g},{b}"
        if forma in ("rgb", "rgba"):
            return f"rgb({r}, {g}, {b})" if forma == "rgb" else f"rgba({r}, {g}, {b}, 1.0)"
        return str({"red": r, "green": g, "blue": b}[forma])

    texto = MARCA.sub(color, texto)
    texto = PALETA.sub(lambda m: pal.get(m.group(1), "#ff00ff"), texto)
    return variables(texto, carpeta, modo)


def ruta(s):
    """Las plantillas (de la comunidad de Noctalia) escriben «$XDG_CONFIG_HOME/…», «~/…» o «$HOME/…»: con sus valores de serie
    si la variable no está (antes quedaba literal y se creaba una carpeta «$XDG_CONFIG_HOME» donde se ejecutase, sin tocar la app).
    Solo rutas absolutas dentro de tu carpeta personal; si no, None."""
    if not isinstance(s, str) or not s.strip():
        return None
    xdg = {"XDG_CONFIG_HOME": os.path.join(HOME, ".config"), "XDG_DATA_HOME": os.path.join(HOME, ".local/share"),
           "XDG_CACHE_HOME": os.path.join(HOME, ".cache"), "XDG_STATE_HOME": os.path.join(HOME, ".local/state"), "HOME": HOME}
    for k, defecto in xdg.items():
        v = os.environ.get(k) or defecto
        s = s.replace("${" + k + "}", v).replace("$" + k, v)
    s = os.path.normpath(os.path.expanduser(s))
    casa = os.path.normpath(HOME)
    if "$" in s or not os.path.isabs(s) or not (s + os.sep).startswith(casa + os.sep):
        return None
    return s


def apps_activas():
    return sorted(a for a, formas in AUTO.items() if instalada(formas) and os.path.isdir(os.path.join(DIR, a)))


def aplicar(paleta, clara=None):
    pal = normalizar(json.load(open(paleta)), "dark")
    cl = normalizar(json.load(open(clara)), "light") if clara and os.path.exists(clara) else None
    if cl:
        cl = cl.get("light", cl)
    modo = "light" if os.path.exists(os.path.join(HOME, ".local/state/irokai/.claro")) else "dark"
    hechas = []
    for app in apps_activas():
        carpeta = os.path.join(DIR, app)
        try:
            conf = tomllib.load(open(os.path.join(carpeta, "template.toml"), "rb"))
        except (OSError, tomllib.TOMLDecodeError):
            continue
        for nombre, t in conf.get("templates", {}).items():
            req = t.get("requires_path")
            if req and not (ruta(req) and os.path.exists(ruta(req))):
                continue
            ent = os.path.join(carpeta, t.get("input_path", ""))
            if not os.path.isfile(ent):
                continue
            salidas = t.get("output_path", [])
            salidas = [salidas] if isinstance(salidas, str) else salidas
            texto = renderizar(open(ent, encoding="utf-8", errors="replace").read(), pal, cl, modo, carpeta)
            cambio = False
            for s in salidas:
                s = ruta(s)
                if not s:
                    continue
                try:
                    if open(s, encoding="utf-8").read() == texto:
                        continue
                except OSError:
                    os.makedirs(os.path.dirname(s), exist_ok=True)
                tmp = s + ".irokai-tmp"
                with open(tmp, "w", encoding="utf-8") as f:
                    f.write(texto)
                os.replace(tmp, s)
                cambio = True
            gancho = t.get("post_hook")
            gancho = variables(gancho, carpeta, modo) if isinstance(gancho, str) and "'" not in carpeta else None
            if cambio and gancho:
                subprocess.Popen(["sh", "-c", gancho], cwd=carpeta, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)
            if cambio:
                hechas.append(app)
    return hechas


if __name__ == "__main__":
    orden = sys.argv[1] if len(sys.argv) > 1 else ""
    if orden == "descargar":
        print(descargar("--forzar" in sys.argv))
    elif orden == "aplicar" and len(sys.argv) > 2:
        print(" ".join(aplicar(sys.argv[2], sys.argv[3] if len(sys.argv) > 3 else None)))
    elif orden == "lista":
        print("\n".join(apps_activas()))
    else:
        print(__doc__)
        sys.exit(1)
