#!/usr/bin/env python3
"""Prueba CADA fila del Centro en el escritorio real, como un clic (IPC pruebaCentro de CentroPanel.qml):
interruptores (cambiar y volver), opciones (todas, y volver), números (otro valor y volver), botones (pulsar) y textos.
Comprueba que el valor cambia de verdad, que no salen errores en el registro del escritorio ni avisos de error, y deja
todo como estaba. Lo peligroso (apagar, restablecer, desinstalar, comprar, contraseña…) se salta y se apunta.
Uso: dev/probar-centro.py [filtro de id] [--salida carpeta]
Dentro del Hyprland anidado y aislado (recomendado: no toca nada tuyo), lo lanza dev/probar-centro-aislado.sh:
  IROKAI_QS_RUTA=<repo>/shell  IROKAI_LOG=<registro del shell>  IROKAI_BIN=<repo>/bin/irokai"""
import json, os, re, subprocess, sys, time

SALIDA = sys.argv[sys.argv.index("--salida") + 1] if "--salida" in sys.argv else "/tmp/probar-centro"
FILTRO = next((a for a in sys.argv[1:] if not a.startswith("--") and a != SALIDA), "")
os.makedirs(SALIDA, exist_ok=True)
NOTIF = os.path.expanduser("~/.cache/irokai/notificaciones.json")
# títulos o botones que NO se pulsan (apagan, borran, compran, piden contraseña o lo rehacen todo)
PELIGRO = re.compile(r"apagar|reiniciar el|cerrar sesi|suspender|restablec|de f[aá]brica|desinstal|borrar|eliminar|quitar todo|"
                     r"comprar|pagar|licencia|dar permiso|contrase|volver a irokai 2|irokai 2|actualizar ahora|actualizar irokai|"
                     r"reparar|instalar|empezar de cero|vaciar|olvidar|liberar|sustituir|reemplazar|quedárme|probar 30|tienda|"
                     r"gu[ií]a|p[aá]gina web|abrir la web|navegador|soporte|informe", re.I)
HOME = os.path.expanduser("~")
BIN = os.environ.get("IROKAI_BIN") or HOME + "/.local/bin/irokai"
VIDEOS = subprocess.run(["xdg-user-dir", "VIDEOS"], capture_output=True, text=True).stdout.strip() or HOME + "/Vídeos"


def ventanas():
    return {c["address"] for c in json.loads(subprocess.run(["hyprctl", "clients", "-j"], capture_output=True, text=True).stdout or "[]")}


def limpiar(antes):
    """Lo que un botón dejó en marcha: selección de zona, cuentagotas, grabación, ventanas nuevas."""
    for p in ("slurp", "hyprpicker"):
        subprocess.run(["pkill", "-x", p])
    if subprocess.run(["pgrep", "-x", "wf-recorder"], capture_output=True).returncode == 0:
        subprocess.run([BIN, "grabar"], capture_output=True, timeout=20); time.sleep(1.5)
        d = os.path.join(VIDEOS, "Grabaciones")
        if os.path.isdir(d):
            for f in os.listdir(d):
                g = os.path.join(d, f)
                if f.startswith("grabacion-") and time.time() - os.path.getmtime(g) < 120: os.remove(g)
    for a in ventanas() - antes:
        subprocess.run(["hyprctl", "eval", f'hl.dispatch(hl.dsp.window.close({{ window = "address:{a}" }}))'], capture_output=True)


def copia():
    d = os.path.join(SALIDA, "copia"); os.makedirs(d, exist_ok=True)
    subprocess.run(["tar", "czf", d + "/copia.tar.gz", "-C", HOME, ".config/irokai", ".local/state/irokai/fondo", ".local/state/irokai/estilo",
                    ".local/state/irokai/modo"], capture_output=True)
    return d + "/copia.tar.gz"


def restaurar(tar):
    estilo = open(HOME + "/.local/state/irokai/estilo").read().strip()
    subprocess.run(["tar", "xzf", tar, "-C", HOME], capture_output=True)
    I = BIN
    for args in (["modo", open(HOME + "/.local/state/irokai/modo").read().strip()], ["estilo", open(HOME + "/.local/state/irokai/estilo").read().strip()],
                 ["fondo", open(HOME + "/.local/state/irokai/fondo").read().strip()]):
        subprocess.run([I, *args], capture_output=True, timeout=60)
    subprocess.run(["hyprctl", "reload"], capture_output=True)


