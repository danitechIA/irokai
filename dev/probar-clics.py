#!/usr/bin/env python3
"""Clic de verdad (ydotool) en CADA cosa pulsable de una superficie de Irokai Shell: un panel, la barra o el dock.
Lista lo pulsable con el IPC pruebaUI (servicios/PruebaUI.qml), hace clic en el centro de cada elemento y comprueba:
errores en el registro, avisos de error, qué se abrió; si el clic cambió un estado (wifi, bluetooth, volumen, modo,
ajustes…), vuelve a pulsar y comprueba que vuelve. Lo peligroso (apagar, cerrar sesión, bloquear…) no se pulsa.
Necesita ydotoold en marcha (systemctl --user start ydotool). Uso:
  dev/probar-clics.py panel <nombre> [argumento]    ·    dev/probar-clics.py barra    ·    dev/probar-clics.py dock
  [--salida carpeta] [--solo texto]"""
import hashlib, json, os, re, subprocess, sys, time

A = [a for a in sys.argv[1:]]
SALIDA = A[A.index("--salida") + 1] if "--salida" in A else "/tmp/probar-clics"
SOLO = A[A.index("--solo") + 1] if "--solo" in A else ""
SIN = re.compile(A[A.index("--sin") + 1]) if "--sin" in A else None     # lo que no se pulsa en esta prueba (redes wifi, dispositivos…)
A = [a for i, a in enumerate(A) if a not in ("--salida", "--solo", "--sin") and (i == 0 or A[i - 1] not in ("--salida", "--solo", "--sin"))]
SUP = A[0]; PANEL = A[1] if len(A) > 1 else ""; ARG = A[2] if len(A) > 2 else ""
os.makedirs(SALIDA, exist_ok=True)
HOME = os.path.expanduser("~"); NOTIF = HOME + "/.cache/irokai/notificaciones.json"
# (también los nombres de iconos Material de las formas «tarjetas»/«isla»: el 07/12/2026 «lock» bloqueó la pantalla del escritorio real en una prueba)
PELIGRO = re.compile(r"^lock$|^lock_|power_settings_new|^power$|logout|restart_alt|mode_standby|^bedtime_off$|apagar|reiniciar|cerrar sesi|suspender|hibernar|bloquear|󰐥|󰜉|󰍃|󰒲|󰌾|restablec|de f[aá]brica|desinstal|"
                     r"borrar todo|vaciar|comprar|licencia|contrase|forzar|matar|cerrar todas", re.I)


def sh(*c, t=15):
    return subprocess.run(list(c), capture_output=True, text=True, timeout=t).stdout.strip()


def qs(*a):
    return sh("qs", "-c", "irokai", "ipc", "call", *a)


def log_lineas():
    p = sh("pgrep", "-f", "qs -c irokai").split()[0]
    return subprocess.run(["qs", "log", os.path.realpath(f"/run/user/{os.getuid()}/quickshell/by-pid/{p}/log.qslog")],
                          capture_output=True, text=True).stdout.splitlines()


def errores(desde):
    return [re.sub(r"\x1b\[[0-9;]*m", "", l)[:180] for l in log_lineas()[desde:]
            if re.search(r"ERROR|TypeError|ReferenceError|is not defined|Cannot read", l) and "built against" not in l]


def avisos(t0):
    try: l = json.load(open(NOTIF))
    except Exception: return []
    return [(n.get("titulo") or "") + " · " + (n.get("cuerpo") or "")[:80] for n in l if n["hora"] / 1000 > t0 and
            (n.get("app") == "UWSM" or re.search(r"No se pudo|not found|error|sin licencia", (n.get("titulo") or "") + (n.get("cuerpo") or ""), re.I))]


