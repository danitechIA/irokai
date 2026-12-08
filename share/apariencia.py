#!/usr/bin/env python3
"""Apariencia de Irokai: un catálogo de opciones de aspecto (interfaz, barra, dock, avisos, bloqueo, widgets…)
que el Centro (pestaña «Apariencia») dibuja solo. Añadir una opción = añadir una línea a OPCIONES.

Las opciones de Noctalia se escriben en ~/.local/state/noctalia/settings.toml, la capa que manda (la misma que usan
sus Ajustes), siempre de forma atómica (Noctalia vigila el archivo). Los valores actuales se leen de
«noctalia config export full» (lo que de verdad está en uso, con los valores por defecto incluidos).

Uso: apariencia.py <settings.toml> catalogo            → JSON: zonas, opciones, valor actual y presets (para el Centro)
     apariencia.py <settings.toml> set <id> <valor>     → cambia una opción (solo valores del catálogo)
     apariencia.py <settings.toml> preset <nombre>      → aplica un preset completo
     apariencia.py <settings.toml> poner <sección.clave> <valor> [...]   → claves sueltas (las usa bin/irokai)
     apariencia.py <settings.toml> leer <sección.clave> [...]   → valores en uso (config.toml + settings.toml), uno por línea
     apariencia.py <settings.toml> restablecer [zona]   → quita lo que puso Irokai: vuelven los valores de serie
     apariencia.py <settings.toml> deshacer             → vuelve a como estaba antes del último set/preset/restablecer
     Para pruebas: ACTUALES=<archivo.json> evita llamar a Noctalia."""
import json, os, re, subprocess, sys

# zona → (título, kanji, tono de la paleta)
import os as _os, sys as _sys; _sys.path.insert(0, _os.path.dirname(_os.path.abspath(__file__)))
from escritura import escribir as escribir_atomico
import visualizadores as vis
ZONAS = {
    "colores":   ("Colores", "色", "primary"),
    "paneles":   ("Paneles de Irokai", "板", "primary"),
    "interfaz":  ("Interfaz", "界", "primary"),
    "barra":     ("Barra", "棒", "secondary"),
    "dock":      ("Dock", "港", "tertiary"),
    "avisos":    ("Avisos y volumen", "報", "primary"),
    "bloqueo":   ("Pantalla de bloqueo", "鍵", "secondary"),
    "widgets":   ("Widgets del escritorio", "飾", "tertiary"),
    "fondo":     ("Fondo de pantalla", "絵", "primary"),
}
B = [("true", "Sí"), ("false", "No")]
POS4 = [("top", "Arriba"), ("bottom", "Abajo"), ("left", "Izquierda"), ("right", "Derecha")]
OPAC = [("1.0", "Opaca"), ("0.85", "Casi opaca"), ("0.6", "Translúcida"), ("0.3", "Muy translúcida"), ("0.0", "Invisible")]
ESQ = [("top_right", "Arriba a la derecha"), ("top_left", "Arriba a la izquierda"), ("top_center", "Arriba en el centro"),
       ("bottom_right", "Abajo a la derecha"), ("bottom_left", "Abajo a la izquierda"), ("bottom_center", "Abajo en el centro")]
# id, zona, texto, explicación, opciones [(valor, etiqueta)], destino «sección.clave» de Noctalia, coste («gpu» si sube el consumo)
# Colores: todo lo que tiene color, en un solo sitio y con las mismas palabras. «Primario/Secundario/Terciario» son
# los tres colores que Irokai saca del fondo (o de la estética, si es fija).
UNO = [("primary", "Primario"), ("secondary", "Secundario"), ("tertiary", "Terciario")]
DEGRADADOS = [("primario-secundario", "Degradado primario → secundario"), ("secundario-terciario", "Degradado secundario → terciario"),
              ("primario-terciario", "Degradado primario → terciario")]
