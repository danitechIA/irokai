#!/usr/bin/env python3
"""Editor de estéticas (Centro → Estética → Editar, o «irokai estilo editar»).
Las de Irokai no se tocan: al editar una, se copia a ~/.config/irokai/estilos/<id>.conf (que manda sobre la de serie)
y se cambia esa copia. «restablecer» borra la copia y vuelve la de serie. Solo claves y valores de esta lista: el
archivo lo carga bash con «source», así que nunca se escribe nada que se pueda ejecutar.

Uso: estilo_editar.py <estilos de serie> <estilos del usuario> ver <id>              → JSON con los valores y las opciones
     estilo_editar.py <estilos de serie> <estilos del usuario> poner <id> <CLAVE> <valor>
     estilo_editar.py <estilos de serie> <estilos del usuario> restablecer <id>"""
import json, os, re, sys

ANIMACIONES = ["fluida", "suave", "rapida", "rebote", "dramatica", "minima"]
ESQUEMAS = ["wallpaper vibrant", "builtin Catppuccin", "builtin Dracula", "builtin Gruvbox", "builtin Kanagawa", "builtin Nord",
            "builtin Tokyo-Night", "builtin Ayu", "builtin Eldritch", "builtin Noctalia", "builtin Rose-Pine", "builtin Everforest",
            "builtin One-Dark"]
TEXTO = r"[^\"$`\\\n]{1,40}"   # texto entre comillas dobles sin nada que bash pueda expandir
CLAVES = {   # clave → (expresión válida, entre comillas)
    "NOMBRE": (TEXTO, True),
    "KANJI": (r"[^\"$`\\\s]{1,2}", True),       # el del sello (el SIMBOLO del prompt no se toca)
    "ACENTO": (r"[0-9a-fA-F]{6}", True),
    "ANIMACION": ("|".join(ANIMACIONES), True),
    "REDONDEO": (r"[0-9]|[12][0-9]|30", False),
    "BORDE": (r"[0-6]", False),
    "HUECOS": (r"(?:[0-9]|[1-3][0-9]) (?:[0-9]|[1-3][0-9])", True),
    "COLORES": ("|".join(re.escape(x) for x in ESQUEMAS), True),
    "PALETA_IMAGEN": (r"si|parcial|no", True),
    "FIJA": (r"si|no", True),
}


def leer(p):
    d = {}
    for l in open(p, encoding="utf-8"):
        m = re.match(r'^([A-Z_]+)=(?:"([^"]*)"|(\S*))', l)
        if m: d[m.group(1)] = m.group(2) if m.group(2) is not None else m.group(3)
    return d


def ruta(serie, usuario, id_):
    if not re.fullmatch(r"[a-z0-9_-]{1,30}", id_): sys.exit("Nombre de estética no válido")
    for d in (usuario, serie):
        p = os.path.join(d, id_ + ".conf")
        if os.path.exists(p): return p
    sys.exit(f"No existe la estética «{id_}»")


def main(a):
    serie, usuario, orden, id_ = a[0], a[1], a[2], a[3]
    p = ruta(serie, usuario, id_)
    propia = os.path.join(usuario, id_ + ".conf")
    if orden == "ver":
        d = leer(p)
        print(json.dumps({"id": id_, "valores": {k: d.get(k, "") for k in CLAVES}, "editada": p == propia and os.path.exists(os.path.join(serie, id_ + ".conf")),
                          "propia": not os.path.exists(os.path.join(serie, id_ + ".conf")), "animaciones": ANIMACIONES, "esquemas": ESQUEMAS},
                         ensure_ascii=False))
    elif orden == "poner":
        clave, valor = a[4], a[5]
        if clave not in CLAVES or not re.fullmatch(CLAVES[clave][0], valor): sys.exit(f"{clave}={valor} no es válido")
        s = open(p, encoding="utf-8").read()
        linea = f'{clave}="{valor}"' if CLAVES[clave][1] else f"{clave}={valor}"
        # se conserva el comentario de la línea; si la clave no estaba, se añade al final
        s, n = re.subn(rf'(?m)^{clave}=(?:"[^"]*"|\S*)', lambda _: linea, s, count=1)
        if not n: s = s.rstrip("\n") + "\n" + linea + "\n"
        os.makedirs(usuario, exist_ok=True)
        t = propia + ".tmp"; open(t, "w", encoding="utf-8").write(s); os.replace(t, propia)
    elif orden == "restablecer":
        if not os.path.exists(os.path.join(serie, id_ + ".conf")): sys.exit("Es una estética tuya: no hay versión de serie")
        if os.path.exists(propia): os.remove(propia)
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    if len(sys.argv) < 5: sys.exit(__doc__)
    main(sys.argv[1:])