def qs(*a, t=15):
    base = ["qs", "-p", os.environ["IROKAI_QS_RUTA"]] if os.environ.get("IROKAI_QS_RUTA") else ["qs", "-c", "irokai"]
    r = subprocess.run([*base, "ipc", "call", *a], capture_output=True, text=True, timeout=t)
    return r.stdout.strip()


def log_shell():
    if os.environ.get("IROKAI_LOG"):
        try: return open(os.environ["IROKAI_LOG"], errors="replace").read()
        except OSError: return ""
    p = subprocess.run(["pgrep", "-f", "qs -c irokai"], capture_output=True, text=True).stdout.split()[0]
    f = os.path.realpath(f"/run/user/{os.getuid()}/quickshell/by-pid/{p}/log.qslog")
    return subprocess.run(["qs", "log", f], capture_output=True, text=True).stdout


def errores_log(desde):
    nuevas = log_shell().splitlines()[desde:]
    return [re.sub(r"\x1b\[[0-9;]*m", "", l) for l in nuevas if re.search(r"ERROR|TypeError|ReferenceError|is not defined|Cannot read", l)
            and "built against" not in l]


def avisos_error(t0):
    try:
        l = json.load(open(NOTIF))
    except Exception:
        return []
    return [n.get("titulo", "") + " · " + (n.get("cuerpo") or "")[:80] for n in l if n["hora"] / 1000 > t0 and
            (n.get("app") == "UWSM" or re.search(r"No se pudo|not found|error|sin licencia", (n.get("titulo") or "") + " " + (n.get("cuerpo") or ""), re.I))]


def esperar_valor(i, quiero, seg=6):
    fin = time.time() + seg
    v = None
    while time.time() < fin:
        v = qs("pruebaCentro", "valor", i)
        if v != "no-existe":
            try:
                if json.loads(v) == quiero or str(json.loads(v)) == str(quiero):
                    return True, v
            except Exception:
                pass
        time.sleep(0.4)
    return False, v


def abierto():
    if qs("panel", "estado") != "centro":
        qs("panel", "abrir", "centro", "inicio"); time.sleep(1.2)


FOTOS = "--fotos" in sys.argv      # una captura pequeña tras cada cambio (para revisar cómo se ve cada opción)


def foto(i, v):
    if not FOTOS: return
    d = os.path.join(SALIDA, "fotos"); os.makedirs(d, exist_ok=True)
    nombre = re.sub(r"[^\w.-]+", "_", f"{i}__{v}")[:150] + ".png"
    time.sleep(0.6)
    subprocess.run(["grim", "-s", "0.4", "-o", os.environ.get("IROKAI_SALIDA_PANTALLA", "HDMI-A-1"), os.path.join(d, nombre)], capture_output=True)


