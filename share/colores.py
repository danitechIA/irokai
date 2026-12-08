#!/usr/bin/env python3
"""Genera colores a juego con la estética activa para Spotify (Spicetify/Sleek) y VS Code.
Uso: colores.py spotify <color.ini> <acento> <acento2> <texto>
     colores.py vscode  <settings.json> <acento> <acento2> <texto>"""
import colorsys, json, re, sys
import os as _os, sys as _sys; _sys.path.insert(0, _os.path.dirname(_os.path.abspath(__file__)))
from escritura import escribir as escribir_atomico

modo, ruta, a1, a2, txt = sys.argv[1:6]

def rgb(h): h = h.lstrip("#"); return tuple(int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))
def hexa(c, alfa=""): return "".join(f"{round(max(0, min(1, x)) * 255):02X}" for x in c) + alfa
def tono(base, l, s=None):      # mismo tono que el acento, con luz/saturación dadas
    h, ll, ss = colorsys.rgb_to_hls(*rgb(base))
    return colorsys.hls_to_rgb(h, l, ss if s is None else s)

if modo == "spotify":
    sec = {
        "text": hexa(rgb(a1)), "subtext": hexa(rgb(txt)), "nav-active-text": hexa(tono(a1, .07, .25)),
        "main": hexa(tono(a1, .055, .18)), "sidebar": hexa(tono(a1, .08, .2)), "player": hexa(tono(a1, .08, .2)),
        "card": hexa(tono(a1, .1, .2)), "shadow": "000000", "main-secondary": hexa(tono(a1, .12, .2)),
        "button": hexa(rgb(a1)), "button-secondary": hexa(rgb(a2)), "button-active": hexa(rgb(a1)),
        "button-disabled": hexa(tono(a1, .3, .05)), "nav-active": hexa(tono(a1, .38)), "play-button": hexa(rgb(a1)),
        "tab-active": hexa(tono(a1, .1, .2)), "notification": hexa(tono(a1, .25)), "notification-error": "8A1C1C",
        "playback-bar": hexa(rgb(a1)), "misc": hexa(rgb(txt)),
    }
    bloque = "[Irokai]\n; Generado por Irokai con los colores de tu fondo\n" + "".join(f"{k:<18} = {v}\n" for k, v in sec.items()) + "\n"
    s = open(ruta, encoding="utf-8").read()
    s = re.sub(r"\[Irokai\]\n(?:[^\[]*)", "", s)
    escribir_atomico(ruta, bloque + s)

elif modo == "vscode":
    # Tema base bien diseñado (Tokyo Night) y del fondo SOLO los acentos: así siempre se lee bien.
    crudo = open(ruta, encoding="utf-8").read() if __import__("os").path.exists(ruta) else "{}"
    # Con comentarios (// o /* */) no se toca: reescribirlo con json.dumps los borraba para siempre
    if re.search(r'^\s*//|/\*|[,{\[]\s*//', crudo, flags=re.M):
        sys.exit(0)
    limpio = re.sub(r",(\s*[}\]])", r"\1", crudo)
    try:
        cfg = json.loads(limpio or "{}")
    except json.JSONDecodeError:
        sys.exit(0)
    tema = cfg.get("workbench.colorTheme", "Tokyo Night")
    A = "#" + hexa(tono(a1, .68, .75))          # acento legible sobre fondo oscuro
    B = "#" + hexa(tono(a2, .70, .65))
    cc = cfg.setdefault("workbench.colorCustomizations", {})
    for k in [k for k in cc if k.startswith("[")]:
        cc.pop(k)                               # quita bloques de versiones anteriores
    cc[f"[{tema}]"] = {
        "focusBorder": A + "AA", "editorCursor.foreground": A, "terminalCursor.foreground": A,
        "activityBar.activeBorder": A, "activityBarBadge.background": A, "badge.background": A + "CC",
        "tab.activeBorderTop": A, "tab.activeBorder": "#00000000", "panelTitle.activeBorder": A,
        "progressBar.background": A, "button.background": A + "D0", "button.hoverBackground": A,
        "textLink.foreground": B, "textLink.activeForeground": A, "list.highlightForeground": A,
        "editor.selectionBackground": A + "38", "editor.selectionHighlightBackground": A + "1C",
        "editor.wordHighlightBackground": A + "18", "editor.findMatchBorder": A,
        "editorBracketMatch.border": A + "99", "editorLineNumber.activeForeground": A,
        "scrollbarSlider.activeBackground": A + "66", "statusBarItem.remoteBackground": A + "CC",
        "editorIndentGuide.activeBackground1": A + "70",
    }
    escribir_atomico(ruta, json.dumps(cfg, indent=4, ensure_ascii=False) + "\n")
