#!/usr/bin/env python3
"""Fills colour templates from an already computed palette, in milliseconds.

Rendering templates with a full engine takes ~0.2 s per start-up. The templates Irokai uses (terminal, borders,
VS Code, Discord) only need {{colors.NAME.default.hex}} and {{colors.NAME.default.hex_stripped}}, so they're
filled in directly from the palette. The output is identical.

Usage: rapido.py <palette.json> <dark|light> <template>:<output> […]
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
        if faltan:   # better to keep the previous theme than write one with made-up colours (#ff00ff)
            print(f"rapido: {os.path.basename(sal)} sin tocar, a la paleta le faltan {', '.join(faltan[:5])}", file=sys.stderr)
            continue

        def color(m):
            c = pal.get(m.group(1), "#ff00ff")
            return c.lstrip("#") if m.group(2) == "hex_stripped" else c

        texto = MARCA.sub(color, open(ent, encoding="utf-8").read())
        try:
            if open(sal, encoding="utf-8").read() == texto:
                continue                      # unchanged: don't touch it (avoids waking whatever watches it)
        except FileNotFoundError:
            os.makedirs(os.path.dirname(sal), exist_ok=True)
        # write to the SAME file: VS Code and Vesktop watch the original
        with open(sal, "w", encoding="utf-8") as f:
            f.write(texto)


if __name__ == "__main__":
    main()
