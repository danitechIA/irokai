#!/usr/bin/env python3
"""Apps fijadas en el dock de Noctalia (lista «pinned» de [dock] en settings.toml).

Uso: dock.py <settings.toml> lista
     dock.py <settings.toml> poner|quitar|subir|bajar <id-de-app>
El id es el nombre del .desktop sin «.desktop» (p. ej. firefox, com.microsoft.VSCode).
"""
import os
import re
import sys


import os as _os, sys as _sys; _sys.path.insert(0, _os.path.dirname(_os.path.abspath(__file__)))
from escritura import escribir as escribir_atomico
def leer(p):
    try:
        return open(p, encoding="utf-8").read()
    except FileNotFoundError:
        return ""


def fijadas(s):
    m = re.search(r'(?ms)^\[dock\]\n.*?^pinned = \[(.*?)\]', s)
    return re.findall(r'"([^"]+)"', m.group(1)) if m else []


def guardar(s, lista):
    bloque = "pinned = [\n" + ",\n".join(f'    "{x}"' for x in lista) + "\n]" if lista else "pinned = [ ]"
    if re.search(r'(?ms)^\[dock\]\n.*?^pinned = \[.*?\]', s):
        return re.sub(r'(?ms)(^\[dock\]\n.*?)^pinned = \[.*?\]', lambda m: m.group(1) + bloque, s, count=1)
    if re.search(r'(?m)^\[dock\]$', s):
        return re.sub(r'(?m)^\[dock\]$', "[dock]\n" + bloque, s, count=1)
    return s.rstrip("\n") + "\n\n[dock]\nenabled = true\n" + bloque + "\n"


def main():
    p, accion = sys.argv[1], sys.argv[2]
    app = sys.argv[3] if len(sys.argv) > 3 else ""
    s = leer(p)
    if accion != "lista" and "[dock]" not in s and len(s) < 200:
        sys.exit("settings.toml de Noctalia parece vacío: no lo toco")
    lista = fijadas(s)
    if accion == "lista":
        print("\n".join(lista))
        return
    if accion == "poner" and app not in lista:
        lista.append(app)
    elif accion == "quitar" and app in lista:
        lista.remove(app)
    elif accion in ("subir", "bajar") and app in lista:
        i = lista.index(app)
        j = i - 1 if accion == "subir" else i + 1
        if 0 <= j < len(lista):
            lista[i], lista[j] = lista[j], lista[i]
    else:
        return
    # escritura ATÓMICA: Noctalia vigila este archivo; si lo leyera a medio escribir, lo daría por
    # vacío y al guardar perdería todos sus ajustes. Se escribe aparte y se sustituye de golpe.
    escribir_atomico(p, guardar(s, lista))


if __name__ == "__main__":
    main()
