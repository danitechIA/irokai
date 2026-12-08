#!/usr/bin/env python3
"""Prueba del Centro DESDE DENTRO, con el ratón de verdad (ydotool), fila a fila y opción a opción:
  1. abre el Centro en la pestaña, baja la lista hasta la fila (como la rueda) y, si su sección está plegada, pulsa
     «Opciones (N)» con el ratón;
  2. pulsa cada control: cada pastilla de un selector, las flechas ‹ › hasta recorrer todas las opciones, el interruptor
     (ida y vuelta), los dos extremos de cada deslizador, cada botón;
  3. comprueba que el ajuste cambió de verdad (el valor) y que HACE lo que dice: compara una foto de lo que hay fuera
     del Centro (barra, dock, fondo, widgets, marco) antes y después; si fuera no se ve nada y el ajuste es de un panel
     (la forma de los rápidos, del menú de apagar…), cierra el Centro, abre ese panel con cada valor y compara;
     los que no se ven (tiempos, sonidos, ratón…) miran su efecto en el sistema (hyprctl, procesos);
  4. registro del escritorio sin errores.
Lo que no tiene efecto visible ni comprobable sale como «SIN EFECTO» para revisarlo a mano. Lo peligroso (apagar,
pantallas, licencia…) no se pulsa. Al acabar, o si se para a medias, tus ajustes vuelven como estaban.
Uso: dev/probar-menus.py [pestaña o trozo del id de fila] [--salida carpeta] [--sin-panel]   (en el escritorio 9)
Necesita ydotoold (systemctl --user start ydotool). Mueve tu ratón."""
import atexit, io, json, os, re, signal, subprocess, sys, time

A = sys.argv[1:]
SALIDA = A[A.index("--salida") + 1] if "--salida" in A else "/tmp/probar-menus"
FILTRO = next((a for i, a in enumerate(A) if not a.startswith("--") and (i == 0 or A[i - 1] != "--salida")), "")
os.makedirs(SALIDA + "/fotos", exist_ok=True)
HOME = os.path.expanduser("~")
BIN = os.environ.get("IROKAI_BIN") or HOME + "/.local/bin/irokai"
# (también los nombres de iconos Material de las formas «tarjetas»/«isla»: el 07/12/2026 «lock» bloqueó la pantalla del escritorio real en una prueba)
PELIGRO = re.compile(r"󰌾|^lock$|^lock_|power_settings_new|^power$|logout|restart_alt|mode_standby|^bedtime_off$|apagar|reiniciar|cerrar sesi|suspender|hibernar|bloquear ahora|^bloquear$|󰐥|󰜉|󰍃|󰒲|restablec|de f[aá]brica|"
                     r"desinstal|borrar|eliminar|vaciar|comprar|licencia|contrase|forzar|matar|cerrar todas|actualizar ahora|olvidar", re.I)
# filas que tocan el hardware o la cuenta: se miran leyendo el código, no pulsando (te dejarían sin pantalla, sin teclado…)
NO_TOCAR = re.compile(r"\|PANTALLAS\||Idiomas del teclado|Canal de actualizaciones|Cargar solo hasta|gráfica dedicada|"
                      r"Bloquear solo con|Contraseña|\|SEGURIDAD\||Restablecer|Apagar la pantalla tras|Suspender tras|Bloquear la pantalla tras", re.I)
# dónde se ve cada ajuste que vive en un panel (carpeta de modulos/ → panel que se abre)
PANEL_DE = {"rapidos": "rapidos", "hoy": "hoy", "lanzador": "lanzador", "sesion": "sesion", "musica": "musica", "sistema": "sistema",
            "notificaciones": "notificaciones", "cambiador": "cambiador", "fondos": "fondos"}
RUIDO = re.compile(r"built against|ShaderEffect|\.face|QFont::|propagateSizeHints|Could not attach")