VIS = [("serie", "El de Noctalia"), ("primario", "Primario"), ("secundario", "Secundario"), ("terciario", "Terciario")] + DEGRADADOS
OPCIONES = [
    # c-principal lo aplica bin/irokai (ajuste COLORES_ACENTO: rehace la paleta); aquí solo se describe y se lee
    ("c-principal", "colores", "Color principal", "Bordes de ventanas, botones y barra", UNO, "irokai:ajuste:COLORES_ACENTO", ""),
    ("p-color", "colores", "Paneles de Irokai", "Centro, selector de fondos, Hoy…", [("variado", "Los tres (variado)")] + UNO, "irokai:COLOR", ""),
    ("w-acento", "colores", "Widgets de Irokai", "Reloj, tiempo, sistema y música", UNO, "irokai:wset:acento", ""),
    ("c-barras", "colores", "Barras de música", "Las que bailan con Spotify y el resto", VIS, "irokai:vis:barras", ""),
    ("c-esfera", "colores", "Esfera de música", None, [("primario", "Primario"), ("secundario", "Secundario"), ("terciario", "Terciario")], "irokai:esfera", ""),
    # paneles propios (Centro, fondos, Hoy…): ~/.config/irokai/apariencia.conf, que leen con comun.luau (M.ap)
    ("p-tarjetas", "paneles", "Estilo de las tarjetas", None, [("relleno", "Con relleno"), ("borde", "Solo borde"), ("plano", "Planas")], "irokai:TARJETAS", ""),
    ("p-densidad", "paneles", "Espaciado", None, [("compacta", "Compacto"), ("normal", "Normal"), ("amplia", "Amplio")], "irokai:DENSIDAD", ""),
    ("p-texto", "paneles", "Tamaño del texto", None, [("pequeno", "Pequeño"), ("normal", "Normal"), ("grande", "Grande")], "irokai:TEXTO", ""),
    ("p-kanji", "paneles", "Kanji en los títulos", None, B, "irokai:KANJI", ""),
    ("tamano", "interfaz", "Tamaño de la interfaz", "Barra, paneles y menús", [("1.0", "Normal"), ("1.1", "Algo más grande"), ("1.2", "Grande"), ("1.35", "Muy grande")], "accessibility.ui_scale", ""),
    ("contraste", "interfaz", "Alto contraste", "Textos y bordes más marcados", B, "accessibility.high_contrast", ""),
    ("esquinas", "interfaz", "Esquinas", "Redondeo de paneles y botones", [("0.0", "Rectas"), ("0.5", "Poco redondeadas"), ("1.0", "Redondeadas"), ("1.5", "Muy redondeadas")], "shell.corner_radius_scale", ""),
    ("bordes", "interfaz", "Bordes en tarjetas", None, B, "shell.card_borders", ""),
    ("sombras", "interfaz", "Sombras en menús", None, B, "shell.popup_shadows", "gpu"),
    ("modo", "interfaz", "Tema", None, [("dark", "Oscuro"), ("light", "Claro")], "theme.mode", ""),
    ("negro", "interfaz", "Negro puro (oscuro)", "Mejor en pantallas OLED", B, "theme.pure_black_dark", ""),
    # esquemas comprobados con «noctalia theme <img> --scheme X» (config validate no revisa este valor)
    ("esquema", "interfaz", "Colores sacados del fondo", "Cómo se interpreta la paleta", [("vibrant", "Vivos"), ("m3-tonal-spot", "Suaves"), ("m3-content", "Fieles al fondo"), ("m3-fruit-salad", "Muy variados"), ("m3-rainbow", "Arcoíris"), ("m3-monochrome", "Monocromo")], "theme.wallpaper_scheme", ""),
    ("b-pos", "barra", "Posición", None, POS4, "bar.default.position", ""),
    ("b-ocultar", "barra", "Ocultar sola", "Aparece al acercar el ratón", B, "bar.default.auto_hide", ""),
    ("b-opac", "barra", "Fondo", None, OPAC, "bar.default.background_opacity", ""),
    ("b-capsulas", "barra", "Cápsulas", "Cada grupo en su píldora", B, "bar.default.capsule", ""),
    ("b-grosor", "barra", "Grosor", None, [("28", "Fina"), ("34", "Normal"), ("40", "Gruesa")], "bar.default.thickness", ""),
    ("b-desenfoque", "barra", "Desenfoque detrás", None, B, "bar.default.compositor_blur", "gpu"),
    ("b-sombra", "barra", "Sombra", None, B, "bar.default.shadow", "gpu"),
    ("d-ver", "dock", "Mostrar el dock", None, B, "dock.enabled", ""),
    ("d-pos", "dock", "Posición", None, [("bottom", "Abajo"), ("left", "Izquierda"), ("right", "Derecha")], "dock.position", ""),
    ("d-ocultar", "dock", "Ocultar solo", "Aparece al acercar el ratón", B, "dock.auto_hide", ""),
    ("d-iconos", "dock", "Tamaño de los iconos", None, [("36", "Pequeños"), ("48", "Normales"), ("60", "Grandes")], "dock.icon_size", ""),
    ("d-lupa", "dock", "Efecto lupa", "Los iconos crecen al pasar el ratón", B, "dock.magnification", ""),
    ("d-fondo", "dock", "Fondo", None, OPAC, "dock.background_opacity", ""),
    ("d-puntos", "dock", "Puntos de apps abiertas", None, B, "dock.show_dots", ""),
    ("n-pos", "avisos", "Posición de las notificaciones", None, ESQ, "notification.position", ""),
    ("n-ancho", "avisos", "Ancho de las notificaciones", None, [("300", "Estrecho"), ("360", "Normal"), ("440", "Ancho")], "notification.width", ""),
    ("n-opac", "avisos", "Fondo de las notificaciones", None, OPAC[:4], "notification.background_opacity", ""),
    ("o-pos", "avisos", "Posición del volumen y el brillo", None, ESQ, "osd.position", ""),
    ("l-desenfoque", "bloqueo", "Escritorio desenfocado detrás", None, B, "lockscreen.blurred_desktop", "gpu"),
    ("l-tinte", "bloqueo", "Oscurecido", None, [("0.15", "Poco"), ("0.35", "Normal"), ("0.6", "Mucho")], "lockscreen.tint_intensity", ""),
    # widgets de Irokai: su tarjeta la dibuja Noctalia con los ajustes de cada widget (ver poner_widgets)
    ("w-estilo", "widgets", "Estilo de los widgets de Irokai", "Reloj, tiempo, sistema y música", [("tarjeta", "Tarjeta"), ("cristal", "Cristal"), ("minimo", "Sin fondo")], "irokai:widgets", ""),
    # ajustes propios de cada widget (plugin.toml), puestos a la vez en los cuatro; cada uno se puede cambiar luego en su engranaje
    ("w-diseno", "widgets", "Diseño de los widgets", "El reloj tiene además «Minimal» en su engranaje", [("moderno", "Moderno"), ("clasico", "Clásico")], "irokai:wset:diseno", ""),
]
OPCIONES += [
    # valores comprobados con «noctalia config validate» (5.4); la transición es una lista: «a+b» → [ "a", "b" ]
    ("f-encuadre", "fondo", "Encuadre", "Cómo se adapta la imagen a la pantalla",
     [("crop", "Rellenar (recorta)"), ("fit", "Entera (con bandas)"), ("center", "Centrada"), ("stretch", "Estirada")], "wallpaper.fill_mode", ""),
    ("f-transicion", "fondo", "Transición al cambiar", None,
     [("fade+disc", "Fundido y círculo"), ("fade", "Fundido"), ("disc", "Círculo"), ("wipe", "Barrido"), ("honeycomb", "Panal"), ("pixel", "Píxeles")],
     "wallpaper.transition", "gpu"),
    ("f-duracion", "fondo", "Duración de la transición", None, [("300", "Rápida"), ("600", "Normal"), ("1200", "Lenta")], "wallpaper.transition_duration", ""),
]
# Estilos de barra completos: varias claves de [bar.default] a la vez (valores validados con «noctalia config validate»)
_R = lambda r: {f"radius_{e}": str(r) for e in ("top_left", "top_right", "bottom_left", "bottom_right")}
BARRAS = {
    "flotante": dict(margin_edge="6", margin_ends="10", background_opacity="1.0", capsule="true", concave_edge_corners="false", border_width="0.0", **_R(14)),
    "pegada":   dict(margin_edge="0", margin_ends="0", background_opacity="1.0", capsule="true", concave_edge_corners="true", border_width="0.0", **_R(0)),
    "minimal":  dict(margin_edge="4", margin_ends="10", background_opacity="0.0", capsule="true", concave_edge_corners="false", border_width="0.0", **_R(14)),
    "isla":     dict(margin_edge="8", margin_ends="320", background_opacity="0.92", capsule="false", concave_edge_corners="false", border_width="1.0", **_R(20)),
}
OPCIONES.insert(next(i for i, o in enumerate(OPCIONES) if o[1] == "barra"),
    ("b-estilo", "barra", "Estilo de la barra", "Cambia varias cosas a la vez",
     [("flotante", "Flotante"), ("pegada", "Pegada al borde"), ("minimal", "Minimal (sin fondo)"), ("isla", "Isla centrada")], "irokai:barra", ""))
