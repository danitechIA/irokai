#!/usr/bin/env python3
"""Rendimiento de CADA acción de Irokai Shell en el escritorio real: abrir y cerrar cada panel, órdenes de irokai…
Para cada una (repetida N veces) mide:
  · latencia: del disparo hasta que Hyprland enseña la capa del panel (evento «openlayer» del socket2), en ms
  · CPU del escritorio (quickshell) y de Hyprland durante la acción, en ms de CPU (de /proc/<pid>/stat)
  · CPU de todo el sistema (media en la ventana), y la GPU Intel (Render/3D ocupada, intel_gpu_top cada 200 ms)
  · memoria del escritorio antes y después de las N repeticiones (¿se queda algo?)
Uso: dev/rendimiento.py [filtro] [--veces N] [--reposo] [--salida archivo.json]
Sin sudo; no pulsa nada (paneles por IPC, como los atajos). Deja cerrado lo que abre.
Mide en un escritorio VACÍO y vuelve al tuyo al acabar: con una ventana que se redibuja detrás (una terminal escribiendo)
Hyprland rehace el desenfoque de los paneles en cada cambio y la GPU sale a ~15 % sin que Irokai haga nada."""
import json, os, re, socket, subprocess, sys, threading, time

A = sys.argv[1:]
VECES = int(A[A.index("--veces") + 1]) if "--veces" in A else 3
SALIDA = A[A.index("--salida") + 1] if "--salida" in A else "/tmp/rendimiento.json"
FILTRO = next((a for i, a in enumerate(A) if not a.startswith("--") and (i == 0 or A[i - 1] not in ("--veces", "--salida"))), "")
HZ = os.sysconf("SC_CLK_TCK")
HOME = os.path.expanduser("~")


def sh(*c, t=20):
    return subprocess.run(list(c), capture_output=True, text=True, timeout=t).stdout.strip()


def qs(*a):
    return sh("qs", "-c", "irokai", "ipc", "call", *a)


def pid_qs():
    # el proceso «qs» de verdad (con -f también salía la propia terminal que lanza la medida)
    for p in sh("pgrep", "-x", "qs").split():
        if "irokai" in open(f"/proc/{p}/cmdline").read(): return int(p)
    raise SystemExit("Irokai Shell no está en marcha")


def pid_hypr():
    return int(sh("pgrep", "-x", "Hyprland").split()[0])


def ticks(p):
    c = open(f"/proc/{p}/stat").read().rsplit(")", 1)[1].split()
    return int(c[11]) + int(c[12])                      # utime + stime


def hilos(p):
    """ms de CPU por tipo de hilo: «principal» (si se dispara, la interfaz se congela), «render», «imagenes» (decodifican
    en otro hilo: no congelan) y «otros»."""
    r = {}
    for t in os.listdir(f"/proc/{p}/task"):
        try:
            c = open(f"/proc/{p}/task/{t}/stat").read().rsplit(")", 1)[1].split(); n = open(f"/proc/{p}/task/{t}/comm").read().strip()
        except OSError:
            continue
        k = "principal" if t == str(p) else "render" if n.startswith("QSGRender") else "imagenes" if n.startswith(("Thread (pooled)", "QQuickPixmap")) else "otros"
        r[k] = r.get(k, 0) + int(c[11]) + int(c[12])
    return r


def rss(p):
    return int(re.search(r"VmRSS:\s+(\d+)", open(f"/proc/{p}/status").read()).group(1)) // 1024


def cpu_total():
    v = list(map(int, open("/proc/stat").readline().split()[1:]))
    return sum(v), v[3] + v[4]


def _fmax():
    for c in sorted(os.listdir("/sys/class/drm")):
        f = f"/sys/class/drm/{c}/gt_RP0_freq_mhz"
        if os.path.exists(f): return float(open(f).read())
    return 0.0
FMAX = _fmax()


