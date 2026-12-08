#!/usr/bin/env python3
"""Ventanas minimizadas de Irokai (Super+Alt+↓ las guarda en el espacio especial «minimizadas»).

Problema que resuelve: si el espacio especial se muestra (clic en una app minimizada del dock,
Alt+Tab, una notificación…), Hyprland lo superpone en TODOS los escritorios y parece que las
apps «se repiten» en varios. Al detectarlo:
  · la ventana que se ha activado vuelve al escritorio actual (como restaurar en Windows),
  · el resto de minimizadas se vuelven a esconder.

Uso: minimizadas.py restaurar-activa <archivo-pila>
"""
import json
import os
import subprocess
import sys
import time

ESPECIAL = "special:minimizadas"


def hypr(*args):
    r = subprocess.run(["hyprctl", *args], capture_output=True, text=True)
    return r.stdout


def j(*args):
    try:
        return json.loads(hypr(*args, "-j") or "null")
    except json.JSONDecodeError:
        return None


def restaurar_activa(pila_ruta):
    time.sleep(0.15)                     # deja que Hyprland enfoque la ventana pedida
    for m in j("monitors") or []:
        if (m.get("specialWorkspace") or {}).get("name") != ESPECIAL:
            continue
        ws = m["activeWorkspace"]["id"]
        act = j("activewindow") or {}
        if (act.get("workspace") or {}).get("name") == ESPECIAL:
            a = act["address"]
            hypr("dispatch", f'hl.dsp.window.move({{ workspace = "{ws}", window = "address:{a}" }})')
            if os.path.exists(pila_ruta):
                pila = [l.strip() for l in open(pila_ruta) if l.strip() and l.strip() != a]
                open(pila_ruta, "w").write("".join(x + "\n" for x in pila))
        # si el grupo sigue a la vista, se esconde
        m2 = next((x for x in j("monitors") or [] if x["name"] == m["name"]), {})
        if (m2.get("specialWorkspace") or {}).get("name") == ESPECIAL:
            hypr("dispatch", 'hl.dsp.workspace.toggle_special("minimizadas")')
        if act.get("address"):
            hypr("dispatch", f'hl.dsp.focus({{ window = "address:{act["address"]}" }})')


if __name__ == "__main__":
    if len(sys.argv) >= 3 and sys.argv[1] == "restaurar-activa":
        restaurar_activa(sys.argv[2])
