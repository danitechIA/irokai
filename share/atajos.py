#!/usr/bin/env python3
"""Reads Hyprland's keybinds (Lua) and prints them with a Spanish description.
With --json: a list without duplicates (if a key is bound twice, the last one wins), grouped by category.
In niri, sway, labwc and Wayfire, the keys Irokai sets there (compositores.py), not Hyprland's."""
import json, os, re, sys
from pathlib import Path

TECLAS = {"Return": "Enter", "Space": "Espacio", "CONTROL": "Ctrl", "SUPER": "Super", "SHIFT": "Shift", "ALT": "Alt",
          "mouse:272": "clic izq.", "mouse:273": "clic der.", "mouse_up": "rueda ↑", "mouse_down": "rueda ↓",
          "period": ".", "Minus": "-", "Plus": "+", "Escape": "Esc", "Print": "ImprPant", "code:82": "Num -",
          "code:86": "Num +", "Left": "←", "Right": "→", "Up": "↑", "Down": "↓", "masculine": "º", "grave": "`",
          "Super_L": "Super (soltar)", "XF86AudioRaiseVolume": "Vol +", "XF86AudioLowerVolume": "Vol -",
          "XF86AudioMute": "Silencio", "XF86AudioMicMute": "Micro", "XF86AudioPlay": "Play", "XF86AudioPause": "Pausa",
          "XF86AudioNext": "Siguiente", "XF86AudioPrev": "Anterior", "XF86MonBrightnessUp": "Brillo +",
          "XF86MonBrightnessDown": "Brillo -", "XF86KbdBrightnessUp": "Luz teclado +", "XF86KbdBrightnessDown": "Luz teclado -",
          "XF86KbdLightOnOff": "Luz teclado", "XF86Display": "Proyector"}
# (text found in the line, description): the first match wins
DESC = [
    # (Irokai keys set with "tomar(…)" and no comment)
    ("5%+", "Subir volumen"), ("5%-", "Bajar volumen"), ("set-mute @DEFAULT_AUDIO_SINK@", "Silenciar"),
    ("set-mute @DEFAULT_AUDIO_SOURCE@", "Silenciar micrófono"), ("musica alternar", "Play / pausa"),
    ("musica siguiente", "Siguiente canción"), ("musica anterior", "Canción anterior"), ("brillo +", "Subir brillo"),
    ("brillo -", "Bajar brillo"), ("teclado +", "Subir la luz del teclado"), ("teclado -", "Bajar la luz del teclado"),
    ("teclado alternar", "Luz del teclado sí / no"),
    ("hyprctl kill", "Matar una ventana colgada (haz clic en ella)"), ("window.close", "Cerrar la ventana"),
    ("float({ action", "Ventana flotante ⇄ mosaico"), ("fullscreen({ mode = 1", "Maximizar"),
    ("fullscreen()", "Pantalla completa"), ("togglesplit", "Girar la división"), ("cycle_next", "Siguiente ventana"),
    ("window-switcher", "Selector de ventanas"), ("window.move({ direction", "Mover la ventana"),
    ("window.move({ monitor = MONITOR", "Mandar la ventana al monitor N"), ("window.move({ monitor", "Mandar la ventana a otro monitor"),
    ("follow = false", "Mandar la ventana al escritorio N (sin ir)"), ('workspace = "m~"', "Mandar la ventana al escritorio N"),
    ('workspace = "special"', "Guardar la ventana en el cajón"), ("window.move({ workspace", "Mandar la ventana al escritorio de al lado"),
    ("window.drag", "Mover la ventana con el ratón"), ("window.resize", "Cambiar el tamaño con el ratón"),
    ("zoomfunction(-", "Lupa: alejar"), ("zoomfunction(", "Lupa: acercar"), ("-e btop", "Monitor del sistema (btop)"),
    ("TERMINAL", "Terminal"), ("FILE_MANAGER", "Archivos"), ("EDITOR", "Editor de texto"), ("CALCULATOR", "Calculadora"),
    ("BROWSER", "Navegador"), ("settings-toggle", "Ajustes de Noctalia"), ("control-center notifications", "Notificaciones"),
    ("control-center", "Centro de control (wifi, sonido…)"), ("launcher /emo", "Emojis"), ("launcher", "Lanzador de apps"),
    ("session lock", "Bloquear la pantalla"), ("panel-toggle session", "Apagar / reiniciar / cerrar sesión"),
    ("volume-up", "Subir volumen"), ("volume-down", "Bajar volumen"), ("volume-mute", "Silenciar"),
    ("mic-mute", "Silenciar micrófono"), ("media toggle", "Play / pausa"), ("media next", "Siguiente canción"),
    ("media previous", "Canción anterior"), ("brightness-up", "Subir brillo"), ("brightness-down", "Bajar brillo"),
    ("hyprpicker", "Cuentagotas: copiar un color"), ("screenshot-region", "Captura de una zona"),
    ("screenshot-fullscreen", "Captura de toda la pantalla"), ("panel-toggle wallpaper", "Panel de fondos"),
    ("panel-toggle clipboard", "Historial del portapapeles"), ("focus({ monitor", "Ir al monitor N"),
    ("focus({ workspace = i", "Ir al escritorio N"), ('focus({ workspace = "m~"', "Ir al escritorio N de este monitor"),
    ('"m+1"', "Escritorio siguiente"), ('"m-1"', "Escritorio anterior"), ("emptym", "Ir a un escritorio vacío"),
    ("toggle_special", "Mostrar / ocultar el cajón"), ("focus({ direction", "Mover el foco"),
]