def sh(*c, t=20):
    try: return subprocess.run(c, capture_output=True, text=True, timeout=t).stdout.strip()
    except subprocess.TimeoutExpired: return ""


def qs(*a, t=15):
    return sh("qs", "-c", "irokai", "ipc", "call", *a, t=t)


# ── pantalla y ratón ───────────────────────────────────────────────────────────────────────────────────────────────
MON = {m["name"]: m for m in json.loads(sh("hyprctl", "monitors", "-j") or "[]")}
EXT = next((m for m in MON.values() if m["focused"]), next(iter(MON.values())))   # la pantalla donde se prueba


def foto(nombre=None, escala=0.25):
    from PIL import Image
    png = subprocess.run(["grim", "-o", EXT["name"], "-s", str(escala), "-"], capture_output=True).stdout
    im = Image.open(io.BytesIO(png)).convert("RGB")
    if nombre: im.save(os.path.join(SALIDA, "fotos", re.sub(r"[^\w.-]+", "_", nombre)[:160] + ".png"))
    return im


def diferencia(a, b, fuera=None, ruido=None):
    """Píxeles que cambiaron (de 480×270), sin contar el rectángulo «fuera» (el Centro) ni los que cambian solos (reloj…)."""
    from PIL import ImageChops, ImageDraw
    d = ImageChops.difference(a, b).convert("L").point(lambda v: 255 if v > 22 else 0)
    if fuera or ruido:
        m = d.copy(); dr = ImageDraw.Draw(m)
        if fuera: dr.rectangle(fuera, fill=0)
        if ruido: m.paste(0, mask=ruido)
        d = m
    return d.histogram()[255]


def mover(x, y):
    for _ in range(4):
        cx, cy = (int(v) for v in sh("hyprctl", "cursorpos").replace(",", " ").split())
        if (cx, cy) == (x, y): return
        sh("ydotool", "mousemove", "-x", str(x - cx), "-y", str(y - cy)); time.sleep(0.05)


def clic(x, y):
    mover(x, y); time.sleep(0.35); sh("ydotool", "click", "0x40"); time.sleep(0.06); sh("ydotool", "click", "0x80"); time.sleep(0.15)