WSET_DEFECTO = {"diseno": "moderno", "acento": "primary"}
PRESETS = {
    "irokai":  ("Irokai (de serie)", None),   # = restablecer todo
    "minimal": ("Minimal", {"esquinas": "0.5", "bordes": "false", "sombras": "false", "b-opac": "0.0", "b-capsulas": "true", "b-grosor": "28",
                            "d-fondo": "0.0", "d-lupa": "false", "w-estilo": "minimo"}),
    "cristal": ("Cristal", {"esquinas": "1.5", "b-opac": "0.3", "b-desenfoque": "true", "d-fondo": "0.3", "n-opac": "0.6", "w-estilo": "cristal"}),
    "grande":  ("Grande y claro", {"tamano": "1.35", "contraste": "true", "b-grosor": "40", "d-iconos": "60", "n-ancho": "440", "w-estilo": "tarjeta"}),
    "ligero":  ("Ligero (menos gráfica)", {"sombras": "false", "b-desenfoque": "false", "b-sombra": "false", "l-desenfoque": "false", "d-lupa": "false"}),
}
# Lo que Irokai trae distinto de Noctalia: «restablecer» vuelve a esto, no al valor de Noctalia (dock apagado)
DEFECTO_NOCTALIA = {"dock.enabled": "true"}
CONF_IROKAI = os.path.expanduser("~/.config/irokai/apariencia.conf")
DEFECTO_IROKAI = {"TARJETAS": "relleno", "DENSIDAD": "normal", "TEXTO": "normal", "COLOR": "variado", "KANJI": "true"}


def leer_conf():
    d = dict(DEFECTO_IROKAI)
    try:
        for l in open(CONF_IROKAI, encoding="utf-8"):
            m = re.match(r"^([A-Z_]+)=(\S+)\s*$", l)
            if m and m.group(1) in d: d[m.group(1)] = m.group(2)
    except OSError:
        pass
    return d


def guardar_conf(d):
    os.makedirs(os.path.dirname(CONF_IROKAI), exist_ok=True)
    escribir(CONF_IROKAI, "# Aspecto de los paneles de Irokai (lo cambia el Centro → Apariencia)\n" +
             "".join(f"{k}={v}\n" for k, v in d.items() if v != DEFECTO_IROKAI[k]))