JSON = "--json" in sys.argv
rutas = [a for a in sys.argv[1:] if a != "--json"]
CATS = [("Irokai", ("siguiente look", "escritorio entero", "cerrar el panel")), ("Apps y sistema", ("terminal", "navegador", "editor de texto")),   # (before "escritorio": "Terminal (…escritorio)" ended up under Workspaces)
        ("Ventanas", ("ventana", "maximizar", "pantalla completa", "flotante", "división", "foco", "minimizar", "recuperar", "cerrar")),
        ("Escritorios", ("escritorio", "monitor", "cajón")),
        ("Irokai", ("fondo", "estética", "irokai", "widget", "animaci", "modo ", "sonidos", "guía", "atajos", "pantallas", "luz nocturna", "claro")),
        ("Multimedia", ("volumen", "silenciar", "canción", "play", "reproducir", "brillo", "letras", "luz del teclado")),
        ("Capturas y herramientas", ("captura", "color", "grabar", "texto", "portapapeles", "emojis", "lupa")),
        ("Apps y sistema", ("",))]
def categoria(d):
    d = d.lower()
    return next(c for c, ks in CATS if any(k in d for k in ks))
def otro_compositor():
    """niri, sway, labwc or wayfire if that's what is running; "otro" in one where Irokai sets no keys; "" in Hyprland or outside a session."""
    e = os.environ
    if e.get("HYPRLAND_INSTANCE_SIGNATURE"): return ""
    d = e.get("XDG_CURRENT_DESKTOP", "").lower()
    c = next((x for x in ("niri", "sway", "labwc", "wayfire") if x in d), "") or ("niri" if e.get("NIRI_SOCKET") else "sway" if e.get("SWAYSOCK") else "")
    return c or ("otro" if e.get("WAYLAND_DISPLAY") and d and "hyprland" not in d else "")
def de_compositor():
    sys.path.insert(0, str(Path(__file__).resolve().parent))
    import compositores as C
    n, r = {"super": "Super", "alt": "Alt", "ctrl": "Ctrl", "shift": "Shift"}, []
    for m, k, _, d in C.ATAJOS:
        k = {"space": "Espacio"}.get(k) or TECLAS.get(k) or (k.upper() if len(k) == 1 else k)
        r.append((" + ".join(C.mods(m, n) + [k]), d))
    return r
OTRO = otro_compositor()
if OTRO:
    lista = [] if OTRO == "otro" else de_compositor()
    if JSON: print(json.dumps([{"k": k, "d": d, "c": categoria(d), "r": ""} for k, d in lista], ensure_ascii=False))
    else: print("\n".join(f"{k:<30} {d}" for k, d in lista))
    sys.exit()
