#!/usr/bin/env python3
"""Prueba de contrato: comprueba que Hyprland y Quickshell siguen ofreciendo todo lo que usa Irokai.

Irokai depende de piezas de otros (API Lua de Hyprland, comandos de Noctalia, su plugin y sus rutas).
Cuando CachyOS las actualiza, esto dice en segundos qué ha cambiado, antes de que lo note quien lo usa.
Uso: contrato.py [--breve] [--json]       (código de salida 1 si algo falla)
Lo usan «irokai _prueba-contrato», el diagnóstico y el autor al publicar.
"""
import json, os, re, subprocess, sys, tempfile

BREVE = "--breve" in sys.argv
JSON = "--json" in sys.argv

# Lo que usa Irokai (se mantiene a mano: si añades un «noctalia msg X» o un «hl.Y», añádelo aquí).
NOCTALIA_MSG = """color-scheme-get color-scheme-set config-reload desktop-widgets-hide desktop-widgets-show
desktop-widgets-toggle-edit dock-reload nightlight-force-toggle notification-dnd-set panel-close panel-open
panel-toggle plugin plugins power-set theme-mode-toggle wallpaper-get wallpaper-set""".split()
HL_FUNCIONES = """animation bind config curve exec_cmd layer_rule monitor on unbind window_rule env
timer get_windows get_monitors
dsp.exec_cmd dsp.focus dsp.window.move dsp.window.close dsp.workspace.toggle_special""".split()
MONITOR_CAMPOS = ["name", "width", "height", "refreshRate", "availableModes", "disabled", "mirrorOf", "activeWorkspace"]
# claves de configuración de Noctalia que pone Irokai ([idle]: apagar pantalla y bloquear por inactividad)
NOCTALIA_CLAVES = ["behavior_order", "pre_action_fade_seconds", "locked_timeout", "screen_off", "lock_and_suspend", "resume_command"]
PLANTILLAS = ["/usr/share/noctalia/assets/templates/hyprland/hyprland.lua"]

resultados = []
def anota(ok, que, detalle=""):
    resultados.append({"ok": bool(ok), "que": que, "detalle": detalle})

def run(*cmd, timeout=8):
    try:
        r = subprocess.run(cmd, capture_output=True, text=True, timeout=timeout)
        return r.returncode, r.stdout + r.stderr
    except (OSError, subprocess.TimeoutExpired) as e:
        return 127, str(e)

# ── Quickshell (Irokai Shell, el escritorio de Irokai 3) ──
MODULOS_QML = """Quickshell Quickshell.Io Quickshell.Wayland Quickshell.Hyprland Quickshell.Widgets Quickshell.Bluetooth
Quickshell.Services.Pipewire Quickshell.Services.Mpris Quickshell.Services.Notifications Quickshell.Services.SystemTray
Quickshell.Services.UPower Quickshell.Services.Pam QtQuick QtQuick.Layouts QtQuick.Controls QtQuick.Shapes QtQuick.Effects""".split()
TIPOS_QML = ["PanelWindow", "WlSessionLock", "IdleMonitor", "IdleInhibitor", "ScreencopyView", "IpcHandler", "FileView", "JsonAdapter",
             "NotificationServer", "PamContext", "MultiEffect", "Shape", "ShapePath"]
rc, ver = run("qs", "--version")
if rc != 0:
    anota(False, "Quickshell instalado", "falta el programa qs (paquete quickshell)")