def estado():
    """Lo que un clic puede cambiar y hay que devolver."""
    e = {}
    e["salida"] = sh("sh", "-c", "pactl get-default-sink 2>/dev/null"); e["entrada"] = sh("sh", "-c", "pactl get-default-source 2>/dev/null")
    e["vol"] = sh("wpctl", "get-volume", "@DEFAULT_AUDIO_SINK@"); e["mic"] = sh("wpctl", "get-volume", "@DEFAULT_AUDIO_SOURCE@")
    e["brillo"] = sh("brightnessctl", "-m").split(",")[2] if sh("brightnessctl", "-m") else ""
    e["wifi"] = sh("nmcli", "radio", "wifi")
    e["bt"] = sh("sh", "-c", "bluetoothctl show 2>/dev/null | grep -m1 Powered")
    e["modo"] = open(HOME + "/.local/state/irokai/modo").read().strip() if os.path.exists(HOME + "/.local/state/irokai/modo") else ""
    e["conf"] = hashlib.md5(open(HOME + "/.config/irokai/irokai.conf", "rb").read()).hexdigest()
    try:
        a = json.load(open(HOME + "/.config/irokai/shell.json")); e["ajustes"] = hashlib.md5(json.dumps(a, sort_keys=True).encode()).hexdigest()
    except Exception: e["ajustes"] = ""
    e["fondo"] = open(HOME + "/.local/state/irokai/fondo").read().strip()
    # lo que se ve de verdad (no solo el ajuste): luz nocturna en pantalla, cafeína, silencios, luz del teclado
    e["tema"] = "claro" if os.path.exists(HOME + "/.local/state/irokai/.claro") else "oscuro"
    e["luz"] = "si" if "filtro.frag" in sh("hyprctl", "getoption", "decoration:screen_shader") else "no"
    e["cafeina"] = "si" if "irokai-cafeina" in sh("hyprctl", "layers") else "no"
    e["silencio"] = ("MUTED" in e["vol"], "MUTED" in e["mic"])
    e["teclado"] = sh("sh", "-c", "brightnessctl -m -c leds -l 2>/dev/null | grep -m1 kbd_backlight | cut -d, -f3")
    return e


def ventanas():
    return {c["address"] for c in json.loads(sh("hyprctl", "clients", "-j") or "[]")}


def pantalla_de(x, y):
    ms = json.loads(sh("hyprctl", "monitors", "-j") or "[]")
    for m in ms:
        if m["x"] <= x < m["x"] + m["width"] and m["y"] <= y < m["y"] + m["height"]: return m
    return next((m for m in ms if m["focused"]), ms[0])


def foto(x, y):
    """La pantalla donde está x, pequeña (para ver si un clic cambió algo)."""
    from PIL import Image
    import io
    # la pantalla que contiene el punto (antes daba por hecho dos pantallas lado a lado de 1920: con una encima de la
    # otra, la foto salía de la pantalla equivocada y «el clic no cambió nada» no valía)
    m = pantalla_de(x, y)
    png = subprocess.run(["grim", "-g", f"{m['x']},{m['y']} {m['width']}x{m['height']}", "-s", "0.25", "-"], capture_output=True).stdout
    return Image.open(io.BytesIO(png)).convert("L")


def cambio_visible(a, b):
    from PIL import ImageChops
    d = ImageChops.difference(a, b).point(lambda v: 255 if v > 24 else 0)
    return d.histogram()[255]                          # píxeles que cambiaron (de 480×270)


def mover(x, y):
    for _ in range(3):
        cx, cy = (int(v) for v in sh("hyprctl", "cursorpos").replace(",", " ").split())
        if (cx, cy) == (x, y): break
        sh("ydotool", "mousemove", "-x", str(x - cx), "-y", str(y - cy)); time.sleep(0.05)