SIN = "\0sin-tecla:"   # key for removed binds (can't clash with a real key)
vistos = {}
for path in rutas:
    try:
        lineas = open(path, encoding="utf-8").read().splitlines()
    except OSError:
        continue
    editable, quitado = path.endswith("irokai-atajos.lua"), ""   # Irokai's own binds can be changed from the Centre (atajos_usuario.py)
    for l in lineas:
        u = re.match(r'\s*pcall\(hl\.unbind,\s*"([^"]+)"\)', l)   # a bind you removed: no longer listed
        if u and path.endswith("irokai-atajos-usuario.lua"):
            k = " + ".join(TECLAS.get(p.strip(), p.strip()) for p in u.group(1).split("+") if p.strip())
            antes = vistos.pop(k, None); quitado = u.group(1)
            if antes and JSON:   # removed: stays in the "no key" list so it can be restored from the Centre
                vistos[SIN + quitado] = (antes[0], quitado)
            continue
        # hl.bind(key, …) and tomar(key, command) (base keys that Irokai replaces with its own)
        m = re.match(r'\s*hl\.bind\((.+?),\s*(hl\.dsp\.|function)', l) or re.match(r'\s*tomar\(([^,]+),\s*()', l)
        if not m:
            continue
        if re.search(r"--\s*\(oculto\)", l):   # internal binds (Super release, the same key on another layout): not shown in the cheat sheet
            continue
        k = re.sub(r'(mainMod|mod)\s*\.\.\s*"', '"SUPER', m.group(1))
        k = re.sub(r'\.\.\s*digitCode\((\d)\)', r'"\1"', k)
        k = re.sub(r'\.\.\s*digitCode\(key\)', '"1…9"', k)
        k = re.sub(r'\.\.\s*tecla\(i\)', '"1…9"', k)
        k = k.replace('"', '').replace('..', '').strip()
        crudo = k
        k = " + ".join(TECLAS.get(p.strip(), p.strip()) for p in k.split("+") if p.strip())
        # the comment goes after the call's ")": a "--" inside the command ("kitty --hold", "uwsm app --") isn't one
        com = re.search(r'\)\s*--\s*(.+)$', l)
        if com:
            d = com.group(1).strip()
            d = d[0].upper() + d[1:]
        else:
            d = next((t for clave, t in DESC if clave in l), l.strip())
        # the same key on tap and on hold (Super + N): show both, not just the last
        if JSON and "long_press" in l and k in vistos and vistos[k][0] != d:
            d = vistos[k][0].replace(" (toque)", "") + " · mantén: " + d.replace(" (mantener)", "").lower()
        if JSON:
            if path.endswith("irokai-atajos-usuario.lua"): vistos.pop(SIN + quitado, None)   # moved to another key, not removed
            vistos.pop(k, None); vistos[k] = (d, quitado if path.endswith("irokai-atajos-usuario.lua")   # changed: edited through its Irokai key
                                         else crudo if (editable and re.match(r'\s*hl\.bind\(mod \.\. "', l)) else "")
        else:
            print(f"{k:<30} {d}")
if JSON:
    FLECHA = {"←": "a la izquierda", "→": "a la derecha", "↑": "arriba", "↓": "abajo"}
    def concreta(k, d):   # "Mover el foco" ×4 or "… monitor N" ×3 didn't say which was which: add the direction or the number
        ult = k.split(" + ")[-1]
        if ult in FLECHA and d in ("Mover el foco", "Mover la ventana"): return f"{d} {FLECHA[ult]}"
        if re.fullmatch(r"\d", ult) and re.search(r"\bN\b", d): return re.sub(r"\bN\b", ult, d)
        return d
    print(json.dumps([{"k": "Sin tecla" if k.startswith(SIN) else k, "d": concreta(k, d), "c": categoria(d), "r": r} for k, (d, r) in vistos.items()],
                     ensure_ascii=False))