else:
    anota(True, "Quickshell " + (re.findall(r"\d+\.\d+\.\d+", ver) or ["?"])[0])
    # cada módulo y tipo que usa el shell tiene que poder cargarse (si Quickshell cambia un nombre, falla aquí)
    if os.environ.get("WAYLAND_DISPLAY"):
        with tempfile.TemporaryDirectory() as d:
            usos = "\n".join(f"    property var _t{i}: typeof({t})" for i, t in enumerate(["Qt"]))
            open(os.path.join(d, "shell.qml"), "w").write("\n".join(f"import {m}" for m in MODULOS_QML) +
                "\nShellRoot {\n    Component.onCompleted: Qt.callLater(Qt.quit)\n}\n")
            rc, txt = run("qs", "-p", d, timeout=15)
            malos = [l for l in txt.splitlines() if "ERROR" in l or "not installed" in l or "unavailable" in l]
            anota(not malos, f"Módulos QML de Irokai Shell ({len(MODULOS_QML)})", "; ".join(malos)[:220])
        tipos = open("/usr/lib/qt6/qml/Quickshell/quickshell-core.qmltypes", errors="ignore").read() if os.path.exists("/usr/lib/qt6/qml/Quickshell/quickshell-core.qmltypes") else ""
        todo = ""
        for raiz, _, archivos in os.walk("/usr/lib/qt6/qml"):
            for a in archivos:
                if a.endswith(".qmltypes") and ("Quickshell" in raiz or "QtQuick" in raiz):
                    todo += open(os.path.join(raiz, a), errors="ignore").read()
        faltan = [t for t in TIPOS_QML if f'"{t}"' not in todo and f"/{t} " not in todo and f'::{t}"' not in todo]
        anota(not faltan, f"Tipos QML que usa el shell ({len(TIPOS_QML)})", "faltan: " + ", ".join(faltan) if faltan else "")
    else:
        anota(True, "Módulos QML (sin sesión gráfica: no se comprueban)")
# Motor de colores: paleta Material desde una imagen
with tempfile.TemporaryDirectory() as d:
    img, out = os.path.join(d, "p.png"), os.path.join(d, "p.json")
    run("magick", "-size", "64x64", "gradient:#c03050-#203060", img)
    rc, txt = run(sys.executable, os.path.join(os.path.dirname(os.path.abspath(__file__)), "paleta_m3.py"), img, "-o", out, timeout=30)
    try:
        p = json.load(open(out)); ok = all(k in p for k in ("primary", "surface_container", "on_surface", "terminal_normal_red"))
    except Exception:
        ok = False
    anota(ok, "Motor de colores (" + (txt.strip().splitlines() or ["?"])[-1] + ")", "" if ok else txt.strip()[:160])
anota(os.path.exists(os.path.join(os.path.dirname(os.path.abspath(__file__)), "plantillas", "hyprland.lua")), "Plantilla de colores de Hyprland")

# ── Hyprland ──
rc, ver = run("hyprctl", "version", "-j")
if rc != 0:
    anota(False, "Hyprland responde", ver.strip()[:120])
else:
    rc, err = run("hyprctl", "configerrors")
    err = "\n".join(l for l in err.splitlines() if l.strip())
    anota(not err, "Configuración de Hyprland sin errores", err[:200])
    faltan = []
    for f in HL_FUNCIONES:
        rc, txt = run("hyprctl", "eval", f'if type(hl.{f}) ~= "function" then error("no") end')
        if txt.strip() != "ok": faltan.append("hl." + f)
    anota(not faltan, f"API Lua de Hyprland ({len(HL_FUNCIONES)} funciones)", "faltan: " + ", ".join(faltan) if faltan else "")
    rc, txt = run("hyprctl", "eval", 'local f = io.open("/proc/version"); if not f then error("no") end; f:close()')
    anota(txt.strip() == "ok", "Lua de Hyprland puede leer archivos (cable en «solo externa»)")
    rc, mon = run("hyprctl", "monitors", "all", "-j")
    try:
        m = json.loads(mon); faltan = [c for c in MONITOR_CAMPOS if m and c not in m[0]]
        anota(m and not faltan, "Datos de monitores (hyprctl monitors -j)", "faltan: " + ", ".join(faltan) if faltan else "")
    except Exception as e:
        anota(False, "Datos de monitores (hyprctl monitors -j)", str(e)[:120])

# ── Programas de los que depende ──
for prog in ["mpvpaper", "kitty", "fastfetch", "ffmpeg", "magick", "wf-recorder", "grim", "slurp", "wl-copy", "cava"]:
    rc, _ = run("sh", "-c", f"command -v {prog}")
    anota(rc == 0, f"Programa {prog}")

malos = [r for r in resultados if not r["ok"]]
if JSON:
    print(json.dumps({"ok": not malos, "resultados": resultados}, ensure_ascii=False))
else:
    for r in resultados:
        if BREVE and r["ok"]: continue
        print(("  ✔ " if r["ok"] else "  ✘ ") + r["que"] + (f" · {r['detalle']}" if r["detalle"] else ""))
    if not BREVE or malos:
        print(f"\n  {'Todo el contrato se cumple' if not malos else f'{len(malos)} punto(s) han cambiado'} "
              f"({len(resultados) - len(malos)}/{len(resultados)})")
sys.exit(1 if malos else 0)
