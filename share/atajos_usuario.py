#!/usr/bin/env python3
"""Irokai keybinds your way (Centre → Shortcuts → pencil, or "irokai atajos cambiar|quitar|restablecer").
Irokai's own binds (config/hypr/irokai-atajos.lua) are never modified: changes are stored in ~/.config/irokai/atajos.json
and written to ~/.config/hypr/config/irokai-atajos-usuario.lua, which Hyprland loads afterwards; it drops the old key
("hl.unbind") and binds the new one to the same action. A key is only accepted if nothing else uses it.

Usage: atajos_usuario.py <irokai-atajos.lua> <binds.lua> <atajos.json> <output.lua> cambiar <key> <new>
     … quitar <key> · restablecer <key>|todo · generar
  <key> and <new> like "SUPER + ALT + K" ("Super+Alt+K" works too)."""
import json, os, re, sys

MODS = {"SUPER": "SUPER", "WIN": "SUPER", "META": "SUPER", "ALT": "ALT", "SHIFT": "SHIFT", "MAYUS": "SHIFT", "MAYÚS": "SHIFT",
        "CTRL": "CONTROL", "CONTROL": "CONTROL", "CONTROLL": "CONTROL"}
TECLA = r"[A-Za-z0-9]|F[1-9]|F1[0-2]|Return|Space|Tab|Escape|Delete|BackSpace|Home|End|Prior|Next|Left|Right|Up|Down|period|comma|Minus|Plus|Print|masculine|grave"
LINEA = re.compile(r'^\s*hl\.bind\(mod \.\. "((?: \+ [A-Z]+)* \+ [^"]+)",\s*(hl\.dsp\..*\))\)\s*(?:--\s*(.*))?$')


def normalizar(t):
    partes = [p.strip() for p in re.split(r"\s*\+\s*", t.strip()) if p.strip()]
    if len(partes) < 2: raise ValueError("Pon al menos una tecla especial y una letra, p. ej. Super+Alt+K")
    mods = []
    for p in partes[:-1]:
        m = MODS.get(p.upper())
        if not m: raise ValueError(f"«{p}» no es Super, Alt, Shift ni Ctrl")
        if m not in mods: mods.append(m)
    tecla = {"º": "masculine", "`": "grave", ".": "period", ",": "comma"}.get(partes[-1], partes[-1])   # as they read on the keyboard
    tecla = tecla.upper() if len(tecla) == 1 else tecla
    if not re.fullmatch(TECLA, tecla): raise ValueError(f"«{partes[-1]}» no es una tecla que se pueda usar")
    orden = ["SUPER", "CONTROL", "ALT", "SHIFT"]
    return " + ".join(sorted(mods, key=orden.index) + [tecla])


def de_irokai(ruta):
    """→ {normalised key: (action, description)} for the one-line binds in irokai-atajos.lua"""
    r = {}
    for l in open(ruta, encoding="utf-8"):
        m = LINEA.match(l)
        if m:
            try: r[normalizar("SUPER" + m.group(1))] = (m.group(2), (m.group(3) or "").strip())
            except ValueError: pass
    return r


def ocupadas(rutas):
    """Every bound key (Irokai and the Hyprland base), normalised: to warn about clashes."""
    t = set()
    for ruta in rutas:
        try: s = open(ruta, encoding="utf-8").read()
        except OSError: continue
        for m in re.finditer(r'hl\.bind\(((?:mainMod|mod)\s*\.\.\s*)?"([^"]+)"', s):
            k = ("SUPER" if m.group(1) else "") + m.group(2)
            try: t.add(normalizar(k))
            except ValueError: pass
    return t


def generar(irokai, cambios, salida):
    acciones = de_irokai(irokai)
    out = ["-- 色界 Irokai · TUS atajos (lo escribe «irokai atajos» desde el Centro: no lo edites a mano)",
           "local mod = \"SUPER\"", "local R   = \"IROKAI_AVISAR=1 ~/.local/bin/irokai \"", ""]   # (same as irokai-atajos.lua)
    for vieja, nueva in cambios.items():
        if vieja not in acciones: continue
        accion, desc = acciones[vieja]
        out.append(f'pcall(hl.unbind, "{vieja}")')
        if nueva: out.append(f'hl.bind("{nueva}", {accion})   -- {desc}')
    os.makedirs(os.path.dirname(salida), exist_ok=True)
    t = salida + ".tmp"; open(t, "w", encoding="utf-8").write("\n".join(out) + "\n"); os.replace(t, salida)


def main(a):
    irokai, binds, js, salida, orden = a[:5]
    try: cambios = json.load(open(js, encoding="utf-8"))
    except (OSError, ValueError): cambios = {}
    acciones = de_irokai(irokai)
    if orden in ("cambiar", "quitar", "restablecer") and len(a) > 5 and a[5] != "todo":
        vieja = normalizar(a[5])
        if vieja not in acciones: raise ValueError(f"«{a[5]}» no es un atajo de Irokai que se pueda cambiar")
    if orden == "cambiar":
        nueva = normalizar(a[6])
        usadas = ocupadas([binds, irokai, salida]) | {v for v in cambios.values() if v}
        usadas -= {k for k, v in cambios.items()}            # the ones you've already freed
        if nueva != vieja and nueva in usadas:
            raise ValueError(f"{nueva} ya está en uso: elige otra combinación")
        cambios[vieja] = nueva if nueva != vieja else None
        if cambios[vieja] is None: del cambios[vieja]
    elif orden == "quitar":
        cambios[vieja] = ""
    elif orden == "restablecer":
        if a[5] == "todo": cambios = {}
        else:
            otra = next((k for k, v in cambios.items() if v == vieja and k != vieja), None)
            if otra: raise ValueError(f"{vieja} la usa ahora otro atajo ({otra}): restablece ese antes")
            cambios.pop(vieja, None)
    elif orden != "generar":
        sys.exit(__doc__)
    os.makedirs(os.path.dirname(js), exist_ok=True)
    t = js + ".tmp"; json.dump(cambios, open(t, "w", encoding="utf-8"), ensure_ascii=False, indent=1); os.replace(t, js)
    generar(irokai, cambios, salida)


if __name__ == "__main__":
    if len(sys.argv) < 6: sys.exit(__doc__)
    try:
        main(sys.argv[1:])
    except ValueError as e:
        sys.exit(str(e))