class Gpu(threading.Thread):
    """intel_gpu_top -J cada 200 ms mientras dure la medida; guarda la ocupación de Render/3D."""
    def __init__(self):
        super().__init__(daemon=True); self.muestras = []; self.p = None; self.activa = False

    def run(self):
        try:
            self.p = subprocess.Popen(["intel_gpu_top", "-J", "-s", "200"], stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True)
        except FileNotFoundError:
            return
        buf, prof = [], 0
        for l in self.p.stdout:
            if prof == 0 and "{" not in l: continue
            buf.append(l); prof += l.count("{") - l.count("}")
            if prof == 0:
                try:
                    d = json.loads("".join(buf).strip().rstrip(","))
                    # % de su POTENCIA, como share/gpu_intel.py: el «busy» a secas engaña (el driver la deja a baja
                    # frecuencia a propósito y sale «90 %» con media gráfica libre)
                    v = d["engines"]["Render/3D"]["busy"]; rc6 = d.get("rc6", {}).get("value", 0.0); f = d.get("frequency", {}).get("actual", 0.0)
                    if FMAX and rc6 < 99.5: v = v * min(1.0, f / (1 - rc6 / 100) / FMAX)
                    if self.activa: self.muestras.append(v)
                except Exception:
                    pass
                buf = []

    def parar(self):
        if self.p: self.p.terminate()


class Capas(threading.Thread):
    """Escucha el socket2 de Hyprland: cuándo aparece cada capa (openlayer>>nombre)."""
    def __init__(self):
        super().__init__(daemon=True); self.eventos = []
        d = os.environ.get("XDG_RUNTIME_DIR") + "/hypr/" + os.environ.get("HYPRLAND_INSTANCE_SIGNATURE") + "/.socket2.sock"
        self.s = socket.socket(socket.AF_UNIX); self.s.connect(d)

    def run(self):
        f = self.s.makefile()
        for l in f:
            if l.startswith(("openlayer>>", "closelayer>>")): self.eventos.append((time.time(), l.strip()))

    def esperar(self, tipo, nombre, desde, seg=3):
        fin = time.time() + seg
        while time.time() < fin:
            for t, e in self.eventos:
                if t >= desde and e == f"{tipo}>>{nombre}": return (t - desde) * 1000
            time.sleep(0.005)
        return None


def medir(gpu, disparo, espera, capa=None, capas=None, tipo="openlayer"):
    """Dispara y mide durante «espera» segundos."""
    q, h = pid_qs(), pid_hypr()
    q0, h0, (t0, i0), th0 = ticks(q), ticks(h), cpu_total(), hilos(q)
    gpu.muestras = []; gpu.activa = True
    inicio = time.time(); disparo()
    lat = capas.esperar(tipo, capa, inicio, espera) if capa and capas else None
    resto = espera - (time.time() - inicio)
    if resto > 0: time.sleep(resto)
    gpu.activa = False
    q1, h1, (t1, i1), th1 = ticks(q), ticks(h), cpu_total(), hilos(q)
    seg = time.time() - inicio
    return {"lat_ms": round(lat) if lat is not None else None,
            "hilos": {k: round((th1.get(k, 0) - th0.get(k, 0)) * 1000 / HZ) for k in th1},
            "qs_ms": round((q1 - q0) * 1000 / HZ), "hypr_ms": round((h1 - h0) * 1000 / HZ),
            "sistema_pct": round(100 * (1 - (i1 - i0) / max(1, t1 - t0)), 1),
            "gpu_media": round(sum(gpu.muestras) / len(gpu.muestras), 1) if gpu.muestras else None,
            "gpu_pico": round(max(gpu.muestras), 1) if gpu.muestras else None, "seg": round(seg, 2)}


PANELES = [("rapidos", ""), ("rapidos", "sonido"), ("rapidos", "wifi"), ("rapidos", "bluetooth"), ("hoy", ""), ("notificaciones", ""),
           ("lanzador", ""), ("lanzador", ":"), ("fondos", ""), ("sistema", ""), ("rueda", ""), ("vista", ""), ("cambiador", ""),
           ("centro", "inicio"), ("centro", "estetica"), ("centro", "apariencia"), ("centro", "barra"), ("centro", "ajustes"),
           ("centro", "widgets"), ("centro", "tienda"), ("atajos", ""), ("imagenes", ""), ("letras", ""), ("sesion", "")]


