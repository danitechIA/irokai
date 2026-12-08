#!/usr/bin/env python3
"""Visualizadores de música del escritorio (barras, ondas y esfera), sin abrir el editor de Noctalia.
Edita los widgets en ~/.local/state/noctalia/settings.toml (siempre de forma atómica: Noctalia lo vigila).
Cada tipo se busca por su «type», así que respeta los que el usuario haya movido con Super+Shift+E (solo
cambia lo que se pide; la posición y el tamaño se conservan salvo que se pidan).

Uso: visualizadores.py <settings.toml> estado                    → JSON con lo que hay
     visualizadores.py <settings.toml> barras <estilo> [sitio] [invertir|normal]
                       estilos: espejo clasicas finas gruesas · sitios: abajo arriba izquierda derecha centro
     visualizadores.py <settings.toml> barras-sitio <sitio>     mueve las que haya, con su estilo
     visualizadores.py <settings.toml> barras-invertir [si|no]  les da la vuelta (sin nada: cambia)
     visualizadores.py <settings.toml> ondas <modo> [sitio]      modos: MODOS_ONDAS
     visualizadores.py <settings.toml> esfera <tamaño> [sitio]   tamaños: TAMANOS
     visualizadores.py <settings.toml> esfera-ajuste <clave> <valor>   claves: AJUSTES_ESFERA
     visualizadores.py <settings.toml> color barras <color>   colores: COLORES (de la paleta del fondo)
     visualizadores.py <settings.toml> quitar barras|ondas|esfera|todo
     Opciones (env): SALIDA=HDMI-A-1  ANCHO=1920  ALTO=1080 (la pantalla donde van)"""
import json, math, os, re, sys
from widgets_iniciales import orden_escritorio

import os as _os, sys as _sys; _sys.path.insert(0, _os.path.dirname(_os.path.abspath(__file__)))
from escritura import escribir as escribir_atomico
TIPOS = {"barras": "audio_visualizer", "ondas": "fancy_audio_visualizer", "esfera": "tausif/ncs-visualizer:orb"}
PLUGIN_ESFERA = "tausif/ncs-visualizer"
# estilo → (bandas, espejo, giro): las barras de Noctalia solo admiten bandas, espejo y fondo; el giro es del widget
BARRAS = {
    "espejo":    (32, True, 0),     # simétricas: graves en el centro (como el panel de Medios)
    "clasicas":  (32, False, 0),    # de graves a agudos, de lado a lado
    "finas":     (64, True, 0),
    "gruesas":   (20, True, 0),
    "verticales": (32, True, 90),   # una columna en el lado izquierdo
}
MODOS_ONDAS = ["wave", "rings", "bars", "bars_rings", "wave_rings"]
TAMANOS = {"pequena": 220, "mediana": 300, "grande": 420}
# ajuste → (clave del plugin, valores permitidos)
AJUSTES_ESFERA = {
    "densidad":   ("dot_density", {"ligera": "160", "media": "240", "original": "322"}),
    "movimiento": ("motion_model", {"original": "original", "aurora": "aurora"}),
    "color":      ("theme_role", {"primario": "primary", "secundario": "secondary", "terciario": "tertiary"}),
    "fps":        ("fps", {"30": "30", "60": "60"}),
}
# color de barras y ondas (color_1 → color_2: degradado; Noctalia admite un rol de la paleta o un hex).
# «serie» = sin color_1/color_2: el de Noctalia. Mismo vocabulario que Apariencia → Colores.
COLORES = {
    "serie": None,
    "primario": ("primary", "primary"), "secundario": ("secondary", "secondary"), "terciario": ("tertiary", "tertiary"),
    "primario-secundario": ("primary", "secondary"), "secundario-terciario": ("secondary", "tertiary"),
    "primario-terciario": ("primary", "tertiary"),
}
CLAVES_COLOR = ("color_1", "color_2")
# por defecto, ligeros: 30 FPS y se apaga en silencio
ESFERA_BASE = {"fps": '"30"', "hide_when_idle": "true", "idle_seconds": "4", "glow_mode": '"theme"', "glow_theme_role": '"tertiary"'}


