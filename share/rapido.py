#!/usr/bin/env python3
"""Rellena plantillas de Noctalia con una paleta ya calculada, en milisegundos.

Noctalia pinta su interfaz al instante, pero renderizar plantillas con su motor («noctalia theme -r»)
tarda ~0,2 s por arranque. Las plantillas que usa Irokai (terminal, bordes, VS Code, Discord) solo
usan {{colors.NOMBRE.default.hex}} y {{colors.NOMBRE.default.hex_stripped}}, así que aquí se rellenan
directamente con la paleta que Noctalia calcula en ~20 ms («noctalia theme <img> -o paleta.json»).
El resultado es idéntico al de Noctalia.

Uso: rapido.py <paleta.json> <dark|light> <plantilla>:<salida> […]
"""
import json
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from paleta_formato import falta, normalizar  # noqa: E402

MARCA = re.compile(r"\{\{\s*colors\.([a-z0-9_]+)\.default\.(hex_stripped|hex)\s*\}\}")


def main():
    pal = normalizar(json.load(open(sys.argv[1])), sys.argv[2])
    for par in sys.argv[3:]:
        ent, sal = par.rsplit(":", 1)
        if not os.path.exists(ent):
            continue
        faltan = falta(open(ent, encoding="utf-8").read(), pal)
        if faltan:   # mejor dejar el tema anterior que escribir uno con colores inventados (#ff00ff)
            print(f"rapido: {os.path.basename(sal)} sin tocar, a la paleta le faltan {', '.join(faltan[:5])}", file=sys.stderr)
            continue

        def color(m):
            c = pal.get(m.group(1), "#ff00ff")
            return c.lstrip("#") if m.group(2) == "hex_stripped" else c

        texto = MARCA.sub(color, open(ent, encoding="utf-8").read())
        try:
            if open(sal, encoding="utf-8").read() == texto:
                continue                      # sin cambios: no tocar (evita disparar a quien lo vigila)
        except FileNotFoundError:
            os.makedirs(os.path.dirname(sal), exist_ok=True)
        # escritura en el MISMO archivo: VS Code y Vesktop vigilan el archivo original
        with open(sal, "w", encoding="utf-8") as f:
            f.write(texto)


if __name__ == "__main__":
    main()