def escritorio_vacio():
    usados = {w["id"] for w in json.loads(sh("hyprctl", "workspaces", "-j") or "[]") if w["windows"] > 0}
    return next(i for i in range(9, 0, -1) if i not in usados)


def ir(ws):
    sh("hyprctl", "eval", f'hl.dispatch(hl.dsp.focus({{ workspace = "{ws}" }}))')


def main():
    antes = json.loads(sh("hyprctl", "activeworkspace", "-j"))["id"]
    ir(escritorio_vacio()); time.sleep(0.8)
    try:
        medir_todo()
    finally:
        qs("panel", "cerrar"); ir(antes)


def medir_todo():
    gpu = Gpu(); gpu.start(); capas = Capas(); capas.start(); time.sleep(1.5)
    res = {"reposo": None, "acciones": []}
    qs("panel", "cerrar"); time.sleep(1)
    if "--reposo" in A or not FILTRO:
        r = medir(gpu, lambda: None, 10)
        r["rss_mb"] = rss(pid_qs()); res["reposo"] = r
        print(f"REPOSO 10 s: escritorio {r['qs_ms']} ms CPU ({r['qs_ms']/100:.1f} %) · Hyprland {r['hypr_ms']} ms · sistema {r['sistema_pct']} % · "
              f"GPU {r['gpu_media']} % (pico {r['gpu_pico']}) · memoria {r['rss_mb']} MB", flush=True)
    print(f"{'acción':28} {'lat ms':>7} {'abrir: qs ms':>12} {'hypr ms':>8} {'GPU %':>6} {'pico':>5} │ {'quieto: qs/2s':>13} {'GPU':>5} │ {'cerrar: qs':>10} {'GPU':>5} │ memoria", flush=True)
    for nombre, arg in PANELES:
        etiqueta = nombre + (f" {arg}" if arg else "")
        if FILTRO and FILTRO not in etiqueta: continue
        m0 = rss(pid_qs()); abres, cierres, quietos = [], [], []
        for _ in range(VECES):
            abres.append(medir(gpu, lambda: qs("panel", "abrir", nombre, arg), 1.5, "irokai-" + nombre, capas))
            quietos.append(medir(gpu, lambda: None, 2))
            cierres.append(medir(gpu, lambda: qs("panel", "cerrar"), 1.2))
            time.sleep(0.4)
        m1 = rss(pid_qs())
        med = lambda l, k: (sorted(x[k] for x in l if x[k] is not None) or [None])[len([x for x in l if x[k] is not None]) // 2]
        fila = {"accion": etiqueta, "lat_ms": med(abres, "lat_ms"), "abrir_qs_ms": med(abres, "qs_ms"), "abrir_hypr_ms": med(abres, "hypr_ms"),
                "abrir_gpu": med(abres, "gpu_media"), "abrir_gpu_pico": med(abres, "gpu_pico"), "cerrar_qs_ms": med(cierres, "qs_ms"),
                "cerrar_gpu": med(cierres, "gpu_media"), "quieto_qs_ms": med(quietos, "qs_ms"), "quieto_gpu": med(quietos, "gpu_media"), "rss_antes": m0, "rss_despues": m1, "veces": VECES, "crudo": {"abrir": abres, "cerrar": cierres}}
        res["acciones"].append(fila)
        print(f"{etiqueta:28} {str(fila['lat_ms']):>7} {str(fila['abrir_qs_ms']):>12} {str(fila['abrir_hypr_ms']):>8} {str(fila['abrir_gpu']):>6} "
              f"{str(fila['abrir_gpu_pico']):>5} │ {str(fila['quieto_qs_ms']):>13} {str(fila['quieto_gpu']):>5} │ {str(fila['cerrar_qs_ms']):>10} {str(fila['cerrar_gpu']):>5} │ {m0} → {m1} MB", flush=True)
    gpu.parar()
    json.dump(res, open(SALIDA, "w"), indent=1, ensure_ascii=False)


if __name__ == "__main__":
    main()