def leer(p):
    return open(p, encoding="utf-8").read()


def escribir(p, s):
    escribir_atomico(p, s)   # atómico (share/escritura.py)


def bloques(s):
    """→ {id: (inicio, fin, tipo)} de cada [desktop_widgets.widget."id"] (con su .settings dentro)."""
    cab = list(re.finditer(r'(?m)^[ \t]*\[desktop_widgets\.widget\."([^"]+)"\][ \t]*\n', s))
    res = {}
    for i, m in enumerate(cab):
        fin = len(s)
        for n in cab[i + 1:]:
            fin = n.start(); break
        else:
            top = re.search(r"(?m)^\[", s[m.end():])   # siguiente sección de primer nivel
            if top: fin = m.end() + top.start()
        t = re.search(r'(?m)^\s*type = "([^"]+)"', s[m.start():fin])
        res[m.group(1)] = (m.start(), fin, t.group(1) if t else "")
    return res


def buscar(s, tipo):
    return next(((i, b) for i, b in bloques(s).items() if b[2] == tipo), (None, None))


def dims():
    return os.environ.get("SALIDA", "HDMI-A-1"), float(os.environ.get("ANCHO", 1920)), float(os.environ.get("ALTO", 1080))


def num(previo, k, d):
    m = re.search(rf"(?m)^\s*{k} = (-?[\d.]+)", previo)
    return float(m.group(1)) if m else d


LADOS = ("abajo", "arriba", "izquierda", "derecha")
SITIOS_BARRAS = LADOS + ("centro",)
GIRO_LADO = {"abajo": 0, "arriba": 180, "izquierda": 90, "derecha": 270}   # giro que deja los graves a la izquierda vistos desde dentro


def giro_previo(previo):
    """Noctalia guarda «rotation» en radianes; aquí se trabaja en grados enteros (0, 90, 180, 270)."""
    return round(math.degrees(num(previo, "rotation", 0)), 2) % 360


def caja_barras(lado, ancho, alto):
    """Barras pegadas a un borde: casi todo el largo del borde y ~media pantalla de caja (en espejo se ve la mitad)."""
    return (ancho if lado in ("abajo", "arriba") else alto) - 32, round(alto * 0.474)


def centro_lado(lado, ancho, alto):
    """Las barras de Noctalia crecen hacia los dos lados desde la línea central de su caja: con la caja centrada
    en el borde solo se ve la mitad de dentro, como si nacieran del borde."""
    d = 0.0
    return {"abajo": (ancho / 2, alto - d), "arriba": (ancho / 2, d), "izquierda": (d, alto / 2), "derecha": (ancho - d, alto / 2)}[lado]


def estilo_barras(previo):
    if giro_previo(previo) in (90, 270) and not sitio_barras(previo, *dims()[1:])[0]:
        return "verticales"
    n = int(num(previo, "bands", 32))
    return "clasicas" if re.search(r"(?m)^\s*mirrored = false", previo) else "finas" if n >= 64 else "gruesas" if n <= 20 else "espejo"


def sitio_barras(previo, ancho, alto):
    """→ (sitio, invertidas) de unas barras ya puestas; (None, False) si el usuario las ha movido a mano."""
    if not previo:
        return None, False
    g, cx, cy = giro_previo(previo), num(previo, "cx", -1), num(previo, "cy", -1)
    cerca = lambda a, b: abs(a[0] - b[0]) < 2 and abs(a[1] - b[1]) < 2
    for lado in LADOS:
        if g in (GIRO_LADO[lado], (GIRO_LADO[lado] + 180) % 360) and cerca((cx, cy), centro_lado(lado, ancho, alto)):
            return lado, g != GIRO_LADO[lado]
    if cerca((cx, cy), (ancho / 2, alto / 2)) and g in (0, 180):
        return "centro", g == 180
    return None, False