def main():
    tar = copia()
    # pase lo que pase (error, Ctrl+C, «kill»), tus ajustes vuelven: antes, parar la prueba a medias los dejaba cambiados
    import signal, atexit
    hecho_r = []
    def devolver():
        if hecho_r: return
        hecho_r.append(1)
        try: qs("pruebaCentro", "modo", "false"); qs("panel", "cerrar")
        except Exception: pass
        restaurar(tar); print("(ajustes devueltos)", flush=True)
    atexit.register(devolver)
    signal.signal(signal.SIGTERM, lambda *a: sys.exit(1))
    abierto()
    qs("pruebaCentro", "modo", "true")
    filas = json.loads(qs("pruebaCentro", "filas"))
    res, n_ok, n_mal, saltadas = [], 0, 0, []
    for f in filas:
        i = f["id"]
        if FILTRO and FILTRO not in i:
            continue
        nombres = " ".join([i, f.get("texto") or ""] + (f.get("botones") or []))
        if PELIGRO.search(nombres) and f["tipo"] in ("boton", "botones", "mosaico"):
            saltadas.append(i); continue
        abierto()
        n0 = len(log_shell().splitlines()); t0 = time.time(); antes = ventanas()
        fallos, hecho = [], []
        tipo, v0 = f["tipo"], f["valor"]
        try:
            if tipo == "interruptor" and f["cambiar"]:
                for v in (not v0, bool(v0)):
                    r = qs("pruebaCentro", "tocar", i, json.dumps(v))
                    ok, visto = esperar_valor(i, v)
                    hecho.append(f"{v}:{r}"); foto(i, v)
                    if r != "ok" or not ok: fallos.append(f"poner {v} → {r}, se ve {visto}")
            elif tipo == "opciones" and f["cambiar"]:
                for v in (f["valores"] or []) + [v0]:
                    if v is None: continue
                    r = qs("pruebaCentro", "tocar", i, json.dumps(v))
                    ok, visto = esperar_valor(i, v)
                    hecho.append(f"{v}:{r}"); foto(i, v)
                    if r != "ok" or not ok: fallos.append(f"opción {v} → {r}, se ve {visto}")
            elif tipo == "numero" and f["cambiar"]:
                mn, mx, paso = f["min"], f["max"], f["paso"] or 1
                # los dos extremos y vuelta al tuyo
                for v in (round(mn, 3), round(mx, 3), v0 if v0 is not None else mn):
                    r = qs("pruebaCentro", "tocar", i, json.dumps(v))
                    ok, visto = esperar_valor(i, v)
                    hecho.append(f"{v}:{r}"); foto(i, v)
                    if r != "ok" or not ok: fallos.append(f"número {v} → {r}, se ve {visto}")
            elif tipo in ("boton", "mosaico") and f["hacer"]:
                r = qs("pruebaCentro", "tocar", i, "null"); hecho.append(r); time.sleep(1.5); foto(i, "pulsado")
                if r != "ok": fallos.append(r)
            elif tipo == "botones":
                for j, b in enumerate(f["botones"] or []):
                    if PELIGRO.search(b): saltadas.append(f"{i} → {b}"); continue
                    abierto()
                    # la fila puede haber cambiado de sección (una pieza de la barra que se movió): se busca por pestaña y título
                    pest, tit = i.split("|")[0], i.split("|")[-1]
                    ahora = [g for g in json.loads(qs("pruebaCentro", "filas")) if g["id"].split("|")[0] == pest and g["id"].split("|")[-1] == tit
                             and b in (g.get("botones") or [])]
                    if not ahora: hecho.append(f"{b}: ya no aplica (la fila cambió)"); continue
                    i2 = ahora[0]["id"]; j2 = ahora[0]["botones"].index(b)
                    r = qs("pruebaCentro", "boton", i2, str(j2)); hecho.append(f"{b}:{r}"); time.sleep(1.5); foto(i, b)
                    if r != "ok": fallos.append(f"{b} → {r}")
            elif tipo == "texto":
                hecho.append("texto (no se escribe)")
        except subprocess.TimeoutExpired:
            fallos.append("sin respuesta (IPC colgado)")
        time.sleep(0.4)
        limpiar(antes)
        fallos += [f"registro: {e[:160]}" for e in errores_log(n0)] + [f"aviso: {a}" for a in avisos_error(t0)]
        # lo que la fila abrió (otro panel, una ventana) se cierra para seguir
        if qs("panel", "estado") not in ("centro", ""): qs("panel", "cerrar")
        res.append({"id": i, "tipo": tipo, "hecho": hecho, "fallos": fallos})
        if fallos: n_mal += 1; print(f"✘ {i} [{tipo}]: " + " | ".join(fallos)[:400], flush=True)
        else: n_ok += 1; print(f"✔ {i} [{tipo}] {len(hecho)} cambios", flush=True)
    registro = qs("pruebaCentro", "registro")
    devolver()
    json.dump({"resultados": res, "saltadas": saltadas, "terminal": json.loads(registro or "[]")}, open(f"{SALIDA}/centro.json", "w"), indent=1, ensure_ascii=False)
    print(f"\n════ Centro: {n_ok} bien · {n_mal} mal · {len(saltadas)} saltadas (peligrosas) · "
          f"{len(json.loads(registro or '[]'))} abrirían una terminal (apuntadas) ════")


if __name__ == "__main__":
    main()