WIDGETS_ESTILO = {   # ajustes de cada widget de Irokai según el estilo (los de serie = sin ajustes)
    "tarjeta": {},
    "cristal": {"background_opacity": "0.35"},
    "minimo":  {"background": "false"},
}
OPC = {o[0]: o for o in OPCIONES}


def escribir(p, s):
    escribir_atomico(p, s)   # atómico (share/escritura.py)


LISTAS = {"wallpaper.transition"}   # claves que Noctalia quiere como lista: «fade+disc» → [ "fade", "disc" ]


def toml_de(destino, valor):
    if destino in LISTAS and re.fullmatch(r"[a-z]+(\+[a-z]+)*", valor):
        return "[ " + ", ".join(f'"{x}"' for x in valor.split("+")) + " ]"
    return literal(valor)


def literal(valor):
    if valor in ("true", "false") or re.fullmatch(r"-?\d+(\.\d+)?", valor):
        return valor
    return '"' + valor + '"'


def cabecera(s, seccion):
    # «widget."id"» también encuentra «widget.id»: Noctalia escribe sin comillas los ids que no las necesitan
    pat = re.escape(seccion).replace('"', '"?')
    return re.search(rf"(?m)^([ \t]*)\[{pat}\][ \t]*\n", s)


def poner_clave(s, seccion, clave, valor):
    """Pone «clave = valor» en [seccion] (crea la clave o la sección si faltan)."""
    m = cabecera(s, seccion)
    if not m:
        return s.rstrip("\n") + f"\n\n[{seccion}]\n{clave} = {valor}\n"
    sangria, ini = m.group(1), m.end()
    sig = re.search(r"(?m)^[ \t]*\[", s[ini:])
    fin = ini + sig.start() if sig else len(s)
    cuerpo = s[ini:fin]
    linea = re.compile(rf"(?m)^([ \t]*){re.escape(clave)}[ \t]*=.*$")
    if linea.search(cuerpo):
        cuerpo = linea.sub(lambda x: f"{x.group(1)}{clave} = {valor}", cuerpo, count=1)
    else:
        cuerpo = f"{sangria}{clave} = {valor}\n" + cuerpo
    return s[:ini] + cuerpo + s[fin:]


def leer_clave(s, seccion, clave):
    """→ el valor tal cual está escrito («0.0», «"left"»…) o None si la clave no está."""
    m = cabecera(s, seccion)
    if not m:
        return None
    ini = m.end(); sig = re.search(r"(?m)^[ \t]*\[", s[ini:]); fin = ini + sig.start() if sig else len(s)
    x = re.search(rf"(?m)^[ \t]*{re.escape(clave)}[ \t]*=[ \t]*(.*?)[ \t]*$", s[ini:fin])
    return x.group(1) if x else None


# Lo que había antes de que Irokai tocara cada clave: «Restablecer» lo devuelve tal cual (y no borra lo que el usuario
# ya tenía puesto en los Ajustes de Noctalia). None = la clave no estaba.
REGISTRO = os.path.expanduser("~/.config/irokai/apariencia-original.json")


def registro():
    try: return json.load(open(REGISTRO))
    except (OSError, ValueError): return {}


def guardar_registro(r):
    os.makedirs(os.path.dirname(REGISTRO), exist_ok=True)
    escribir(REGISTRO, json.dumps(r, ensure_ascii=False, indent=1))


def quitar_clave(s, seccion, clave):
    m = cabecera(s, seccion)
    if not m:
        return s
    ini = m.end(); sig = re.search(r"(?m)^[ \t]*\[", s[ini:]); fin = ini + sig.start() if sig else len(s)
    cuerpo = re.sub(rf"(?m)^[ \t]*{re.escape(clave)}[ \t]*=.*\n?", "", s[ini:fin])
    if not cuerpo.strip():   # la sección se ha quedado sin nada: se quita también su cabecera
        return (s[:m.start()].rstrip("\n") + "\n" + ("\n" + s[fin:] if s[fin:].strip() else "")) if s[:m.start()].strip() else s[fin:]
    return s[:ini] + cuerpo + s[fin:]


def widgets_irokai(s):
    """→ ids de los widgets del escritorio de Irokai (type «irokai/escritorio:…»)."""
    ids = []
    for m in re.finditer(r'(?m)^[ \t]*\[desktop_widgets\.widget\.(?:"([^"]+)"|([A-Za-z0-9_-]+))\][ \t]*\n', s):
        sig = re.search(r'(?m)^[ \t]*\[desktop_widgets\.widget\.[^.\]]+\][ \t]*\n', s[m.end():])
        bloque = s[m.end(): m.end() + sig.start() if sig else len(s)]
        if re.search(r'(?m)^\s*type = "irokai/escritorio:', bloque):
            ids.append(m.group(1) or m.group(2))
    return ids


def seccion_ajustes(s, wid):
    """Crea [desktop_widgets.widget."id".settings] justo después del widget si no existe."""
    sec = f'desktop_widgets.widget."{wid}".settings'
    if not cabecera(s, sec):
        m = cabecera(s, f'desktop_widgets.widget."{wid}"')
        sig = re.search(r"(?m)^[ \t]*\[", s[m.end():]); pos = m.end() + sig.start() if sig else len(s)
        s = s[:pos] + f"        [{sec}]\n\n" + s[pos:]
    return s