def poner_barras(s, estilo, donde=None, invertir=None):
    """Barras pegadas a un borde (abajo, arriba, izquierda, derecha), centradas y grandes, o en el centro.
    «invertir» las gira 180°: en las clásicas pasa los agudos al otro lado (las de espejo son simétricas). Sin sitio: se quedan donde estaban, también si se movieron a mano."""
    if estilo == "verticales":   # compatibilidad: espejo en el lado izquierdo
        estilo, donde = "espejo", donde or "izquierda"
    bandas, espejo, _ = BARRAS[estilo]
    ajustes = {"background": "false", "mirrored": str(espejo).lower(), "bands": bandas}
    _, ancho, alto = dims()
    _, b = buscar(s, TIPOS["barras"])
    previo = s[b[0]:b[1]] if b else ""
    actual, inv_actual = sitio_barras(previo, ancho, alto)
    inv = inv_actual if invertir is None else invertir
    if not donde and b and actual is None:   # movidas a mano: mismo sitio y giro
        return poner(s, "barras", ajustes, giro=(giro_previo(previo) + 180) % 360 if invertir is not None and invertir != inv_actual else None)
    explicito = bool(donde)
    donde = donde or actual or "abajo"
    if donde == "centro":
        return poner(s, "barras", ajustes, caja=(1020, 150), giro=180 if inv else 0, pos=(ancho / 2, alto / 2))
    bw, bh = (num(previo, "box_width", 0), num(previo, "box_height", 0)) if (not explicito and actual == donde) else (0, 0)
    if not bw or not bh:
        bw, bh = caja_barras(donde, ancho, alto)
    g = (GIRO_LADO[donde] + (180 if inv else 0)) % 360
    return poner(s, "barras", ajustes, caja=(bw, bh), giro=g, pos=centro_lado(donde, ancho, alto))


def sitio(nombre, ancho, alto, caja_w, caja_h, giro=0):
    """Centro (cx, cy) del widget según el sitio. Abajo: encima del dock."""
    h = caja_w if giro in (90, 270) else caja_h      # alto que ocupa en pantalla
    return {
        "abajo":  (ancho / 2, alto - 120 - h / 2),
        "centro": (ancho / 2, alto / 2),
        "arriba": (ancho / 2, 60 + h / 2),
        "izquierda": (40 + h / 2, alto / 2),
    }[nombre]


def bloque(wid, tipo, salida, ancho, alto, cx, cy, bw, bh, giro, ajustes):
    t = (f'    [desktop_widgets.widget."{wid}"]\n    box_height = {bh:.1f}\n    box_width = {bw:.1f}\n'
         f'    cx = {cx:.1f}\n    cy = {cy:.1f}\n    output = "{salida}"\n    placement_height = {alto:.1f}\n'
         f'    placement_width = {ancho:.1f}\n    rotation = {math.radians(giro):.6f}\n    type = "{tipo}"\n\n')
    if ajustes:
        t += f'        [desktop_widgets.widget."{wid}".settings]\n' + "".join(f"        {k} = {v}\n" for k, v in ajustes.items()) + "\n"
    return t


