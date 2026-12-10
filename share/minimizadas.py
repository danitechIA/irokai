#!/usr/bin/env python3
"""Irokai's minimised apps (Super+Alt+↓ stores them in the special workspace "minimizadas").

The problem: when the special workspace is shown (clicking a minimised app in the dock, Alt+Tab, a notification…),
Hyprland overlays it on EVERY workspace and apps seem to be "duplicated" across them. When that happens:
  · the window that was activated goes back to the current workspace (like restoring a minimised window),
  · the other minimised windows are hidden again.

Usage: minimizadas.py restaurar-activa <stack file>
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
    time.sleep(0.15)                     # let Hyprland focus the requested window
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
        # if the group is still visible, hide it
        m2 = next((x for x in j("monitors") or [] if x["name"] == m["name"]), {})
        if (m2.get("specialWorkspace") or {}).get("name") == ESPECIAL:
            hypr("dispatch", 'hl.dsp.workspace.toggle_special("minimizadas")')
        if act.get("address"):
            hypr("dispatch", f'hl.dsp.focus({{ window = "address:{act["address"]}" }})')


if __name__ == "__main__":
    if len(sys.argv) >= 3 and sys.argv[1] == "restaurar-activa":
        restaurar_activa(sys.argv[2])