def clic(x, y):
    # desde donde está el cursor, sin pasar por la esquina de la otra pantalla (tras ese salto Hyprland tarda en dar el
    # foco a la capa y el clic se perdía); y si no llega exacto, una segunda corrección
    for _ in range(3):
        cx, cy = (int(v) for v in sh("hyprctl", "cursorpos").replace(",", " ").split())
        if (cx, cy) == (x, y): break
        sh("ydotool", "mousemove", "-x", str(x - cx), "-y", str(y - cy)); time.sleep(0.05)
    # pulsar y soltar con 60 ms entre medias, como una mano: el «click 0xC0» de ydotool (las dos a la vez) se pierde
    # a veces; y tras saltar de pantalla el cursor, Hyprland tarda ~0,3 s en dar el foco a la capa (antes 0,15 s: clics perdidos)
    time.sleep(0.45); sh("ydotool", "click", "0x40"); time.sleep(0.06); sh("ydotool", "click", "0x80")


def preparar():
    if SUP != "panel" and qs("panel", "estado"):            # barra/dock: sin paneles abiertos (el clic solo cerraría el panel)
        qs("panel", "cerrar"); time.sleep(0.6)
    if SUP == "panel" and qs("panel", "estado") != PANEL:
        qs("panel", "abrir", PANEL, ARG); time.sleep(1.3)


def donde():
    return {c["address"]: c["workspace"].get("name", "") for c in json.loads(sh("hyprctl", "clients", "-j") or "[]")}


def devolver_ventanas(d0):
    """Una ventana que el clic minimizó o mandó a otro escritorio (clic en la app ya enfocada del dock) vuelve a su sitio."""
    for a, ws in donde().items():
        if a in d0 and d0[a] != ws and not d0[a].startswith("special"):
            sh("hyprctl", "eval", f'hl.dispatch(hl.dsp.window.move({{ workspace = "{d0[a]}", window = "address:{a}", follow = false }}))')


def limpiar(antes):
    for p in ("slurp", "hyprpicker"): subprocess.run(["pkill", "-x", p])
    # fondos que creó «Generar» durante la prueba
    g = os.path.join(sh("xdg-user-dir", "PICTURES") or HOME + "/Imágenes", "Wallpapers", "irokai-generados")
    if os.path.isdir(g):
        for f in os.listdir(g):
            if time.time() - os.path.getmtime(os.path.join(g, f)) < 30: os.remove(os.path.join(g, f))
    if subprocess.run(["pgrep", "-x", "wf-recorder"], capture_output=True).returncode == 0:
        subprocess.run([HOME + "/.local/bin/irokai", "grabar"], capture_output=True, timeout=20)
    for a in ventanas() - antes:
        subprocess.run(["hyprctl", "eval", f'hl.dispatch(hl.dsp.window.close({{ window = "address:{a}" }}))'], capture_output=True)