def poner(s, clase, ajustes, caja=None, donde=None, giro=None, pos=None):
    """Pone o actualiza el widget de esa clase. Conserva posición/tamaño si ya estaba y no se piden."""
    tipo = TIPOS[clase]
    salida, ancho, alto = dims()
    wid, b = buscar(s, tipo)
    previo = s[b[0]:b[1]] if b else ""
    for k in (CLAVES_COLOR if clase == "barras" else ()):   # el color elegido se conserva al cambiar estilo o sitio
        m = re.search(rf'(?m)^\s*{k} = ("[^"\n]*")', previo)
        if m and k not in ajustes: ajustes = dict(ajustes, **{k: m.group(1)})
    bw, bh = caja or (num(previo, "box_width", 0) or None, num(previo, "box_height", 0) or None)
    if not bw:
        bw, bh = {"barras": caja_barras("abajo", ancho, alto), "ondas": (420, 420), "esfera": (300, 300)}[clase]
    g = giro if giro is not None else giro_previo(previo)
    if pos:
        cx, cy = pos
    elif donde:
        cx, cy = sitio(donde, ancho, alto, bw, bh, g)
    elif b:
        cx, cy = num(previo, "cx", ancho / 2), num(previo, "cy", alto / 2)
    else:
        cx, cy = sitio({"barras": "abajo", "ondas": "centro", "esfera": "centro"}[clase], ancho, alto, bw, bh, g)
    if b:
        salida = re.search(r'(?m)^\s*output = "([^"]+)"', previo).group(1) if re.search(r'(?m)^\s*output = "', previo) else salida
    wid = wid or f"irk-{clase}@{salida}"
    nuevo = bloque(wid, tipo, salida, ancho, alto, cx, cy, bw, bh, g, ajustes)
    if b:
        s = s[:b[0]] + nuevo + s[b[1]:]
    else:
        m = re.search(r"(?m)^[ \t]*\[desktop_widgets\.widget\.", s)
        s = s[:m.start()] + nuevo + s[m.start():] if m else s.rstrip("\n") + "\n\n" + nuevo
        s = orden_escritorio(s, [wid], delante=True)   # la de [desktop_widgets], no la de la pantalla de bloqueo
    return s


def quitar(s, clase):
    for c in (TIPOS if clase == "todo" else [clase]):
        wid, b = buscar(s, TIPOS[c])
        if b:
            s = s[:b[0]] + s[b[1]:]
            s = re.sub(rf'"{re.escape(wid)}",\s*', "", s); s = re.sub(rf',?\s*"{re.escape(wid)}"', "", s)
    return s


def ajustes_plugin(s, cambios):
    """Pone claves en [plugin_settings."tausif/ncs-visualizer"] (lo crea con los valores ligeros si no existe)."""
    cab = f'[plugin_settings."{PLUGIN_ESFERA}"]'
    if cab not in s:
        s = s.rstrip("\n") + "\n\n" + cab + "\n" + "".join(f"{k} = {v}\n" for k, v in ESFERA_BASE.items())
    i = s.index(cab) + len(cab) + 1
    top = re.search(r"(?m)^\[", s[i:]); j = i + top.start() if top else len(s)
    sec = s[i:j]
    for k, v in cambios.items():
        if re.search(rf"(?m)^{k} = ", sec): sec = re.sub(rf"(?m)^{k} = .*$", f"{k} = {v}", sec)
        else: sec = sec.rstrip("\n") + f"\n{k} = {v}\n" + ("\n" if top else "")
    return s[:i] + sec + s[j:]


def color_de(sec):
    """→ nombre de COLORES de un widget («serie» sin color; «» si lo puso otro con un valor que no está en la lista)."""
    par = tuple((re.search(rf'(?m)^\s*{k} = "([^"\n]*)"', sec) or [None, None])[1] for k in CLAVES_COLOR)
    if par == (None, None): return "serie"
    return next((n for n, v in COLORES.items() if v == par), "")


def poner_color(s, clase, color):
    # solo las barras: las ondas (fancy_audio_visualizer) no tienen color_1/color_2 («unknown setting» al cargar)
    if clase != "barras" or color not in COLORES: sys.exit(f"colores: {' '.join(COLORES)}")
    _, b = buscar(s, TIPOS[clase])
    if not b: sys.exit(f"No hay {clase} puestas")
    sec = s[b[0]:b[1]]
    sec = re.sub(rf'(?m)^[ \t]*(?:{"|".join(CLAVES_COLOR)}) = .*\n', "", sec)
    if COLORES[color]:
        nuevas = "".join(f'        {k} = "{v}"\n' for k, v in zip(CLAVES_COLOR, COLORES[color]))
        m = re.search(r'(?m)^[ \t]*\[desktop_widgets\.widget\."[^"]+"\.settings\][ \t]*\n', sec)
        if m: sec = sec[:m.end()] + nuevas + sec[m.end():]
        else:
            wid = re.search(r'\[desktop_widgets\.widget\."([^"]+)"\]', sec).group(1)
            sec = sec.rstrip("\n") + f'\n\n        [desktop_widgets.widget."{wid}".settings]\n' + nuevas + "\n"
    return s[:b[0]] + sec + s[b[1]:]


