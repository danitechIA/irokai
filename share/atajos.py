#!/usr/bin/env python3
"""Lee los atajos de Hyprland (Lua) y los imprime con una descripción en español.
Con --json: lista sin repetidos (si una tecla se define dos veces, manda la última) y por categorías."""
import json, re, sys

TECLAS = {"Return": "Enter", "Space": "Espacio", "CONTROL": "Ctrl", "SUPER": "Super", "SHIFT": "Shift", "ALT": "Alt",
          "mouse:272": "clic izq.", "mouse:273": "clic der.", "mouse_up": "rueda ↑", "mouse_down": "rueda ↓",
          "period": ".", "Minus": "-", "Plus": "+", "Escape": "Esc", "Print": "ImprPant", "code:82": "Num -",
          "code:86": "Num +", "Left": "←", "Right": "→", "Up": "↑", "Down": "↓", "masculine": "º", "grave": "`",
          "Super_L": "Super (soltar)", "XF86AudioRaiseVolume": "Vol +", "XF86AudioLowerVolume": "Vol -",
          "XF86AudioMute": "Silencio", "XF86AudioMicMute": "Micro", "XF86AudioPlay": "Play", "XF86AudioPause": "Pausa",
          "XF86AudioNext": "Siguiente", "XF86AudioPrev": "Anterior", "XF86MonBrightnessUp": "Brillo +",
          "XF86MonBrightnessDown": "Brillo -", "XF86KbdBrightnessUp": "Luz teclado +", "XF86KbdBrightnessDown": "Luz teclado -",
          "XF86KbdLightOnOff": "Luz teclado", "XF86Display": "Proyector"}
# (texto que aparece en la línea, descripción) — se usa la primera que coincida
DESC = [
    # (las teclas de Irokai que se ponen con «tomar(…)» sin comentario)
    ("grim -g", "Captura de una zona (se copia)"), ("captura-$(date", "Captura de toda la pantalla (se guarda)"),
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
CATS = [("Apps y sistema", ("terminal", "navegador")),   # (antes que «escritorio»: «Terminal (…escritorio)» salía en Escritorios)
        ("Ventanas", ("ventana", "maximizar", "pantalla completa", "flotante", "división", "foco", "minimizar", "recuperar", "cerrar")),
        ("Escritorios", ("escritorio", "monitor", "cajón")),
        ("Irokai", ("fondo", "estética", "irokai", "widget", "animaci", "modo ", "sonidos", "guía", "atajos", "pantallas", "luz nocturna", "claro")),
        ("Multimedia", ("volumen", "silenciar", "canción", "play", "brillo", "letras", "luz del teclado")),
        ("Capturas y herramientas", ("captura", "color", "grabar", "texto", "portapapeles", "emojis", "lupa")),
        ("Apps y sistema", ("",))]
def categoria(d):
    d = d.lower()
    return next(c for c, ks in CATS if any(k in d for k in ks))
SIN = "\0sin-tecla:"   # clave de los atajos quitados (no choca con ninguna tecla real)
vistos = {}
for path in rutas:
    try:
        lineas = open(path, encoding="utf-8").read().splitlines()
    except OSError:
        continue
    editable, quitado = path.endswith("irokai-atajos.lua"), ""   # los de Irokai se pueden cambiar desde el Centro (atajos_usuario.py)
    for l in lineas:
        u = re.match(r'\s*pcall\(hl\.unbind,\s*"([^"]+)"\)', l)   # un atajo quitado (en tus atajos): deja de salir
        if u and path.endswith("irokai-atajos-usuario.lua"):
            k = " + ".join(TECLAS.get(p.strip(), p.strip()) for p in u.group(1).split("+") if p.strip())
            antes = vistos.pop(k, None); quitado = u.group(1)
            if antes and JSON:   # quitado: sigue en la lista «sin tecla» para poder recuperarlo desde el Centro
                vistos[SIN + quitado] = (antes[0], quitado)
            continue
        # hl.bind(tecla, …) y tomar(tecla, orden) (las teclas de la base que Irokai cambia por las suyas)
        m = re.match(r'\s*hl\.bind\((.+?),\s*(hl\.dsp\.|function)', l) or re.match(r'\s*tomar\(([^,]+),\s*()', l)
        if not m:
            continue
        if re.search(r"--\s*\(oculto\)", l):   # atajos internos (soltar Super, la misma tecla en otro teclado): no salen en la chuleta
            continue
        k = re.sub(r'(mainMod|mod)\s*\.\.\s*"', '"SUPER', m.group(1))
        k = re.sub(r'\.\.\s*digitCode\((\d)\)', r'"\1"', k)
        k = re.sub(r'\.\.\s*digitCode\(key\)', '"1…9"', k)
        k = re.sub(r'\.\.\s*tecla\(i\)', '"1…9"', k)
        k = k.replace('"', '').replace('..', '').strip()
        crudo = k
        k = " + ".join(TECLAS.get(p.strip(), p.strip()) for p in k.split("+") if p.strip())
        # el comentario va tras el «)» de la llamada: un «--» dentro de la orden («kitty --hold», «uwsm app --») no lo es
        com = re.search(r'\)\s*--\s*(.+)$', l)
        if com:
            d = com.group(1).strip()
            d = d[0].upper() + d[1:]
        else:
            d = next((t for clave, t in DESC if clave in l), l.strip())
        # la misma tecla al tocar y al mantener (Super + N): las dos cosas, no solo la última
        if JSON and "long_press" in l and k in vistos and vistos[k][0] != d:
            d = vistos[k][0].replace(" (toque)", "") + " · mantén: " + d.replace(" (mantener)", "").lower()
        if JSON:
            if path.endswith("irokai-atajos-usuario.lua"): vistos.pop(SIN + quitado, None)   # cambiado de tecla, no quitado
            vistos.pop(k, None); vistos[k] = (d, quitado if path.endswith("irokai-atajos-usuario.lua")   # cambiado: se edita por su tecla de Irokai
                                         else crudo if (editable and re.match(r'\s*hl\.bind\(mod \.\. "', l)) else "")
        else:
            print(f"{k:<30} {d}")
if JSON:
    FLECHA = {"←": "a la izquierda", "→": "a la derecha", "↑": "arriba", "↓": "abajo"}
    def concreta(k, d):   # «Mover el foco» ×4 o «… monitor N» ×3 no decían cuál era cuál: se añade la dirección o el número
        ult = k.split(" + ")[-1]
        if ult in FLECHA and d in ("Mover el foco", "Mover la ventana"): return f"{d} {FLECHA[ult]}"
        if re.fullmatch(r"\d", ult) and re.search(r"\bN\b", d): return re.sub(r"\bN\b", ult, d)
        return d
    print(json.dumps([{"k": "Sin tecla" if k.startswith(SIN) else k, "d": concreta(k, d), "c": categoria(d), "r": r} for k, (d, r) in vistos.items()],
                     ensure_ascii=False))