def poner_wset(s, clave, valor):
    """Un ajuste propio (diseno, acento…) en todos los widgets de Irokai; None = quitarlo (vuelve el de serie)."""
    for wid in widgets_irokai(s):
        sec = f'desktop_widgets.widget."{wid}".settings'
        if valor is None:
            s = quitar_clave(s, sec, clave)
        else:
            s = poner_clave(seccion_ajustes(s, wid), sec, clave, literal(valor))
    return s


def leer_wset(s, clave):
    for wid in widgets_irokai(s):
        v = leer_clave(s, f'desktop_widgets.widget."{wid}".settings', clave)
        return v.strip('"') if v else WSET_DEFECTO[clave]
    return WSET_DEFECTO[clave]


def poner_widgets(s, estilo):
    for wid in widgets_irokai(s):
        sec = f'desktop_widgets.widget."{wid}".settings'
        for k in ("background", "background_opacity"):
            s = quitar_clave(s, sec, k)
        if WIDGETS_ESTILO[estilo]:   # la sección de ajustes va justo después del widget
            s = seccion_ajustes(s, wid)
        for k, v in WIDGETS_ESTILO[estilo].items():
            s = poner_clave(s, sec, k, v)
    return s


def estilo_widgets(s):
    for wid in widgets_irokai(s):
        m = cabecera(s, f'desktop_widgets.widget."{wid}".settings')
        if m:
            sig = re.search(r"(?m)^[ \t]*\[", s[m.end():]); cuerpo = s[m.end(): m.end() + sig.start() if sig else len(s)]
            if re.search(r"(?m)^\s*background = false", cuerpo): return "minimo"
            if re.search(r"(?m)^\s*background_opacity = ", cuerpo): return "cristal"
        return "tarjeta"
    return "tarjeta"


PLUGIN = os.path.join(os.path.dirname(os.path.abspath(__file__)), "noctalia-plugins", "escritorio")
NOMBRES_W = {"reloj": "Reloj", "tiempo": "Clima", "sistema": "Sistema", "musica": "Música"}


def esquema_widgets():
    """→ {tipo: [ajuste…]} leído del plugin.toml, con los textos en español."""
    import tomllib
    m = tomllib.load(open(os.path.join(PLUGIN, "plugin.toml"), "rb"))
    try: tr = json.load(open(os.path.join(PLUGIN, "translations", "es.json"), encoding="utf-8")).get("ajustes", {})
    except Exception: tr = {}
    t = lambda k: tr.get((k or "").split(".", 1)[-1], k or "")
    out = {}
    for w in m.get("desktop_widget", []):
        lista = []
        for a in w.get("setting", []):
            x = {"clave": a["key"], "tipo": a["type"], "texto": t(a.get("label_key")), "ayuda": t(a.get("description_key")), "defecto": a.get("default")}
            if a["type"] == "select": x["opciones"] = [{"v": o["value"], "t": t(o.get("label_key"))} for o in a.get("options", [])]
            if a["type"] == "int": x["min"], x["max"] = a.get("min"), a.get("max")
            lista.append(x)
        out[w["id"]] = lista
    return out


# «Fondo»: la tarjeta que Noctalia pone detrás de cada widget (claves suyas, no del plugin)
FONDO_W = {"clave": "fondo_w", "tipo": "select", "texto": "Fondo", "ayuda": "La tarjeta de detrás del widget", "defecto": "tarjeta",
           "opciones": [{"v": "tarjeta", "t": "Tarjeta"}, {"v": "cristal", "t": "Cristal"}, {"v": "sin", "t": "Sin fondo"}]}


def fondo_de(s, wid):
    sec = f'desktop_widgets.widget."{wid}".settings'
    if (leer_clave(s, sec, "background") or "").strip() == "false": return "sin"
    return "cristal" if leer_clave(s, sec, "background_opacity") else "tarjeta"


def poner_fondo(s, wid, valor):
    sec = f'desktop_widgets.widget."{wid}".settings'
    for k in ("background", "background_opacity"): s = quitar_clave(s, sec, k)
    for k, v in WIDGETS_ESTILO[{"tarjeta": "tarjeta", "cristal": "cristal", "sin": "minimo"}[valor]].items():
        s = poner_clave(seccion_ajustes(s, wid), sec, k, v)
    return s


def tipo_widget(s, wid):
    m = cabecera(s, f'desktop_widgets.widget."{wid}"')
    if not m: return None
    sig = re.search(r"(?m)^[ \t]*\[", s[m.end():]); b = s[m.end(): m.end() + sig.start() if sig else len(s)]
    t = re.search(r'(?m)^\s*type = "irokai/escritorio:([a-z]+)"', b)
    return t.group(1) if t else None