def estado(s):
    import shutil
    r = {"_esfera_disponible": bool(shutil.which("aurora-ncs") or os.path.exists(os.path.expanduser("~/.local/bin/aurora-ncs")))}
    cab = f'[plugin_settings."{PLUGIN_ESFERA}"]'
    if cab in s:   # ajustes de la esfera, traducidos a los nombres del menú
        i = s.index(cab) + len(cab); top = re.search(r"(?m)^\[", s[i:]); sec = s[i: i + top.start() if top else len(s)]
        aj = {}
        for nombre, (clave, valores) in AJUSTES_ESFERA.items():
            m = re.search(rf'(?m)^{clave} = "?([^"\n]+)"?', sec)
            if m: aj[nombre] = next((k for k, v in valores.items() if v == m.group(1)), "")
        r["_esfera_ajustes"] = aj
    for c, t in TIPOS.items():
        wid, b = buscar(s, t)
        if b:
            sec = s[b[0]:b[1]]
            r[c] = {k: v for k, v in re.findall(r"(?m)^\s*(\w+) = (.+)$", sec) if k not in ("output", "placement_width", "placement_height", "type")}
            if c == "barras": r[c]["_color"] = color_de(sec)
            if c == "barras":
                _, ancho, alto = dims()
                lado, inv = sitio_barras(sec, ancho, alto)
                r[c].update({"_sitio": lado or "a mano", "_invertidas": inv, "_estilo": estilo_barras(sec)})
    return r


def main(a):
    p, orden = a[0], a[1]
    s = leer(p)
    if orden == "estado":
        print(json.dumps(estado(s), ensure_ascii=False)); return
    if orden == "barras":
        extra = a[3:]
        if any(x not in SITIOS_BARRAS + ("invertir", "normal") for x in extra): sys.exit(__doc__)
        donde = next((x for x in extra if x in SITIOS_BARRAS), None)
        inv = True if "invertir" in extra else False if "normal" in extra else None
        s = poner_barras(s, a[2], donde, inv)
    elif orden in ("barras-sitio", "barras-invertir"):   # cambian solo el sitio o el sentido, con el estilo que haya
        _, b = buscar(s, TIPOS["barras"])
        if not b: sys.exit("No hay barras puestas")
        previo = s[b[0]:b[1]]
        if orden == "barras-sitio":
            if a[2] not in SITIOS_BARRAS: sys.exit(__doc__)
            s = poner_barras(s, estilo_barras(previo), a[2])
        else:
            actual = sitio_barras(previo, *dims()[1:])[1]
            quiere = {"si": True, "no": False}.get(a[2], not actual) if len(a) > 2 else not actual
            s = poner_barras(s, estilo_barras(previo), None, quiere)
    elif orden == "ondas":
        if a[2] not in MODOS_ONDAS: sys.exit(f"modos: {' '.join(MODOS_ONDAS)}")
        s = poner(s, "ondas", {"visualization_mode": f'"{a[2]}"'}, donde=a[3] if len(a) > 3 else None)
    elif orden == "esfera":
        lado = TAMANOS[a[2]]
        s = ajustes_plugin(s, {})
        s = poner(s, "esfera", {"background": "false"}, caja=(lado, lado), donde=a[3] if len(a) > 3 else None)
    elif orden == "esfera-ajuste":
        clave, valores = AJUSTES_ESFERA[a[2]]
        if a[3] not in valores: sys.exit(f"{a[2]}: {' '.join(valores)}")
        s = ajustes_plugin(s, {clave: f'"{valores[a[3]]}"'})
    elif orden == "color":
        s = poner_color(s, a[2], a[3])
    elif orden == "quitar":
        s = quitar(s, a[2])
    else:
        sys.exit(__doc__)
    escribir(p, s)


if __name__ == "__main__":
    if len(sys.argv) < 3:
        sys.exit(__doc__)
    try:
        main(sys.argv[1:])
    except (KeyError, IndexError):
        sys.exit(__doc__)