def aparcar():
    """El ratón fuera de todo (para que el resaltado de pasar por encima no cuente como cambio)."""
    mover(EXT["x"] + EXT["width"] - 4, EXT["y"] + EXT["height"] // 2)


# ── registro del escritorio ────────────────────────────────────────────────────────────────────────────────────────
def registro():
    return sh("qs", "log", "-c", "irokai", t=25).splitlines()


def errores(desde):
    return [re.sub(r"\x1b\[[0-9;]*m", "", l)[-230:] for l in registro()[desde:]
            if re.search(r"WARN|ERROR|TypeError|ReferenceError|is not defined|Cannot read", l) and not RUIDO.search(l)]


# ── tus ajustes: copia al empezar, vuelven al acabar pase lo que pase ──────────────────────────────────────────────
def copia():
    t = SALIDA + "/copia.tar.gz"
    subprocess.run(["tar", "czf", t, "-C", HOME, ".config/irokai", ".local/state/irokai/fondo", ".local/state/irokai/estilo",
                    ".local/state/irokai/modo"], capture_output=True)
    return t


TAR = copia(); _hecho = []
def devolver():
    if _hecho: return
    _hecho.append(1)
    try: qs("pruebaCentro", "modo", "false"); qs("panel", "cerrar")
    except Exception: pass
    subprocess.run(["tar", "xzf", TAR, "-C", HOME], capture_output=True)
    for k in ("modo", "estilo", "fondo"):
        v = open(f"{HOME}/.local/state/irokai/{k}").read().strip()
        subprocess.run([BIN, k, v], capture_output=True, timeout=90)
    print("(ajustes devueltos)", flush=True)
atexit.register(devolver); signal.signal(signal.SIGTERM, lambda *a: sys.exit(1))


# ── el Centro ──────────────────────────────────────────────────────────────────────────────────────────────────────
def centro(pest):
    if qs("panel", "estado") == "centro" and qs("pruebaCentro", "pestanaActual") == pest: return
    if qs("panel", "estado"): qs("panel", "cerrar"); time.sleep(0.7)
    qs("panel", "abrir", "centro", pest); time.sleep(1.5)


def elementos():
    return json.loads(qs("pruebaUI", "elementos", "panel") or "[]")


def rect_centro(els):
    """Rectángulo del Centro en la foto (escala 0,25), para no contarlo: el elemento grande de clase MouseArea que no ocupa la pantalla."""
    g = [e for e in els if e["w"] * e["h"] > 300000 and e["w"] < EXT["width"]]
    if not g: return None
    e = max(g, key=lambda e: e["w"] * e["h"]); s = 0.25
    x0 = (e["x"] - e["w"] / 2 - EXT["x"]) * s - 6; y0 = (e["y"] - e["h"] / 2 - EXT["y"]) * s - 6
    return (x0, y0, x0 + e["w"] * s + 12, y0 + e["h"] * s + 12)


def llegar(fid, pest):
    """Deja la fila a la vista; devuelve sus controles (con coordenadas de ahora)."""
    centro(pest)
    r = qs("pruebaCentro", "mostrar", fid)
    if r == "plegada":
        abrir = [e for e in elementos() if e["texto"].startswith("Opciones (") and e["clase"] == "Boton"]
        if abrir:
            # el de la sección de esta fila: el más cercano al centro de la vista
            clic(abrir[0]["x"], abrir[0]["y"]); time.sleep(1.2); aparcar()
            r = qs("pruebaCentro", "mostrar", fid)
    time.sleep(0.7)
    return r, [e for e in elementos() if e.get("fila") == fid]


def valor(fid):
    v = qs("pruebaCentro", "valor", fid)
    try: return json.loads(v)
    except Exception: return v


def esperar(fid, quiero, seg=4):
    fin = time.time() + seg; v = None
    while time.time() < fin:
        v = valor(fid)
        if v == quiero or (isinstance(v, (int, float)) and isinstance(quiero, (int, float)) and abs(v - quiero) < 1e-6): return True, v
        time.sleep(0.25)
    return False, v


# ── el efecto: qué cambia fuera del Centro ─────────────────────────────────────────────────────────────────────────
USO = {}
def panel_de(clave):
    """El panel donde se ve un ajuste (por los archivos que lo leen)."""
    if not clave: return None
    # la forma de un panel se elige en shell.qml (qué archivo se carga), no en modulos/: su panel sale del nombre
    m = re.match(r"^(rapidos|hoy|sesion|lanzador|musica|sistema|clima|cambiador)(Cara|Forma|Modo)$", clave)
    if m: return m.group(1)
    if clave.startswith("cambiador"): return "cambiador"     # (cambiadorEscritorio lo lee servicios/Ventanas.qml)
    if clave not in USO:
        r = sh("grep", "-rlE", rf"\ba\.{clave}\b|aj\.{clave}\b", "--include=*.qml", os.path.join(os.path.dirname(__file__), "../shell/modulos"), os.path.join(os.path.dirname(__file__), "../shell/componentes"))
        USO[clave] = r.split()
    for f in USO[clave]:
        if "/modulos/" not in f: continue          # (los de componentes/: abajo)
        carpeta = f.split("/modulos/")[1].split("/")[0]
        if carpeta in PANEL_DE: return PANEL_DE[carpeta]
        if carpeta == "hoy" and f.endswith("Clima.qml"): return "clima"
    if any(f.endswith("componentes/Panel.qml") or f.endswith("componentes/Tarjeta.qml") for f in USO[clave]): return "rapidos"
    # lo que se lee a través de nucleo/Estilo.qml o Paleta.qml (radio, sombras, textos…) se ve en cualquier panel
    nuc = sh("grep", "-rlE", rf"\ba\.{clave}\b", os.path.join(os.path.dirname(__file__), "../shell/nucleo/Estilo.qml"),
             os.path.join(os.path.dirname(__file__), "../shell/nucleo/Paleta.qml"), os.path.join(os.path.dirname(__file__), "../shell/nucleo/Rendimiento.qml"))
    if nuc.strip(): return "rapidos"
    return None


# lo que no se ve: su efecto en el sistema
def estado_sistema():
    opt = lambda o: sh("hyprctl", "getoption", o, "-j")
    return {"sens": opt("input:sensitivity"), "accel": opt("input:accel_profile"), "natural": opt("input:touchpad:natural_scroll"),
            "tap": opt("input:touchpad:tap-to-click"), "anim": opt("animations:enabled"), "blur": opt("decoration:blur:enabled"),
            "gaps": opt("general:gaps_out"), "borde": opt("general:border_size"), "redondeo": opt("decoration:rounding"),
            "sombra": opt("decoration:shadow:enabled"), "luz": sh("pgrep", "-x", "hyprsunset"), "idle": sh("pgrep", "-af", "hypridle"),
            "sel": sh("cat", HOME + "/.config/irokai/sistema.json")}


def ruido_base(fuera):
    """Lo que cambia solo en 2 s (reloj, visualizador, fondo animado): no cuenta."""
    from PIL import ImageChops, ImageFilter
    a = foto(); time.sleep(1.2); b = foto(); time.sleep(1.2); c = foto()
    m = ImageChops.lighter(ImageChops.difference(a, b), ImageChops.difference(b, c)).convert("L").point(lambda v: 255 if v > 22 else 0)
    return m.filter(ImageFilter.MaxFilter(5)), c


def efecto(fid, pest, clave, cambiar, nombre):
    """Aplica «cambiar» (el clic) y devuelve (px fuera del Centro, cómo se comprobó)."""
    els = elementos(); fuera = rect_centro(els)
    ruido, antes = ruido_base(fuera); s0 = estado_sistema()
    cambiar()
    aparcar(); time.sleep(1.6)
    despues = foto(nombre)
    px = diferencia(antes, despues, fuera, ruido)
    if px >= 25: return px, "fuera del Centro"
    s1 = estado_sistema()
    dif = [k for k in s0 if s0[k] != s1[k]]
    if dif: return 999, "sistema: " + ",".join(dif)
    return px, ""


def efecto_panel(fid, pest, clave, v_antes, v_despues, nombre):
    """Abre el panel del ajuste con el valor de antes y el de ahora y compara las dos fotos."""
    p = panel_de(clave)
    if not p or "--sin-panel" in A: return 0, ""
    fotos = []
    for v in (v_antes, v_despues):
        qs("pruebaCentro", "tocar", fid, json.dumps(v)); time.sleep(0.5)    # (vuelta atrás para comparar: ya se pulsó con el ratón)
        qs("panel", "abrir", p, ""); time.sleep(2.2); aparcar(); time.sleep(0.3)
        fotos.append(foto(f"{nombre}__{p}__{v}")); qs("panel", "cerrar"); time.sleep(0.8)
    centro(pest)
    return diferencia(*fotos), f"panel {p}"


# ── una fila ───────────────────────────────────────────────────────────────────────────────────────────────────────
ICONO = re.compile(r"^[\U000f0000-\U000fffff-]$")


def probar(f):
    fid, tipo, pest = f["id"], f["tipo"], f["id"].split("|")[0]
    hecho, fallos, sin_efecto = [], [], []
    r, ctl = llegar(fid, pest)
    if not ctl: return [], [f"no se llega a la fila con el ratón ({r})"], []
    v0 = valor(fid); clave = f.get("clave")

    def paso(desc, pulsar, quiero=None):
        antes = valor(fid)
        px, como = efecto(fid, pest, clave, pulsar, f"{fid}__{desc}")
        ok, visto = (True, valor(fid)) if quiero is None else esperar(fid, quiero)
        if quiero is not None and not ok: fallos.append(f"«{desc}»: el ajuste no cambió (se ve {visto})"); return
        if px < 25 and quiero is not None:
            px2, como2 = efecto_panel(fid, pest, clave, antes, visto, f"{fid}__{desc}")
            if px2 >= 25: px, como = px2, como2
        hecho.append(f"{desc}→{visto} ({px} px, {como or 'nada'})")
        if px < 25 and quiero is not None: sin_efecto.append(desc)

    if tipo == "interruptor" and f["cambiar"]:
        sw = next((e for e in ctl if e["clase"] == "Interruptor"), None)
        if not sw: return [], ["sin interruptor pulsable"], []
        paso(f"{not bool(v0)}", lambda: clic(sw["x"], sw["y"]), not bool(v0))
        _, ctl = llegar(fid, pest); sw = next((e for e in ctl if e["clase"] == "Interruptor"), sw)
        paso(f"{bool(v0)}", lambda: clic(sw["x"], sw["y"]), bool(v0))
    elif tipo == "opciones" and f["cambiar"]:
        vals = [v for v in (f["valores"] or []) if v is not None]
        pastillas = [e for e in ctl if e["clase"] == "Boton" and not ICONO.match(e["texto"])]
        if pastillas and len(vals) <= 4:
            for v, nombre_op in zip(vals, f.get("opciones") or [None] * len(vals)):
                _, ctl = llegar(fid, pest)
                b = next((e for e in ctl if e["clase"] == "Boton" and nombre_op and e["texto"] == nombre_op), None) or \
                    [e for e in ctl if e["clase"] == "Boton" and not ICONO.match(e["texto"])][vals.index(v)]
                if v == valor(fid): continue
                paso(str(v), lambda b=b: clic(b["x"], b["y"]), v)
        else:
            sig = next((e for e in ctl if e["texto"] == "󰅂"), None)
            if not sig: return [], ["sin flecha › pulsable"], []
            for _ in range(len(vals)):
                cur = valor(fid); i = vals.index(cur) if cur in vals else -1
                quiero = vals[(i + 1) % len(vals)]
                _, ctl = llegar(fid, pest); sig = next((e for e in ctl if e["texto"] == "󰅂"), sig)
                paso(str(quiero), lambda s=sig: clic(s["x"], s["y"]), quiero)
            ant = next((e for e in ctl if e["texto"] == "󰅁"), None)
            if ant:   # la flecha ‹ también
                cur = valor(fid); i = vals.index(cur) if cur in vals else 0
                paso("‹ " + str(vals[i - 1]), lambda: clic(ant["x"], ant["y"]), vals[i - 1])
    elif tipo == "numero" and f["cambiar"]:
        d = next((e for e in ctl if e["clase"] == "Deslizador"), None)
        if not d: return [], ["sin deslizador"], []
        mn, mx = f["min"], f["max"]
        for lado, quiero in (("mínimo", mn), ("máximo", mx)):
            _, ctl = llegar(fid, pest); d = next((e for e in ctl if e["clase"] == "Deslizador"), d)
            x = d["x"] - d["w"] // 2 + 1 if lado == "mínimo" else d["x"] + d["w"] // 2 - 1
            if valor(fid) == quiero: continue
            paso(f"{lado} {quiero}", lambda x=x, d=d: clic(x, d["y"]), quiero)
        # el botón ↺ de la fila (volver al de fábrica)
        _, ctl = llegar(fid, pest); rb = next((e for e in ctl if e["texto"] == "󰑐" and e["clase"] == "Boton"), None)
        if rb:
            clic(rb["x"], rb["y"]); time.sleep(0.8); hecho.append(f"↺ → {valor(fid)}")
    elif tipo in ("boton", "mosaico", "botones"):
        bots = [e for e in ctl if e["clase"] == "Boton" and e["texto"]] or [e for e in ctl if e["clase"] == "QQuickMouseArea"][:1]
        for b in bots:
            if PELIGRO.search(b["texto"]): hecho.append(f"(sin pulsar: {b['texto']})"); continue
            if b["texto"] == "Quitar" and "PUESTO" in fid:
                # quita el widget de verdad: se comprueba que desaparece y se devuelve, o el resto del puesto ya no existe
                w0 = qs("ajuste", "obtener", "widgets"); clic(b["x"], b["y"]); time.sleep(1.5); w1 = qs("ajuste", "obtener", "widgets")
                sh("irokai", "ajuste", "poner", "widgets", w0); time.sleep(2)
                if len(json.loads(w1 or "[]")) < len(json.loads(w0 or "[]")): hecho.append("quita el widget (y se devuelve)")
                else: fallos.append("«Quitar» no quitó el widget")
                continue
            vent0 = sh("hyprctl", "clients", "-j"); n0 = len(registro())
            _, ctl2 = llegar(fid, pest); b = next((e for e in ctl2 if e["texto"] == b["texto"] and e["clase"] == b["clase"]), b)
            dentro0 = foto(); reg0 = qs("pruebaCentro", "registro")
            px, como = efecto(fid, pest, clave, lambda b=b: clic(b["x"], b["y"]), f"{fid}__{b['texto']}")
            est = qs("panel", "estado"); vent = sh("hyprctl", "clients", "-j") != vent0
            pa = qs("pruebaCentro", "pestanaActual") if est == "centro" else ""
            # dentro del Centro: otra pestaña, una vista nueva, una lista que se abre, o una orden apuntada (la que abriría una terminal)
            dentro = diferencia(dentro0, foto()) if est == "centro" else 0
            terminal = qs("pruebaCentro", "registro") != reg0
            hecho.append(f"«{b['texto']}» → panel «{est}»{' pestaña ' + pa if pa and pa != pest else ''}{' + ventana' if vent else ''}"
                         f"{' + terminal (apuntada)' if terminal else ''} ({px} px fuera, {dentro} px dentro {como})")
            if est in ("centro", "") and not vent and not terminal and px < 25 and dentro < 40 and (not pa or pa == pest):
                # dentro del Centro: ¿cambió la propia pestaña (otra vista, un editor, una lista)?
                sin_efecto.append(b["texto"])
            limpiar(vent0)
            if tipo != "botones": break
    elif tipo == "texto" and f["cambiar"]:
        # se escribe de verdad (ydotool: pulsar el campo, Ctrl+A, escribir, Intro) y el ajuste tiene que quedarse con eso;
        # las filas que crean algo (un calendario, un escritorio guardado o importado) se miran sin escribir
        if re.search(r"calendario|escritorio|editor\|", fid): hecho.append("texto que crea algo (no se escribe)")
        else:
            _, ctl = llegar(fid, pest); campo = next((e for e in ctl if e["clase"] in ("QQuickTextInput", "TextInput")), None)
            if not campo: fallos.append("no hay campo de texto donde escribir")
            else:
                prueba = "Zaragoza" if "Ciudad" in fid else "prueba"
                # (la lista se acaba de desplazar hasta la fila: un toque mientras se mueve solo la frena)
                time.sleep(1.0); _, ctl = llegar(fid, pest); campo = next((e for e in ctl if e["clase"] in ("QQuickTextInput", "TextInput")), campo)
                clic(campo["x"], campo["y"]); time.sleep(0.3)
                sh("ydotool", "key", "107:1", "107:0", *(["14:1", "14:0"] * (len(str(v0 or "")) + 2))); sh("ydotool", "type", "--key-delay", "15", prueba); sh("ydotool", "key", "28:1", "28:0")
                time.sleep(1.2); v = valor(fid)
                if isinstance(v, str) and v.lower() == prueba.lower(): hecho.append(f"escrito «{prueba}» → se guarda")
                else: fallos.append(f"escrito «{prueba}» con el teclado, pero el ajuste queda en {v!r}")
    # deja la fila como estaba (por IPC: ya se probó con el ratón) para que la siguiente se mida sola
    if f["cambiar"] and v0 is not None and valor(fid) != v0: qs("pruebaCentro", "tocar", fid, json.dumps(v0)); time.sleep(0.8)
    return hecho, fallos, sin_efecto


def limpiar(vent0):
    for p in ("slurp", "hyprpicker"): subprocess.run(["pkill", "-x", p])
    if subprocess.run(["pgrep", "-x", "wf-recorder"], capture_output=True).returncode == 0:     # «Grabar pantalla»: se para y se borra
        subprocess.run([BIN, "grabar"], capture_output=True, timeout=30); time.sleep(1.5)
        d = os.path.join(sh("xdg-user-dir", "VIDEOS") or HOME + "/Vídeos", "Grabaciones")
        for g in (os.listdir(d) if os.path.isdir(d) else []):
            g = os.path.join(d, g)
            if os.path.basename(g).startswith("grabacion-") and time.time() - os.path.getmtime(g) < 300: os.remove(g)
    antes = {c["address"] for c in json.loads(vent0 or "[]")}
    for c in json.loads(sh("hyprctl", "clients", "-j") or "[]"):
        if c["address"] not in antes:
            sh("hyprctl", "dispatch", f'hl.dsp.window.close({{ window = "address:{c["address"]}" }})')
    if qs("panel", "estado") not in ("centro", ""): qs("panel", "cerrar"); time.sleep(0.6)


def main():
    if sh("systemctl", "--user", "is-active", "ydotool") != "active": sys.exit("✘ falta ydotoold: systemctl --user start ydotool")
    qs("pruebaCentro", "modo", "true")          # lo que abriría una terminal (instalar, actualizar…) se apunta en vez de abrirla
    centro("inicio")
    filas = json.loads(qs("pruebaCentro", "filas") or "[]")
    filas = [f for f in filas if not FILTRO or f["id"].startswith(FILTRO + "|") or FILTRO in f["id"]]
    # los nombres de las opciones (para pulsar la pastilla por su texto)
    print(f"── {len(filas)} filas", flush=True)
    res, n_ok, n_mal, n_sin = [], 0, 0, 0
    for f in filas:
        fid = f["id"]
        if NO_TOCAR.search(fid): print(f"· {fid}: no se pulsa (hardware/cuenta: se revisa en el código)", flush=True); continue
        n0 = len(registro())
        try: hecho, fallos, sin = probar(f)
        except Exception as e: hecho, fallos, sin = [], [f"la prueba falló: {e!r}"[:200]], []
        fallos += [f"registro: {e}" for e in errores(n0)]
        if qs("panel", "estado") not in ("centro", ""): qs("panel", "cerrar"); time.sleep(0.5)
        res.append({"id": fid, "tipo": f["tipo"], "clave": f.get("clave"), "hecho": hecho, "fallos": fallos, "sin_efecto": sin})
        if fallos: n_mal += 1; print(f"✘ {fid} [{f['tipo']}]: " + " | ".join(fallos)[:500], flush=True)
        elif sin: n_sin += 1; print(f"? {fid} [{f['tipo']}]: SIN EFECTO con {', '.join(map(str, sin))[:200]}", flush=True)
        else: n_ok += 1; print(f"✔ {fid} [{f['tipo']}] " + " · ".join(hecho)[:300], flush=True)
        json.dump(res, open(SALIDA + "/menus.json", "w"), indent=1, ensure_ascii=False)
    print(f"\n════ Menús: {n_ok} bien · {n_mal} mal · {n_sin} sin efecto visible (revisar) ════", flush=True)


if __name__ == "__main__":
    main()