def lista_widgets(s):
    """→ JSON para el Centro: cada widget de Irokai con sus ajustes y el valor actual."""
    esq, out, cuenta = esquema_widgets(), [], {}
    for wid in widgets_irokai(s):
        tipo = tipo_widget(s, wid)
        if tipo not in esq: continue
        cuenta[tipo] = cuenta.get(tipo, 0) + 1
        ajustes = [dict(FONDO_W, valor=fondo_de(s, wid))]
        for a in esq[tipo]:
            v = leer_clave(s, f'desktop_widgets.widget."{wid}".settings', a["clave"])
            v = v.strip('"') if v is not None else a["defecto"]
            if a["tipo"] == "bool": v = str(v).lower() == "true"
            elif a["tipo"] == "int":
                try: v = int(v)
                except (TypeError, ValueError): v = a["defecto"]
            ajustes.append(dict(a, valor=v))
        out.append({"id": wid, "tipo": tipo, "nombre": "Irokai " + NOMBRES_W.get(tipo, tipo.capitalize()), "n": cuenta[tipo], "ajustes": ajustes})
    for w in out:   # «Irokai Reloj 2» solo si hay más de uno
        if cuenta[w["tipo"]] > 1: w["nombre"] += f' {w["n"]}'
    return out


def poner_ajuste_widget(s, wid, clave, valor):
    """Un ajuste de UN widget, validado contra el plugin.toml. valor «defecto» = quitarlo."""
    tipo = tipo_widget(s, wid)
    if clave == "fondo_w":
        if valor == "defecto": valor = "tarjeta"
        if valor not in ("tarjeta", "cristal", "sin"): raise ValueError(f"{valor} no es un fondo")
        return poner_fondo(s, wid, valor)
    a = next((x for x in esquema_widgets().get(tipo, []) if x["clave"] == clave), None)
    if not a: raise ValueError(f"{wid}: {clave} no es un ajuste de ese widget")
    sec = f'desktop_widgets.widget."{wid}".settings'
    if valor == "defecto": return quitar_clave(s, sec, clave)
    if a["tipo"] == "select" and valor not in [o["v"] for o in a["opciones"]]: raise ValueError(f"{valor} no es una opción de {clave}")
    if a["tipo"] == "bool":
        if valor not in ("true", "false"): raise ValueError("Sí/No: true o false")
        lit = valor
    elif a["tipo"] == "int":
        n = int(valor); n = max(a.get("min") if a.get("min") is not None else n, min(a.get("max") if a.get("max") is not None else n, n)); lit = str(n)
    else:
        if re.search(r'["\\\n]', valor) or len(valor) > 80: raise ValueError("Texto no válido")
        lit = f'"{valor}"'
    if a["tipo"] == "select": lit = f'"{valor}"'
    if clave == "diseno" and valor == "dia" and fondo_de(s, wid) == "tarjeta":
        s = poner_fondo(s, wid, "sin")   # «Día» va sin tarjeta (con ella salía un borde y doble sombra)
    return poner_clave(seccion_ajustes(s, wid), sec, clave, lit)


def migrar_widgets(s):
    """2.2.10: «tinta_dia» pasa a «texto» (Color de las letras); los relojes «Día» se quedan sin la tarjeta de Noctalia."""
    for wid in widgets_irokai(s):
        sec = f'desktop_widgets.widget."{wid}".settings'
        v = (leer_clave(s, sec, "tinta_dia") or "").strip('"')
        if v:
            s = quitar_clave(s, sec, "tinta_dia")
            if v == "acento" and not leer_clave(s, sec, "texto"):
                s = poner_clave(seccion_ajustes(s, wid), sec, "texto", '"acento"')
        if (leer_clave(s, sec, "diseno") or "").strip('"') == "dia" and fondo_de(s, wid) == "tarjeta":
            s = poner_fondo(s, wid, "sin")   # «Día» con la tarjeta de Noctalia: borde y doble sombra
    return s


PRESET = False   # los presets cambian lo que haya: sin widgets de Irokai, su estilo se salta sin error


def aplicar(s, oid, valor):
    o = OPC.get(oid)
    if not o or valor not in [v for v, _ in o[4]]:
        raise ValueError(f"{oid}={valor} no es una opción válida")
    if o[5] == "irokai:widgets":
        return poner_widgets(s, valor)
    if o[5].startswith("irokai:ajuste:"):
        raise ValueError("Ese color lo cambia «irokai apariencia set», no este script")
    if o[5].startswith("irokai:vis:"):
        clase = o[5][11:]
        if not vis.buscar(s, vis.TIPOS[clase])[1]:
            raise ValueError(f"No hay {clase} en el escritorio: ponlas en Centro → Escritorio")
        return vis.poner_color(s, clase, valor)
    if o[5] == "irokai:esfera":
        return vis.ajustes_plugin(s, {"theme_role": f'"{vis.AJUSTES_ESFERA["color"][1][valor]}"'})
    if (o[5].startswith("irokai:wset:") or o[5] == "irokai:widgets") and not widgets_irokai(s) and not PRESET:
        raise ValueError("No tienes widgets de Irokai en el escritorio: añádelos con Super+Shift+E")
    if o[5] == "irokai:barra":
        r = registro()
        for clave, v in BARRAS[valor].items():
            ruta = "bar.default." + clave
            if ruta not in r: r[ruta] = leer_clave(s, "bar.default", clave)   # para «Restablecer»
            s = poner_clave(s, "bar.default", clave, literal(v))
        guardar_registro(r)
        return s
    if o[5].startswith("irokai:wset:"):
        return poner_wset(s, o[5][12:], valor)
    if o[5].startswith("irokai:"):   # paneles de Irokai: su propio archivo (el de Noctalia no cambia)
        d = leer_conf(); d[o[5][7:]] = valor; guardar_conf(d)
        return s
    seccion, clave = o[5].rsplit(".", 1)
    r = registro()
    if o[5] not in r:   # primera vez que Irokai la cambia: se apunta cómo estaba
        r[o[5]] = leer_clave(s, seccion, clave); guardar_registro(r)
    return poner_clave(s, seccion, clave, toml_de(o[5], valor))


