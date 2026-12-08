#!/usr/bin/env python3
"""Migración: añade a [hooks] de ~/.config/noctalia/config.toml los ganchos de Irokai que falten (los que ya
estén, del usuario o de Irokai, no se tocan). Escritura atómica (Noctalia vigila el archivo).
Uso: ganchos.py <config.toml>"""
import os, re, sys

import os as _os, sys as _sys; _sys.path.insert(0, _os.path.dirname(_os.path.abspath(__file__)))
from escritura import escribir as escribir_atomico
GANCHOS = {"battery_percentage_changed": "_evento bateria-cambio"}   # (2.1.5) avisos de batería baja y cargada


def main(p):
    s = open(p, encoding="utf-8").read()
    nuevas = "".join(f'{k} = "~/.local/bin/irokai {v}"\n' for k, v in GANCHOS.items()
                     if not re.search(rf"(?m)^[ \t]*{k}[ \t]*=", s))
    if not nuevas:
        return
    m = re.search(r"(?m)^\[hooks\][ \t]*\n", s)
    s = s[:m.end()] + nuevas + s[m.end():] if m else s.rstrip("\n") + "\n\n[hooks]\n" + nuevas
    escribir_atomico(p, s)


if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    main(sys.argv[1])
