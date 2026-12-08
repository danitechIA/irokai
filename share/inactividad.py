#!/usr/bin/env python3
"""Inactividad para equipos ya instalados: copia el bloque [idle] de la plantilla de Irokai (config/noctalia/config.toml)
al config.toml del usuario si ni él ni los Ajustes de Noctalia (settings.toml) tienen ya uno. Escritura atómica.
Además (2.1.1): el bloqueo de Irokai pasa a «irokai _bloquear» (solo con el escritorio vacío) si sigue siendo el de
serie («action = "lock"» en config.toml) y el usuario no lo ha cambiado en sus Ajustes.
Uso: inactividad.py <plantilla> <config.toml> [settings.toml] → imprime «añadido» o «bloqueo» si cambia algo."""
import os, re, sys
import os as _os, sys as _sys; _sys.path.insert(0, _os.path.dirname(_os.path.abspath(__file__)))
from escritura import escribir as escribir_atomico


def bloque(plantilla):
    s = open(plantilla, encoding="utf-8").read()
    m = re.search(r"(?ms)^# Inactividad:.*?(?=^\[(?!idle)|\Z)", s)
    return m.group(0).rstrip() + "\n" if m else ""


def anadir(plantilla, config, ajustes=None):
    if not os.path.exists(config):
        return False
    for f in (config, ajustes):
        if f and os.path.exists(f) and re.search(r"(?m)^\s*\[idle[\].]", open(f, encoding="utf-8").read()):
            return False   # ya lo configuró (Irokai antes o el usuario en Ajustes): no se toca
    b = bloque(plantilla)
    if not b:
        return False
    s = open(config, encoding="utf-8").read().rstrip("\n") + "\n\n" + b
    escribir_atomico(config, s)   # atómico: Noctalia vigila este archivo
    return True


def bloqueo_vacio(config, ajustes=None):
    """[idle.behavior.lock] con action = "lock" → el comando de Irokai. No toca nada si el usuario lo cambió."""
    if not os.path.exists(config):
        return False
    if ajustes and os.path.exists(ajustes) and re.search(r"(?m)^\s*\[idle\.behavior\.lock\]", open(ajustes, encoding="utf-8").read()):
        return False
    s = open(config, encoding="utf-8").read()
    m = re.search(r'(?m)^(\[idle\.behavior\.lock\]\n(?:(?!\[).*\n)*?)action = "lock"\n', s)
    if not m:
        return False
    s = s[:m.start()] + m.group(1) + 'action = "command"\ncommand = "~/.local/bin/irokai _bloquear"\n' + s[m.end():]
    escribir_atomico(config, s)   # atómico: Noctalia vigila este archivo
    return True


def apagado_vacio(config, ajustes=None):
    """2.2.1: [idle.behavior.screen-off] con action = "screen_off" → «irokai _apagar-pantalla» (solo con el escritorio
    vacío, como el bloqueo). No toca nada si el usuario lo cambió en sus Ajustes."""
    if not os.path.exists(config):
        return False
    if ajustes and os.path.exists(ajustes) and re.search(r"(?m)^\s*\[idle\.behavior\.screen-off\]", open(ajustes, encoding="utf-8").read()):
        return False
    s = open(config, encoding="utf-8").read()
    m = re.search(r'(?m)^(\[idle\.behavior\.screen-off\]\n(?:(?!\[).*\n)*?)action = "screen_off"\n', s)
    if not m:
        return False
    s = s[:m.start()] + m.group(1) + ('action = "command"\ncommand = "~/.local/bin/irokai _apagar-pantalla"\n'
                                      'resume_command = "noctalia msg dpms-on"\n') + s[m.end():]
    escribir_atomico(config, s)   # atómico: Noctalia vigila este archivo
    return True


if __name__ == "__main__":
    if len(sys.argv) < 3:
        sys.exit(__doc__)
    if anadir(*sys.argv[1:4]):
        print("añadido")
    if bloqueo_vacio(*sys.argv[2:4]):
        print("bloqueo")
    if apagado_vacio(*sys.argv[2:4]):
        print("apagado")