def restablecer(s, zona=None):
    r = registro()
    for o in OPCIONES:
        if zona and o[1] != zona:
            continue
        if o[5] == "irokai:widgets":
            s = poner_widgets(s, "tarjeta")
        elif o[5].startswith("irokai:wset:"):
            s = poner_wset(s, o[5][12:], None)
        elif o[5].startswith("irokai:vis:"):
            if vis.buscar(s, vis.TIPOS[o[5][11:]])[1]: s = vis.poner_color(s, o[5][11:], "serie")
        elif o[5] in ("irokai:esfera", "irokai:ajuste:COLORES_ACENTO"):
            pass   # la esfera conserva su ajuste; el color principal lo devuelve bin/irokai
        elif o[5] == "irokai:barra":
            pass   # sus claves se devuelven abajo, desde el registro
        elif o[5].startswith("irokai:"):
            d = leer_conf(); d[o[5][7:]] = DEFECTO_IROKAI[o[5][7:]]; guardar_conf(d)
        elif o[5] in r:   # solo lo que cambió Irokai, y como estaba
            seccion, clave = o[5].rsplit(".", 1)
            previo = r[o[5]] if r[o[5]] is not None else DEFECTO_NOCTALIA.get(o[5])
            s = quitar_clave(s, seccion, clave) if previo is None else poner_clave(s, seccion, clave, previo)
            del r[o[5]]
    if zona in (None, "barra"):
        for ruta in [k for k in r if k.startswith("bar.default.") and k.rsplit(".", 1)[1] in BARRAS["flotante"]]:
            if any(o[5] == ruta for o in OPCIONES): continue   # (las de su propia opción ya se devolvieron arriba)
            previo = r.pop(ruta); seccion, clave = ruta.rsplit(".", 1)
            s = quitar_clave(s, seccion, clave) if previo is None else poner_clave(s, seccion, clave, previo)
    guardar_registro(r)
    return s


def estilo_barra(act):
    """El estilo de barra en uso, o «» si no coincide con ninguno (cambiado a mano)."""
    def igual(k, v):
        a = valor_de(act, "bar.default." + k)
        try: return abs(float(a) - float(v)) < 0.01
        except ValueError: return a == v
    return next((n for n, claves in BARRAS.items() if all(igual(k, v) for k, v in claves.items())), "")


# Deshacer: foto de lo que toca Apariencia (settings.toml, apariencia.conf y el registro) antes del último cambio, y
# cómo quedó settings.toml después: solo se deshace si nadie lo ha cambiado entre medias (no pisa otros ajustes).
ANTERIOR = os.path.join(os.environ.get("XDG_STATE_HOME", os.path.expanduser("~/.local/state")), "irokai", "apariencia-anterior.json")


def leer_txt(p):
    try: return open(p, encoding="utf-8").read()
    except OSError: return None


def foto(s):
    return {"settings": s, "conf": leer_txt(CONF_IROKAI), "registro": leer_txt(REGISTRO)}


def guardar_anterior(antes, despues):
    os.makedirs(os.path.dirname(ANTERIOR), exist_ok=True)
    escribir(ANTERIOR, json.dumps(dict(antes, despues=despues), ensure_ascii=False))


def deshacer(s):
    try: f = json.load(open(ANTERIOR, encoding="utf-8"))
    except (OSError, ValueError): raise ValueError("No hay ningún cambio de apariencia que deshacer")
    if f.get("despues") != s:
        raise ValueError("No se puede deshacer: los ajustes han cambiado desde entonces")
    for p, k in ((CONF_IROKAI, "conf"), (REGISTRO, "registro")):
        if f.get(k) is None:
            if os.path.exists(p): os.remove(p)
        else:
            os.makedirs(os.path.dirname(p), exist_ok=True); escribir(p, f[k])
    os.remove(ANTERIOR)
    return f["settings"] or ""


def actuales():
    if os.environ.get("ACTUALES"):
        return json.load(open(os.environ["ACTUALES"]))
    import tomllib
    r = subprocess.run(["noctalia", "config", "export", "full"], capture_output=True, text=True, timeout=10)
    return tomllib.loads(r.stdout) if r.returncode == 0 else {}


def mezclar(a, b):
    for k, v in b.items():
        if isinstance(v, dict) and isinstance(a.get(k), dict): mezclar(a[k], v)
        else: a[k] = v