def devolver(e0):
    """Volumen, micro y brillo los devuelve a mano si un deslizador los movió."""
    num = lambda s: re.search(r"[\d.]+", s).group(0) if re.search(r"[\d.]+", s) else None
    if e0["vol"] and num(e0["vol"]): sh("wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", num(e0["vol"]))
    sh("wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "1" if "MUTED" in e0["vol"] else "0")
    if e0["mic"] and num(e0["mic"]): sh("wpctl", "set-volume", "@DEFAULT_AUDIO_SOURCE@", num(e0["mic"]))
    sh("wpctl", "set-mute", "@DEFAULT_AUDIO_SOURCE@", "1" if "MUTED" in e0["mic"] else "0")
    if e0["brillo"]: sh("brightnessctl", "-q", "set", e0["brillo"])
    if e0.get("teclado"): sh("sh", "-c", "d=$(brightnessctl -m -c leds -l | grep -m1 kbd_backlight | cut -d, -f1); brightnessctl -q -d \"$d\" set " + e0["teclado"])
    if e0.get("salida"): sh("pactl", "set-default-sink", e0["salida"])        # (Sonido → salida: vuelve la que tenías)
    if e0.get("entrada"): sh("pactl", "set-default-source", e0["entrada"])
    if e0.get("tema") and estado()["tema"] != e0["tema"]: sh(HOME + "/.local/bin/irokai", "tema", e0["tema"], t=60)
    # fondo (el aleatorio de la rueda o del Centro): vuelve el tuyo, con su estética. Antes, que acabe lo que sigue en
    # marcha: una estética pone su fondo unos segundos después y pisaba el devuelto (04/12/2026)
    fin = time.time() + 20
    while time.time() < fin and subprocess.run(["pgrep", "-f", r"bin/irokai (estilo|fondo|tema|_aplicar)"], capture_output=True).returncode == 0:
        time.sleep(0.5)
    if e0.get("fondo") and open(HOME + "/.local/state/irokai/fondo").read().strip() != e0["fondo"]:
        sh(HOME + "/.local/bin/irokai", "fondo", e0["fondo"], t=60)


def quieto(base, seg=12):
    """Espera a que el estado sea el del principio (sin contar volumen, micro y brillo, que devuelve devolver())."""
    fin = time.time() + seg
    while time.time() < fin:
        e = estado()
        if all(e[k] == base[k] for k in base if k not in ("vol", "mic", "brillo")): return True
        time.sleep(0.5)
    return False


def copia():
    """Tus ajustes, para dejarlos como estaban al acabar (en el Centro cada clic cambia algo)."""
    t = os.path.join(SALIDA, "copia-ajustes.tar.gz")
    subprocess.run(["tar", "czf", t, "-C", HOME, ".config/irokai", ".local/state/irokai/fondo", ".local/state/irokai/estilo",
                    ".local/state/irokai/modo"], capture_output=True)
    return t


def ajustes_en_memoria():
    """Todos los ajustes del escritorio tal como los tiene EN MEMORIA (ajuste lista): clave → valor en JSON."""
    r = subprocess.run(["qs", "-c", "irokai", "ipc", "call", "ajuste", "lista"], capture_output=True, text=True, timeout=15).stdout
    return dict(l.split("=", 1) for l in r.splitlines() if "=" in l)


AJUSTES0 = {}


def devolver_ajustes():
    """Cada ajuste que la prueba cambió vuelve a su valor POR EL ESCRITORIO (ajuste poner) y se comprueba. Copiar encima el
    shell.json no bastaba: si el último clic dejaba un guardado pendiente, el escritorio lo escribía después y se quedaba
    el valor de la prueba (04/12/2026: «Barra en islas» apagada tras probar la pestaña Barra)."""
    if not AJUSTES0: return []
    time.sleep(1.2)                                    # (que acabe el guardado pendiente del último clic)
    malos = []
    for _ in range(3):
        ahora = ajustes_en_memoria()
        malos = [k for k, v in AJUSTES0.items() if ahora.get(k) != v]
        if not malos: return []
        for k in malos:
            subprocess.run(["qs", "-c", "irokai", "ipc", "call", "ajuste", "poner", k, AJUSTES0[k]], capture_output=True, timeout=15)
        time.sleep(0.8)
    return malos


def restaurar(t, base):
    e = estado()
    sin_devolver = devolver_ajustes()
    if sin_devolver: print("⚠ no se pudieron devolver:", sin_devolver, flush=True)
    if e["conf"] == base["conf"] and e["ajustes"] == base["ajustes"] and e["fondo"] == base["fondo"] and not sin_devolver: return
    subprocess.run(["tar", "xzf", t, "-C", HOME], capture_output=True)
    I = HOME + "/.local/bin/irokai"
    # se leen los tres ANTES de aplicar nada: «irokai estilo» pone un fondo de su estética y pisaba el archivo del fondo
    # guardado (04/12/2026: tras la prueba quedaba otro fondo)
    vals = [(a, open(HOME + "/.local/state/irokai/" + a).read().strip()) for a in ("modo", "estilo", "fondo")
            if os.path.exists(HOME + "/.local/state/irokai/" + a)]
    for a, v in vals: subprocess.run([I, a, v], capture_output=True, timeout=60)
    subprocess.run(["hyprctl", "reload"], capture_output=True)
    quedan = devolver_ajustes()                          # (y otra vez tras copiar los archivos: se comprueba, no se supone)
    print("(ajustes devueltos a como estaban)" if not quedan else f"⚠ ajustes SIN devolver: {quedan}", flush=True)


def main():
    preparar()
    base = estado(); tar = copia(); AJUSTES0.update(ajustes_en_memoria())
    escritorio = json.loads(sh("hyprctl", "activeworkspace", "-j") or "{}").get("id")    # para volver a él al acabar
    lista = json.loads(qs("pruebaUI", "elementos", SUP) or "[]")
    # mismo sitio = mismo botón (el Boton y su MouseArea): se queda el que tiene nombre; fuera el fondo (clic fuera = cerrar)
    # y los contenedores grandes sin nombre
    por_sitio = {}
    for el in lista:
        if el["w"] * el["h"] > 0.6 * 1920 * 1080: continue          # el fondo del panel (clic fuera = cerrar)
        if el["clase"] == "QQuickMouseArea" and el["w"] * el["h"] > 150000: continue   # la tarjeta entera (no hace nada, a propósito)
        k2 = (el["x"], el["y"])
        if k2 not in por_sitio or (el["texto"] and not por_sitio[k2]["texto"]): por_sitio[k2] = el
    lista = list(por_sitio.values())
    vistos, res = set(), []
    print(f"── {SUP} {PANEL}: {len(lista)} elementos pulsables", flush=True)
    n_ok = n_mal = 0; saltados = []
    for k, el in enumerate(lista):
        clave = (el["x"], el["y"])
        if clave in vistos: continue
        vistos.add(clave)
        nombre = f'{el["clase"]} «{el["texto"]}» ({el["x"]},{el["y"]})'
        if SOLO and SOLO not in el["texto"]: continue
        if PELIGRO.search(el["texto"]) or (SIN and SIN.search(el["texto"])): saltados.append(nombre); continue
        preparar()
        # posición de AHORA: el panel pudo crecer o moverse (redes wifi que aparecen, otra pantalla…); por nombre y clase,
        # el más cercano al sitio de antes. Sin nombre, se queda la posición de la lista.
        if el["texto"]:
            ahora = [e for e in json.loads(qs("pruebaUI", "elementos", SUP) or "[]") if e["texto"] == el["texto"] and e["clase"] == el["clase"]]
            if not ahora:                                       # lo quitó un clic anterior (la ✕ de un grupo de avisos…)
                res.append({"elemento": nombre, "nota": "ya no está (lo quitó un clic anterior)", "fallos": []}); print(f"· {nombre}: ya no está", flush=True); continue
            m = min(ahora, key=lambda e: abs(e["x"] - el["x"]) + abs(e["y"] - el["y"])); el = dict(el, x=m["x"], y=m["y"])
        # antes de pulsar, todo como al principio: lo que dejó el anterior (un modo que tarda, el Bluetooth) no se
        # le apunta a este
        if not quieto(base): print(f"  (aviso: el estado no volvió del todo antes de {nombre})", flush=True)
        e0, antes, n0, t0, d0 = estado(), ventanas(), len(log_lineas()), time.time(), donde()
        mover(el["x"], el["y"]); time.sleep(0.6); f0 = foto(el["x"], el["y"]); p0 = qs("panel", "estado")   # (con el resaltado de pasar por encima)
        clic(el["x"], el["y"])
        fin = time.time() + 4; e1 = e0                       # hasta 4 s para que se note el cambio (Bluetooth, modo, archivos)
        while time.time() < fin:
            time.sleep(0.5); e1 = estado()
            if any(e0[k2] != e1[k2] for k2 in e0 if k2 not in ("vol", "mic", "brillo")): time.sleep(1.5); e1 = estado(); break
        abierto = qs("panel", "estado")
        visible = cambio_visible(f0, foto(el["x"], el["y"]))
        cambios = [k2 for k2 in e0 if e0[k2] != e1[k2] and k2 not in ("vol", "mic", "brillo", "salida", "entrada")]
        if e0["salida"] != e1["salida"] or e0["entrada"] != e1["entrada"]: nota_audio = f" · cambió la salida/entrada de audio ({e1['salida'][:40]})"
        else: nota_audio = ""
        nota, fallos = f"panel tras el clic: {abierto or '(ninguno)'}" + nota_audio, []
        if el["clase"] == "Deslizador": cambios = []          # un deslizador no vuelve al pulsar otra vez: lo devuelve devolver()
        if cambios:   # un interruptor: otra vez, y tiene que volver
            if SUP == "panel" and abierto != PANEL: preparar()
            if el["texto"] or el["clase"] != "QQuickMouseArea":       # donde esté AHORA (el panel pudo cambiar de alto)
                ahora = [e for e in json.loads(qs("pruebaUI", "elementos", SUP) or "[]") if e["texto"] == el["texto"] and e["clase"] == el["clase"]]
                if ahora: m = min(ahora, key=lambda e: abs(e["x"] - el["x"]) + abs(e["y"] - el["y"])); el = dict(el, x=m["x"], y=m["y"])
            clic(el["x"], el["y"])
            fin = time.time() + 10; e2 = e1
            while time.time() < fin:
                time.sleep(0.5); e2 = estado()
                if all(e2[k2] == e0[k2] for k2 in cambios): break
            malos = [k2 for k2 in cambios if e2[k2] != e0[k2]]
            nota += f" · cambió {cambios} y {'volvió' if not malos else 'NO volvió: ' + str(malos)}"
            # elegir una opción (un botón de un grupo, una estética, un fondo) no se deshace pulsándola otra vez: no es fallo
            opcion = el["clase"] in ("Boton", "QQuickMouseArea", "Opciones") and set(malos) <= {"conf", "ajustes", "fondo", "estilo", "tema"}
            if malos and opcion: nota += " (opción elegida: se queda, como debe)"
            elif malos: fallos.append(f"no vuelve al pulsar otra vez: {malos}")
        # nada cambió: ni estado, ni panel, ni ventanas, ni un píxel → el botón no hizo nada
        if not cambios and abierto == p0 and visible < 8 and not (ventanas() - antes) and nota_audio == "" and el["clase"] != "Deslizador":
            fallos.append(f"sin efecto: el clic no cambió nada ({visible} px)")
        nota += f" · {visible} px"
        movidas = [a for a, w in donde().items() if a in d0 and d0[a] != w]
        if movidas: nota += f" · movió {len(movidas)} ventana(s) (minimizar…), devuelta(s)"
        devolver(e0); limpiar(antes); devolver_ventanas(d0)
        fallos += [f"registro: {e}" for e in errores(n0)] + [f"aviso: {a}" for a in avisos(t0)]
        res.append({"elemento": nombre, "nota": nota, "fallos": fallos})
        if fallos: n_mal += 1; print(f"✘ {nombre}: {' | '.join(fallos)[:300]}", flush=True)
        else: n_ok += 1; print(f"✔ {nombre}: {nota}", flush=True)
        # siempre cerrado: una vista que abrió este botón (Wi-Fi, Bluetooth, Sonido…) taparía el sitio del siguiente
        if SUP == "panel": qs("panel", "cerrar"); time.sleep(0.4)
    qs("panel", "cerrar")          # (también tras la barra o el dock: su último clic pudo abrir uno)
    restaurar(tar, base)
    if escritorio: sh("hyprctl", "eval", f'hl.dispatch(hl.dsp.focus({{ workspace = "{escritorio}" }}))')
    json.dump({"resultados": res, "saltados": saltados}, open(f"{SALIDA}/clics-{SUP}-{PANEL or 'x'}.json", "w"), indent=1, ensure_ascii=False)
    print(f"════ {SUP} {PANEL}: {n_ok} bien · {n_mal} mal · {len(saltados)} sin pulsar (peligrosos) ════", flush=True)


if __name__ == "__main__":
    main()