def valor_de(d, ruta):
    for parte in ruta.split("."):
        d = d.get(parte, {}) if isinstance(d, dict) else {}
    if isinstance(d, bool): return "true" if d else "false"
    if isinstance(d, list): return "+".join(map(str, d))
    if isinstance(d, float): return f"{d:.2f}".rstrip("0").rstrip(".") if d % 1 else f"{d:.1f}"
    return "" if isinstance(d, dict) else str(d)


def catalogo(s):
    act = actuales()
    zonas = []
    for z, (titulo, kanji, tono) in ZONAS.items():
        ops = []
        for oid, zona, texto, sub, opciones, destino, coste in OPCIONES:
            if zona != z:
                continue
            if destino.startswith("irokai:ajuste:"):
                v = os.environ.get(destino[14:], opciones[0][0])
            elif destino.startswith("irokai:vis:"):
                _, b = vis.buscar(s, vis.TIPOS[destino[11:]])
                v = vis.color_de(s[b[0]:b[1]]) if b else None
            elif destino == "irokai:esfera":
                v = vis.estado(s).get("_esfera_ajustes", {}).get("color") or "primario" if vis.buscar(s, vis.TIPOS["esfera"])[1] else None
            else:
                v = ""
            if v is None or ((destino.startswith("irokai:wset:") or destino == "irokai:widgets") and not widgets_irokai(s)):
                # no está en el escritorio: el Centro lo dice en vez de dejar un menú que no hace nada
                ops.append({"id": oid, "t": texto, "s": "No está en el escritorio", "o": [], "v": [], "actual": "", "gpu": False, "falta": True})
                continue
            v = v or (estilo_barra(act) if destino == "irokai:barra" else estilo_widgets(s) if destino == "irokai:widgets" else leer_wset(s, destino[12:]) if destino.startswith("irokai:wset:")
                 else leer_conf()[destino[7:]] if destino.startswith("irokai:")
                 else valor_de(act, destino))
            # el valor de Noctalia puede venir como 1.2000000476837158: se elige la opción más parecida
            vals = [x for x, _ in opciones]
            if v not in vals:
                try: v = min(vals, key=lambda x: abs(float(x) - float(v)))
                except ValueError: pass
            ops.append({"id": oid, "t": texto, "s": sub or "", "o": [e for _, e in opciones], "v": vals,
                        "actual": v, "gpu": coste == "gpu"})
        zonas.append({"id": z, "t": titulo, "k": kanji, "c": tono, "op": ops})
    return {"zonas": zonas, "presets": [{"id": k, "t": t} for k, (t, _) in PRESETS.items()], "deshacer": os.path.exists(ANTERIOR)}


def main(a):
    p, orden = a[0], a[1]
    s = open(p, encoding="utf-8").read() if os.path.exists(p) else ""
    if orden == "catalogo":
        print(json.dumps(catalogo(s), ensure_ascii=False)); return
    if orden == "widgets":
        print(json.dumps(lista_widgets(s), ensure_ascii=False)); return
    antes = foto(s) if orden in ("set", "preset", "restablecer") else None
    if orden == "set":
        s = aplicar(s, a[2], a[3])
    elif orden == "migrar-widgets":
        s = migrar_widgets(s)
    elif orden == "wset":   # wset <id del widget> <clave> <valor|defecto>
        s = poner_ajuste_widget(s, a[2], a[3], a[4])
    elif orden == "preset":
        cambios = PRESETS[a[2]][1]
        global PRESET; PRESET = True
        s = restablecer(s)
        for oid, v in (cambios or {}).items():
            s = aplicar(s, oid, v)
    elif orden == "restablecer":
        s = restablecer(s, a[2] if len(a) > 2 else None)
    elif orden == "deshacer":
        s = deshacer(s)
    elif orden == "poner":   # claves sueltas de Noctalia para el resto de Irokai (tiempo, cambio de fondo): sección.clave valor…
        pares = a[2:]
        if not pares or len(pares) % 2: sys.exit(__doc__)
        for ruta, v in zip(pares[::2], pares[1::2]):
            if not re.fullmatch(r"[a-z_]+(\.[a-z_]+)*\.[a-z_]+", ruta) or re.search(r'["\\\n]', v): raise ValueError(f"{ruta}={v} no es válido")
            seccion, clave = ruta.rsplit(".", 1)
            s = poner_clave(s, seccion, clave, literal(v))
    elif orden == "leer":   # valor en uso de verdad: config.toml de Noctalia y, encima, settings.toml (la capa que manda)
        import tomllib
        d = {}
        for f in (os.path.join(os.environ.get("XDG_CONFIG_HOME", os.path.expanduser("~/.config")), "noctalia", "config.toml"), p):
            try: mezclar(d, tomllib.load(open(f, "rb")))
            except Exception: pass
        print("\n".join(valor_de(d, r) for r in a[2:])); return   # uno por línea (una ciudad puede llevar espacios)
    else:
        sys.exit(__doc__)
    if antes is not None:
        guardar_anterior(antes, s)
    escribir(p, s)


if __name__ == "__main__":
    if len(sys.argv) < 3:
        sys.exit(__doc__)
    try:
        main(sys.argv[1:])
    except (KeyError, IndexError):
        sys.exit(__doc__)
    except ValueError as e:
        sys.exit(str(e))
