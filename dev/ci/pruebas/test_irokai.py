#!/usr/bin/env python3
"""Pruebas unitarias de Irokai: la lógica de cada pieza, por separado y sin tocar la sesión.

Cada prueba trabaja en una carpeta temporal, con comandos simulados (hyprctl, noctalia, sudo…) cuando hace falta
y con una clave de firma DESECHABLE (nunca la del autor). Las usa la CI en cada push y se pueden lanzar en local:
    python3 -m unittest discover -s dev/ci/pruebas -v
"""
import base64, json, os, re, shlex, shutil, stat, subprocess, sys, tempfile, textwrap, time, unittest, warnings, zipfile
warnings.simplefilter("ignore", ResourceWarning)   # archivos de prueba escritos de una línea

os.environ["IROKAI_PRUEBAS"] = "1"   # sin licencia: las pruebas usan Irokai como si estuviera activada
REPO = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
SHARE = os.path.join(REPO, "share")
TIENE = lambda p: shutil.which(p) is not None


def run(cmd, env=None, cwd=None, entrada=None, timeout=120):
    return subprocess.run(cmd, capture_output=True, text=True, env=env, cwd=cwd, input=entrada, timeout=timeout)


def stub(carpeta, nombre, cuerpo="exit 0"):
    """Comando simulado (script de shell) en `carpeta`."""
    p = os.path.join(carpeta, nombre)
    with open(p, "w") as f:
        f.write("#!/bin/bash\n" + textwrap.dedent(cuerpo) + "\n")
    os.chmod(p, 0o755)
    return p


class Temporal(unittest.TestCase):
    def setUp(self):
        self.t = tempfile.mkdtemp(prefix="irokai-prueba-")
        self.stubs = os.path.join(self.t, "stub"); os.makedirs(self.stubs)
        self.home = os.path.join(self.t, "home"); os.makedirs(self.home)
        # Nada de tocar el escritorio de verdad: con el HOME temporal, un «pkill -x mpvpaper» o «noctalia msg …» seguía
        # actuando sobre la sesión real (al pasar las pruebas se iba el fondo animado). Cada prueba puede poner los suyos.
        # «kitten» también: kitty_colores habla con TODAS las kitty abiertas por sus sockets abstractos (/proc/net/unix es de
        # todo el sistema) y les ponía los colores de la prueba a las terminales de verdad (02/12/2026)
        for c in ("pkill", "killall", "noctalia", "hyprctl", "systemctl", "notify-send", "mpvpaper", "kitty", "kitten", "pw-play",
                  "wf-recorder", "hyprpicker", "grim", "slurp", "wl-copy"):
            stub(self.stubs, c)

    def tearDown(self):
        shutil.rmtree(self.t, ignore_errors=True)

    def env(self, **extra):
        e = {"HOME": self.home, "PATH": f"{self.stubs}:/usr/bin:/bin", "LANG": "C.UTF-8", "TERM": "dumb",
             "XDG_RUNTIME_DIR": self.t}
        e.update(extra)
        return e


# ───────────────────────── actualizar el sistema con seguridad ─────────────────────────
class ActualizarSeguro(Temporal):
    def calcula(self, pendientes, certificado=None, probado=None):
        p = os.path.join(self.t, "p.txt"); open(p, "w").write(pendientes)
        compat = os.path.join(self.t, "compat.conf")
        open(compat, "w").write(f'HYPRLAND_PROBADO="{(probado or {}).get("hyprland", "0.56.2")}"\n'
                                f'NOCTALIA_PROBADO="{(probado or {}).get("noctalia", "5.2.1")}"\n'
                                f'QUICKSHELL_PROBADO="{(probado or {}).get("quickshell", "0.3.2")}"\n')
        args = [sys.executable, os.path.join(SHARE, "actualizar_seguro.py"), p, compat]
        if certificado is not None:
            vj = os.path.join(self.t, "v.json"); json.dump({"certificado": certificado}, open(vj, "w")); args.append(vj)
        r = run(args); self.assertEqual(r.returncode, 0, r.stderr)
        lineas = r.stdout.splitlines()
        return (lineas[0].split(",") if lineas and lineas[0] else []), lineas[1:]

    def test_quickshell_de_otra_serie_se_retiene(self):
        # Irokai 3: el escritorio va sobre Quickshell; una serie sin probar (0.4) se retiene, un arreglo (0.3.x) no
        ret, avisos = self.calcula("quickshell 0.3.2-1 -> 0.4.0-1\n")
        self.assertEqual(ret, ["quickshell"]); self.assertTrue(any("quickshell 0.4.0" in a for a in avisos))
        ret, _ = self.calcula("quickshell 0.3.1-1 -> 0.3.3-1\n")
        self.assertEqual(ret, [])

    def test_hyprland_sin_certificar_retiene_toda_su_familia(self):
        ret, avisos = self.calcula("hyprland 0.56.2-1 -> 0.57.0-1\nhyprutils 0.10-1 -> 0.11-1\naquamarine 0.9-1 -> 0.10-1\nfirefox 1-1 -> 2-1\n",
                                   {"hyprland": ["0.56"], "noctalia": ["5.2"]})
        self.assertEqual(sorted(ret), ["aquamarine", "hyprland", "hyprutils"])
        self.assertNotIn("firefox", ret)
        self.assertTrue(any("0.57" in a for a in avisos))

    def test_misma_serie_no_se_retiene(self):
        ret, _ = self.calcula("hyprland 0.56.2-1 -> 0.56.3-1\nnoctalia 5.2.1-1 -> 5.2.4-1\n", {"hyprland": ["0.56"], "noctalia": ["5.2"]})
        self.assertEqual(ret, [])

    def test_serie_certificada_despues_pasa(self):
        ret, _ = self.calcula("noctalia 5.2.1-1 -> 5.3.0-1\n", {"hyprland": ["0.56"], "noctalia": ["5.2", "5.3"]})
        self.assertEqual(ret, [])

    def test_sin_internet_usa_lo_probado_por_esta_version(self):
        ret, _ = self.calcula("hyprland 0.56.2-1 -> 0.57.0-1\n")            # sin version.json (probado: 0.56)
        self.assertEqual(ret, ["hyprland"])

    def test_noctalia_nunca_se_retiene_en_irokai_3(self):
        # 01/12/2026: retenerla mientras se actualizaba libjxl la dejó sin arrancar (y era el respaldo del escritorio)
        ret, _ = self.calcula("noctalia 5.4.1-1 -> 5.6.0-1\nlibjxl 0.12-1 -> 0.13-1\n", {"hyprland": ["0.56"], "noctalia": ["5.4"]})
        self.assertEqual(ret, [])

    def test_sin_actualizaciones_de_hyprland_ni_noctalia(self):
        ret, avisos = self.calcula("firefox 1-1 -> 2-1\nmesa 25-1 -> 26-1\n", {"hyprland": ["0.56"]})
        self.assertEqual((ret, avisos), ([], []))


# ───────────────────────── prueba de contrato ─────────────────────────
class Contrato(Temporal):
    """Irokai 3: el contrato mira Quickshell (no Noctalia), el motor de colores propio y la API Lua de Hyprland."""
    def simula(self, sin_qs=False, hl_falta=None):
        # qs simulado: «--version» responde (o falla si «sin_qs»); sin WAYLAND_DISPLAY no se cargan módulos QML
        stub(self.stubs, "qs", 'exit 127' if sin_qs else '[ "$1" = --version ] && echo "quickshell 0.3.2"; exit 0')
        falta = f'*"hl.{hl_falta}"*) echo "error"; exit 1 ;;' if hl_falta else ""
        stub(self.stubs, "hyprctl", f"""
            case "$1" in
              version) echo '{{"tag":"v0.56.2"}}' ;;
              configerrors) echo "" ;;
              monitors) echo '[{{"name":"HDMI-A-1","width":1920,"height":1080,"refreshRate":60,"availableModes":[],"disabled":false,"mirrorOf":"none","activeWorkspace":{{}}}}]' ;;
              eval) case "$2" in {falta} *) echo ok ;; esac ;;
            esac""")
        for p in ["mpvpaper", "kitty", "fastfetch", "wf-recorder", "grim", "slurp", "wl-copy", "cava", "ffmpeg"]:
            if not TIENE(p): stub(self.stubs, p)
        env = self.env(); env.pop("WAYLAND_DISPLAY", None)
        return run([sys.executable, os.path.join(SHARE, "contrato.py"), "--json"], env=env)

    @unittest.skipUnless(TIENE("magick") or TIENE("convert"), "falta ImageMagick")
    def test_todo_presente_pasa(self):
        r = self.simula()
        d = json.loads(r.stdout)
        self.assertTrue(d["ok"], [x for x in d["resultados"] if not x["ok"]])
        self.assertEqual(r.returncode, 0)

    def test_falta_quickshell(self):
        r = self.simula(sin_qs=True)
        d = json.loads(r.stdout)
        self.assertFalse(d["ok"]); self.assertEqual(r.returncode, 1)
        self.assertTrue(any("Quickshell" in x["que"] and not x["ok"] for x in d["resultados"]))

    def test_falta_una_funcion_lua_de_hyprland(self):
        r = self.simula(hl_falta="layer_rule")
        d = json.loads(r.stdout)
        self.assertTrue(any("hl.layer_rule" in x["detalle"] for x in d["resultados"]))


# ───────────────────────── licencias y firma de actualizaciones ─────────────────────────
@unittest.skipUnless(TIENE("openssl"), "falta openssl")
class Firma(Temporal):
    def setUp(self):
        super().setUp()
        self.priv = os.path.join(self.t, "priv.pem"); self.pub = os.path.join(self.t, "pub.pem")
        run(["openssl", "genpkey", "-algorithm", "ed25519", "-out", self.priv])
        run(["openssl", "pkey", "-in", self.priv, "-pubout", "-out", self.pub])
        self.share = os.path.join(self.t, "share"); os.makedirs(self.share)
        shutil.copy(self.pub, os.path.join(self.share, "licencia.pub"))   # (la pública que firma las actualizaciones)

    def firma(self, datos: bytes) -> bytes:
        d = os.path.join(self.t, "d"); open(d, "wb").write(datos)
        return subprocess.run(["openssl", "pkeyutl", "-sign", "-inkey", self.priv, "-rawin", "-in", d], capture_output=True).stdout


# ───────────────────────── actualizar Irokai desde un zip ─────────────────────────
@unittest.skipUnless(TIENE("openssl") and TIENE("git"), "falta openssl o git")
class ActualizarIrokai(Firma):
    def setUp(self):
        super().setUp()
        # instalación «de cliente» (sin .git) con la clave pública de pruebas
        self.inst = os.path.join(self.home, "irokai")
        archivos = run(["git", "ls-files"], cwd=REPO).stdout.split("\n")
        for f in filter(None, archivos):
            if f.startswith(("marketing/", "dev/", "planes/", ".github/")): continue
            os.makedirs(os.path.dirname(os.path.join(self.inst, f)), exist_ok=True)
            shutil.copy2(os.path.join(REPO, f), os.path.join(self.inst, f))
        shutil.copy(self.pub, os.path.join(self.inst, "share", "licencia.pub"))
        open(os.path.join(self.inst, "VERSION"), "w").write("9.0.0\n")
        os.makedirs(os.path.join(self.home, ".config", "irokai"))   # sin licencia: Irokai es libre y se actualiza igual
        for c in ["hyprctl", "noctalia", "systemctl", "notify-send", "pw-play", "kitten", "update-desktop-database",
                  "dbus-update-activation-environment", "wl-copy", "sudo", "pacman", "curl"]:
            stub(self.stubs, c)

    def zip_version(self, version, manipular=False):
        b = os.path.join(self.t, f"build-{version}"); shutil.copytree(self.inst, os.path.join(b, "irokai"))
        open(os.path.join(b, "irokai", "VERSION"), "w").write(version + "\n")
        lista = run(["bash", "-c", "find . -type f ! -name FIRMA | LC_ALL=C sort | xargs -d '\\n' sha256sum"], cwd=os.path.join(b, "irokai")).stdout
        lp = os.path.join(b, "lista"); open(lp, "w").write(lista)
        firma = subprocess.run(["openssl", "pkeyutl", "-sign", "-inkey", self.priv, "-rawin", "-in", lp], capture_output=True).stdout
        open(os.path.join(b, "irokai", "FIRMA"), "w").write(base64.b64encode(firma).decode())
        if manipular:
            with open(os.path.join(b, "irokai", "bin", "irokai"), "a") as f: f.write('\necho "código ajeno"\n')
        z = os.path.join(self.t, f"irokai-{version}.zip")
        with zipfile.ZipFile(z, "w") as zf:
            for raiz, _, fs in os.walk(os.path.join(b, "irokai")):
                for f in fs:
                    p = os.path.join(raiz, f); zf.write(p, os.path.relpath(p, b))
        return z

    def irokai(self, *args):
        return run(["bash", os.path.join(self.inst, "bin", "irokai"), *args], env=self.env(), entrada="s\n", timeout=300)

    def version(self):
        return open(os.path.join(self.inst, "VERSION")).read().strip()

    def test_instala_version_firmada_y_vuelve_atras(self):
        r = self.irokai("actualizar", "irokai", self.zip_version("9.0.1"))
        self.assertEqual(self.version(), "9.0.1", r.stdout + r.stderr)
        self.assertTrue(os.path.isdir(os.path.join(self.home, ".local/share/irokai/versiones/9.0.0")))
        self.irokai("actualizar", "volver")
        self.assertEqual(self.version(), "9.0.0")

    def test_rechaza_zip_manipulado(self):
        r = self.irokai("actualizar", "irokai", self.zip_version("9.0.1", manipular=True))
        self.assertEqual(self.version(), "9.0.0")
        self.assertIn("firma no coincide", r.stdout + r.stderr)

    def test_no_baja_de_version_sin_forzar(self):
        r = self.irokai("actualizar", "irokai", self.zip_version("8.9.9"))
        self.assertEqual(self.version(), "9.0.0"); self.assertIn("Ya tienes", r.stdout + r.stderr)


# ───────────────────────── pantallas ─────────────────────────
class Pantallas(Temporal):
    def prepara(self, cable=True, hdmi_listado=True):
        mons = [{"name": "eDP-1", "width": 1920, "height": 1080, "availableModes": ["1920x1080@60.00Hz", "1920x1080@144.00Hz"]}]
        if hdmi_listado:
            mons.append({"name": "HDMI-A-1", "width": 1920, "height": 1080, "availableModes": ["1920x1080@60.00Hz"]})
        stub(self.stubs, "hyprctl", f"""
            case "$1" in
              monitors) echo '{json.dumps(mons)}' ;;
              eval) echo ok ;;
              *) exit 0 ;;
            esac""")
        stub(self.stubs, "notify-send")
        sysd = os.path.join(self.t, "sys", "class", "drm")
        for n, est in (("card1-eDP-1", "connected"), ("card1-HDMI-A-1", "connected" if cable else "disconnected")):
            os.makedirs(os.path.join(sysd, n)); open(os.path.join(sysd, n, "status"), "w").write(est + "\n")
        os.makedirs(os.path.join(self.home, ".config", "hypr", "config"), exist_ok=True)
        os.makedirs(os.path.join(self.home, ".local", "bin"), exist_ok=True)
        return self.env(IROKAI_SYS=os.path.join(self.t, "sys"), SILENCIO="1")

    def aplica(self, env, *args):
        r = run(["bash", os.path.join(REPO, "bin", "pantallas"), *args], env=env)
        lua = os.path.join(self.home, ".config/hypr/config/pantallas.lua")
        return r, (open(lua).read() if os.path.exists(lua) else ""), \
            open(os.path.join(self.home, ".config/hypr/.modo-pantallas")).read().strip() if os.path.exists(os.path.join(self.home, ".config/hypr/.modo-pantallas")) else ""

    def lua_valido(self, texto):
        if not TIENE("luac"): return
        p = os.path.join(self.t, "p.lua"); open(p, "w").write(texto)
        self.assertEqual(run(["luac", "-p", p]).returncode, 0, texto)

    def test_solo_externa(self):
        _, lua, modo = self.aplica(self.prepara(), "externa")
        self.assertEqual(modo, "externa")
        self.assertIn('irk_cable("HDMI-A-1")', lua)                          # el portátil solo se apaga si hay cable
        self.assertIn('output = "eDP-1", disabled = true', lua)
        self.assertNotIn('output = "eDP-1", mode', lua.split("if irk_cable")[0])  # sin encender antes el portátil (parpadeo)
        self.lua_valido(lua)

    def test_las_dos(self):
        _, lua, modo = self.aplica(self.prepara(), "ambas")
        self.assertEqual(modo, "ambas")
        self.assertEqual(lua.count("disabled = false"), 2); self.assertNotIn("disabled = true", lua); self.lua_valido(lua)

    def test_solo_portatil(self):
        _, lua, _ = self.aplica(self.prepara(), "portatil")
        self.assertIn('output = "HDMI-A-1", disabled = true', lua); self.lua_valido(lua)

    def test_espejo(self):
        _, lua, _ = self.aplica(self.prepara(), "espejo")
        self.assertIn('mirror = "eDP-1"', lua); self.lua_valido(lua)

    def test_ciclo(self):
        env = self.prepara(); orden = []
        self.aplica(env, "externa")
        for _ in range(4):
            orden.append(self.aplica(env, "ciclo")[2])
        self.assertEqual(orden, ["ambas", "espejo", "portatil", "externa"])

    def test_sin_cable_enciende_el_portatil_y_conserva_el_modo(self):
        self.aplica(self.prepara(), "externa")
        shutil.rmtree(os.path.join(self.t, "sys"))                          # se quita el cable
        env = self.prepara(cable=False, hdmi_listado=False)
        _, lua, modo = self.aplica(env, "restaurar")
        self.assertIn('output = "eDP-1"', lua); self.assertIn("disabled = false", lua)
        self.assertEqual(modo, "externa")                                    # al volver el cable, vuelve «solo externa»

    def test_sin_externa_respeta_la_frecuencia(self):
        # solo el portátil y 60 Hz elegidos en el Centro: antes «preferred» y la pantalla seguía a 144 (04/12/2026)
        env = self.prepara(cable=False, hdmi_listado=False)
        st = os.path.join(env.get("XDG_STATE_HOME") or os.path.join(self.home, ".local", "state"), "irokai"); os.makedirs(st, exist_ok=True)
        open(os.path.join(st, ".hz"), "w").write("60\n")
        _, lua, _ = self.aplica(env, "restaurar")
        self.assertIn('mode = "1920x1080@60.00"', lua); self.lua_valido(lua)


# ───────────────────────── fondos animados: ¿copia ligera? ─────────────────────────
@unittest.skipUnless(TIENE("ffmpeg") and TIENE("ffprobe"), "falta ffmpeg")
class CopiaLigera(Temporal):
    def video(self, nombre, w, h, fps):
        p = os.path.join(self.t, nombre)
        run(["ffmpeg", "-loglevel", "error", "-f", "lavfi", "-i", f"testsrc=size={w}x{h}:rate={fps}", "-t", "1",
             "-c:v", "libx264", "-preset", "ultrafast", "-pix_fmt", "yuv420p", p])
        return p

    def decide(self, ruta):
        f = os.path.join(self.t, "f.sh")
        cuerpo = re.search(r"(?ms)^gif_a_video\(\) \{.*?^\}", open(os.path.join(REPO, "bin", "irokai")).read()).group(0)
        open(f, "w").write("tiene(){ command -v \"$1\" >/dev/null; }\ntam_pantalla(){ echo 1920 1080; }\n"
                           f"CACHE={self.t}/cache\n{cuerpo}\nffmpeg(){{ :; }}\ngif_a_video \"$1\"\n")
        return run(["bash", f, ruta]).stdout.strip()

    def test_1080p_30fps_se_usa_tal_cual(self):
        v = self.video("normal.mp4", 1920, 1080, 30); self.assertEqual(self.decide(v), v)
        self.assertFalse(os.path.exists(os.path.join(self.t, "cache/animados/normal.mp4.tmp.mp4")))

    def test_4k_pide_copia(self):
        self.decide(self.video("grande.mp4", 3840, 2160, 24))
        self.assertTrue(os.path.isdir(os.path.join(self.t, "cache", "animados")))   # empezó a crear la copia ligera

    def test_60fps_pide_copia(self):
        self.decide(self.video("rapido.mp4", 1280, 720, 60))
        self.assertTrue(os.path.isdir(os.path.join(self.t, "cache", "animados")))


# ───────────────────────── scripts de share/ ─────────────────────────
@unittest.skipUnless(TIENE("magick"), "falta ImageMagick")
class Imagenes(Temporal):
    def imagen(self, ruta, w=640, h=360, colores="#c62828-#1a237e"):
        os.makedirs(os.path.dirname(ruta), exist_ok=True)
        run(["magick", "-size", f"{w}x{h}", f"gradient:{colores}", ruta]); return ruta

    def test_paleta_de_una_imagen(self):
        r = run([sys.executable, os.path.join(SHARE, "paleta.py"), self.imagen(os.path.join(self.t, "a.png"))])
        self.assertEqual(r.returncode, 0, r.stderr)
        for clave in ("ACENTO_IMG=", "ESTETICA_AUTO="): self.assertIn(clave, r.stdout)

    def test_copia_a_tamano_de_pantalla(self):
        walls, pant = os.path.join(self.t, "walls"), os.path.join(self.t, "pant")
        self.imagen(os.path.join(walls, "anime", "grande.png"), 3840, 2160)
        run([sys.executable, os.path.join(SHARE, "pantalla.py"), walls, pant, "1920", "1080"])
        dim = run(["magick", "identify", "-format", "%wx%h", os.path.join(pant, "anime", "grande.png")]).stdout
        self.assertEqual(dim, "1920x1080")

    def test_limpiar_cache_solo_lo_huerfano(self):
        walls = os.path.join(self.t, "walls"); self.imagen(os.path.join(walls, "a", "existe.png"))
        cache = os.path.join(self.home, ".cache", "irokai", "pantalla", "a"); os.makedirs(cache)
        for n in ("existe.png", "borrado.png"): self.imagen(os.path.join(cache, n))
        r = run([sys.executable, os.path.join(SHARE, "limpiar_cache.py"), walls, "--simular"], env=self.env())
        self.assertEqual(r.returncode, 0, r.stderr)
        self.assertTrue(r.stdout.split()[0] in ("1", "2"), r.stdout)        # nunca cuenta el que existe… (1 copia; 2 si hay miniatura)
        self.assertTrue(os.path.exists(os.path.join(cache, "existe.png")))


@unittest.skipUnless(TIENE("openssl"), "falta openssl")
class SinLicencia(Temporal):
    """Irokai es libre (GPL): ninguna orden pide licencia, ni el instalador, ni al arrancar, ni al actualizar."""
    def test_cli_sin_bloqueo_de_licencia(self):
        t = open(os.path.join(REPO, "bin", "irokai")).read()
        for n in ("licencia_local", "licencia_valida", "licencia_comprobar", "cmd_licencia", "es_autor", "Irokai sin licencia"):
            self.assertNotIn(n, t)

    def test_instalador_no_pide_clave(self):
        for f in ("install.sh", "uninstall.sh"):
            t = open(os.path.join(REPO, f)).read()
            self.assertNotIn("licencia activar", t); self.assertNotIn("licencia desactivar", t); self.assertNotIn("IROKAI_CLAVE", t)

    def test_una_orden_cualquiera_funciona_sin_licencia(self):
        env = self.env(); env.pop("IROKAI_PRUEBAS", None)
        r = run(["bash", os.path.join(REPO, "bin", "irokai"), "canal"], env=env)
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr); self.assertNotIn("licencia", (r.stdout + r.stderr).lower())


class AvisoActualizacion(Temporal):
    """Al arrancar: si la web anuncia una versión más nueva, se guarda para el aviso y el Centro; si no, se borra."""
    def comprueba(self, version_web, version_local="2.0.1"):
        web = os.path.join(self.t, "web"); os.makedirs(web)
        json.dump({"version": version_web}, open(os.path.join(web, "version.json"), "w"))
        st = os.path.join(self.home, ".local/state/irokai"); os.makedirs(st, exist_ok=True)
        cuerpo = re.search(r"(?ms)^aviso_actualizacion\(\) \{.*?^\}", open(os.path.join(REPO, "bin", "irokai")).read()).group(0)
        vm = re.search(r"(?m)^version_mayor\(\).*$", open(os.path.join(REPO, "bin", "irokai")).read()).group(0)
        vm += "".join("\n" + re.search(rf"(?ms)^{n}\(\) \{{.*?^\}}", open(os.path.join(REPO, "bin", "irokai")).read()).group(0) for n in ("canal_efectivo", "json_actualizacion"))   # canal (2.2.8)
        share = os.path.join(self.t, "share"); os.makedirs(share); open(os.path.join(share, "tienda.conf"), "w").write(f"TIENDA_URL=file://{web}\n")
        open(os.path.join(self.t, "VERSION"), "w").write(version_local)
        f = os.path.join(self.t, "f.sh")
        open(f, "w").write(f"SHARE={share}\nIROKAI_HOME={self.t}\nSTATE={st}\naviso(){{ echo AVISO \"$1\"; }}\n{vm}\n{cuerpo}\naviso_actualizacion\n")
        r = run(["bash", f]); marca = os.path.join(st, ".actualizacion")
        return r.stdout, (open(marca).read().strip() if os.path.exists(marca) else "")

    def test_version_nueva_avisa_y_se_guarda(self):
        salida, marca = self.comprueba("2.0.2")
        self.assertIn("AVISO Irokai 2.0.2 disponible", salida); self.assertEqual(marca, "2.0.2")

    def test_al_dia_no_avisa(self):
        salida, marca = self.comprueba("2.0.1")
        self.assertNotIn("AVISO", salida); self.assertEqual(marca, "")


class FavoritosYOcultos(Temporal):
    """♥ y ocultar en el selector: «fondo aleatorio» no saca ocultos y, con «solo favoritos», solo esos."""
    def setUp(self):
        super().setUp()
        self.w = os.path.join(self.home, "Imágenes", "Wallpapers", "cat"); os.makedirs(self.w)
        self.f = [os.path.join(self.w, f"f{i}.jpg") for i in range(3)]
        for x in self.f: open(x, "w").write("x")

    def irokai(self, *a):
        return run(["bash", os.path.join(REPO, "bin", "irokai"), *a], env=self.env(IROKAI_PRUEBAS="1"))

    def lista(self):
        r = run([sys.executable, os.path.join(SHARE, "fondos_lista.py"), os.path.dirname(self.w), os.path.join(self.t, "m"), ""], env=self.env())
        d = json.loads(r.stdout)["fondos"]
        self.assertTrue(all(isinstance(x["t"], int) for x in d))                                  # fecha para «más nuevos»
        return {x["o"]: x["f"] for x in d}

    def test_favorito_y_ocultar(self):
        self.assertEqual(self.irokai("fondo", "favorito", self.f[0], "si").returncode, 0)
        self.assertEqual(self.irokai("fondo", "favorito", self.f[0], "si").returncode, 0)        # dos veces: una línea
        self.assertEqual(open(os.path.join(self.home, ".config/irokai/fondos-favoritos")).read().count("f0.jpg"), 1)
        self.assertEqual(self.irokai("fondo", "ocultar", self.f[1]).returncode, 0)
        l = self.lista()
        self.assertTrue(l[self.f[0]]); self.assertFalse(l[self.f[2]]); self.assertNotIn(self.f[1], l)
        cuerpo = open(os.path.join(REPO, "bin", "irokai")).read()
        self.assertIn('lista_aleatorio "$2"', cuerpo)
        self.irokai("fondo", "mostrar", self.f[1]); self.irokai("fondo", "favorito", self.f[0])   # sin si/no: lo cambia
        l = self.lista(); self.assertIn(self.f[1], l); self.assertFalse(l[self.f[0]])

    def test_aleatorio_solo_entre_favoritos(self):
        lib = re.search(r"(?ms)^FAVORITOS=.*?^}\nmarcar_fondo", open(os.path.join(REPO, "bin", "irokai")).read()).group(0)[:-len("marcar_fondo")]
        cfg = os.path.join(self.t, "c"); os.makedirs(cfg)
        open(os.path.join(cfg, "fondos-favoritos"), "w").write(self.f[2] + "\n")
        open(os.path.join(cfg, "fondos-ocultos"), "w").write(self.f[0] + "\n")
        base = f'USERCFG={cfg}; WALLS={os.path.dirname(self.w)}; ANIM_DIR=/nada; IMG_RE=".*\\.jpg$"\n{lib}\n'
        todos = run(["bash", "-c", base + "lista_aleatorio"]).stdout.split()
        self.assertEqual(sorted(todos), [self.f[1], self.f[2]])                                  # sin el oculto
        solo = run(["bash", "-c", base + "FONDOS_SOLO_FAVORITOS=si; lista_aleatorio"]).stdout.split()
        self.assertEqual(solo, [self.f[2]])

    def test_aleatorio_no_repite_el_actual(self):
        # con pocos fondos «aleatorio» sacaba a menudo el que ya estaba y parecía que no hacía nada
        src = open(os.path.join(REPO, "bin", "irokai")).read()
        lib = re.search(r"(?ms)^FAVORITOS=.*?^}\nmarcar_fondo", src).group(0)[:-len("marcar_fondo")]
        rama = re.search(r"(?ms)^        aleatorio\) # otro distinto.*?poner_fondo \"\$f\" ;;\n", src).group(0)
        cfg = os.path.join(self.t, "c"); os.makedirs(cfg)
        open(os.path.join(cfg, "fondos-ocultos"), "w").write(self.f[0] + "\n")
        base = (f'USERCFG={cfg}; WALLS={os.path.dirname(self.w)}; ANIM_DIR=/nada; IMG_RE=".*\\.jpg$"\n{lib}\n'
                'poner_fondo() { echo "$1"; }\n')
        prueba = base + f'cur={self.f[1]}\nfor i in $(seq 25); do case aleatorio in\n{rama}esac; done\n'
        salen = set(run(["bash", "-c", prueba]).stdout.split())
        self.assertEqual(salen, {self.f[2]})
        # si solo queda el actual, ese (no se queda sin hacer nada)
        open(os.path.join(cfg, "fondos-ocultos"), "a").write(self.f[2] + "\n")
        self.assertEqual(run(["bash", "-c", prueba]).stdout.split()[:1], [self.f[1]])


class ColoresFijos(Temporal):
    def test_colores_salen_de_la_imagen_bloqueada(self):
        src = open(os.path.join(REPO, "bin", "irokai")).read()
        lib = "\n".join(re.search(rf"(?m)^{n}\(\).*$", src).group(0) for n in ("imagen_actual", "colores_fijos", "imagen_colores"))
        st = os.path.join(self.t, "st"); os.makedirs(st); img = os.path.join(self.t, "fijo.png"); open(img, "w").write("x")
        open(os.path.join(st, "fondo"), "w").write("/fondo/actual.jpg\n")
        base = f"STATE={st}; FIJOS={st}/colores-fijos\n" + re.search(r"(?ms)^imagen_actual\(\).*?^}", src).group(0) + "\n" + lib.split("\n", 1)[1] + "\n"
        self.assertEqual(run(["bash", "-c", base + "imagen_colores"]).stdout.strip(), "/fondo/actual.jpg")
        open(os.path.join(st, "colores-fijos"), "w").write(img + "\n")
        self.assertEqual(run(["bash", "-c", base + "imagen_colores"]).stdout.strip(), img)
        os.remove(img)                                                     # la imagen bloqueada ya no existe → del fondo
        self.assertEqual(run(["bash", "-c", base + "imagen_colores"]).stdout.strip(), "/fondo/actual.jpg")
        self.assertIn('esquema="custom IrokaiFija"', src)


class AvisosBateria(Temporal):
    """Batería baja (20/10/5 %) y cargada, una sola vez cada uno; el gancho de Noctalia se añade sin tocar los demás.
    Irokai 3: el aviso lo enseña Irokai Shell («qs … ipc call aviso mostrar …»)."""
    def setUp(self):
        super().setUp()
        self.bat = os.path.join(self.t, "ps", "BAT1"); os.makedirs(self.bat)
        stub(self.stubs, "qs", f'echo "$*" >> {self.t}/noct.log')

    def evento(self, pc, est):
        open(os.path.join(self.bat, "capacity"), "w").write(f"{pc}\n"); open(os.path.join(self.bat, "status"), "w").write(est + "\n")
        run(["bash", os.path.join(REPO, "bin", "irokai"), "_evento", "bateria-cambio"],
            env=self.env(IROKAI_PRUEBAS="1", IROKAI_BATERIA=os.path.dirname(self.bat), AVISO_S="0"))
        try: return open(os.path.join(self.t, "noct.log")).read().count("aviso mostrar Batería")
        except OSError: return 0

    def test_avisa_una_vez_por_umbral(self):
        self.assertEqual(self.evento(50, "Discharging"), 0)
        self.assertEqual(self.evento(20, "Discharging"), 1)
        self.assertEqual(self.evento(19, "Discharging"), 1)          # mismo umbral: no repite
        self.assertEqual(self.evento(10, "Discharging"), 2)
        self.assertEqual(self.evento(100, "Full"), 3)
        self.assertEqual(self.evento(100, "Full"), 3)

    def test_gancho_migracion(self):
        c = os.path.join(self.t, "config.toml")
        open(c, "w").write('[hooks]\nwallpaper_changed = "x"\n\n[osd]\nenabled = true\n')
        for _ in range(2): run([sys.executable, os.path.join(SHARE, "ganchos.py"), c])
        import tomllib
        d = tomllib.load(open(c, "rb"))
        self.assertEqual(d["hooks"]["battery_percentage_changed"], "~/.local/bin/irokai _evento bateria-cambio")
        self.assertEqual(d["hooks"]["wallpaper_changed"], "x"); self.assertTrue(d["osd"]["enabled"])


class ColoresAMedida(Temporal):
    """Intensidad (suave…intensa) y color principal: paleta_viva.py con k y --acento."""
    PAL = {"colors": {"primary": {"dark": "#d08040"}, "secondary": {"dark": "#4060d0"}, "tertiary": {"dark": "#40c070"},
                      "surface": {"dark": "#201810"}, "surface_variant": {"dark": "#302820"}, "outline": {"dark": "#605040"}}}

    def gen(self, *extra):
        src = os.path.join(self.t, "p.json"); json.dump(self.PAL, open(src, "w")); out = os.path.join(self.t, "o.json")
        self.assertEqual(run([sys.executable, os.path.join(SHARE, "paleta_viva.py"), src, out, *extra]).returncode, 0)
        return json.load(open(out))["dark"]

    def sat(self, h):
        import colorsys
        return colorsys.rgb_to_hls(*(int(h[i:i + 2], 16) / 255 for i in (1, 3, 5)))[2]

    def test_acento_intercambia(self):
        n, s2, t3 = self.gen("0"), self.gen("0", "--acento", "secondary"), self.gen("0", "--acento", "tertiary")
        self.assertEqual((s2["mPrimary"], s2["mSecondary"]), (n["mSecondary"], n["mPrimary"]))
        self.assertEqual((t3["mPrimary"], t3["mTertiary"]), (n["mTertiary"], n["mPrimary"]))

    def test_intensidad_ordenada(self):
        suave, normal, intensa = (self.sat(self.gen(k)["mPrimary"]) for k in ("-0.6", "0", "1.4"))
        self.assertLess(suave, normal); self.assertLess(normal, intensa)


class Reparar(Temporal):
    """«irokai reparar»: repone enlaces y la terminal de Irokai sin tocar lo que ya es de Irokai."""
    def test_repone_enlaces_y_terminal(self):
        for n in ("noctalia", "hyprctl", "systemctl", "pgrep", "magick", "kitty"): stub(self.stubs, n)
        cfg = os.path.join(self.home, ".config")
        os.makedirs(os.path.join(cfg, "kitty")); open(os.path.join(cfg, "kitty", "kitty.conf"), "w").write("font_size 20\n")
        os.makedirs(os.path.join(cfg, "starship")); shutil.copy(os.path.join(REPO, "config", "starship.toml"), os.path.join(cfg, "starship.toml"))
        open(os.path.join(cfg, "starship.toml"), "a").write("# mío\n")
        r = run(["bash", os.path.join(REPO, "bin", "irokai"), "reparar"], env=self.env(IROKAI_PRUEBAS="1"), timeout=120)
        self.assertIn("Comandos y enlaces", r.stdout, r.stderr[-500:])
        self.assertEqual(os.readlink(os.path.join(self.home, ".local/bin/fondo")), os.path.join(REPO, "bin", "irokai"))
        self.assertTrue(os.path.islink(os.path.join(cfg, "hypr/config/irokai-atajos.lua")))
        self.assertIn("themes/noctalia.conf", open(os.path.join(cfg, "kitty", "kitty.conf")).read())        # repuesto
        self.assertEqual(open(os.path.join(cfg, "kitty", "kitty.conf.antes-de-reparar")).read(), "font_size 20\n")
        self.assertTrue(open(os.path.join(cfg, "starship.toml")).read().endswith("# mío\n"))            # ya era de Irokai: intacto


class CentroJson(Temporal):
    def test_json_valido_con_los_ajustes_nuevos(self):
        for n in ("noctalia", "hyprctl"): stub(self.stubs, n)
        r = run(["bash", os.path.join(REPO, "bin", "irokai"), "_centro-json"], env=self.env(IROKAI_PRUEBAS="1"))
        d = json.loads(r.stdout)
        for k, v in (("COLORES_FIJOS", "no"), ("FONDOS_SOLO_FAVORITOS", "no"), ("COLORES_INTENSIDAD", "normal"), ("COLORES_ACENTO", "primary")):
            self.assertEqual(d["extra"][k], v)


class PaletaDeCadaFondo(Temporal):
    @unittest.skipUnless(TIENE("magick"), "sin ImageMagick")
    def test_paleta_por_peso(self):
        img = os.path.join(self.t, "f.png")   # 3/4 rojo, 1/4 azul
        run(["magick", "-size", "120x80", "xc:#d01010", "-fill", "#1030d0", "-draw", "rectangle 90,0 120,80", img])
        lista = os.path.join(self.t, "l.json"); json.dump({"fondos": [{"o": img, "m": img}]}, open(lista, "w"))
        self.assertEqual(run([sys.executable, os.path.join(SHARE, "colores_fondos.py"), lista], env=self.env()).returncode, 0)
        c = json.load(open(os.path.join(self.home, ".cache/irokai/colores.json")))[img]
        self.assertEqual(c["c"], "rojo"); self.assertTrue(2 <= len(c["p"]) <= 5)   # (+ la mezcla del borde al reducir)
        self.assertTrue(any(int(h[5:7], 16) > 150 and int(h[1:3], 16) < 60 for h in c["p"]), c["p"])           # el azul está
        r, g, b = (int(c["p"][0][i:i + 2], 16) for i in (1, 3, 5)); self.assertGreater(r, 150); self.assertLess(b, 60)


class TemasClasicos(unittest.TestCase):
    # esquemas que trae Noctalia (comprobados con «noctalia msg color-scheme-set builtin X» en 5.4)
    NOCTALIA = {"Catppuccin", "Dracula", "Gruvbox", "Kanagawa", "Nord", "Tokyo-Night", "Ayu", "Eldritch", "Noctalia"}

    def test_estiticas_fijas_bien_formadas(self):
        fijas = 0
        for f in sorted(os.listdir(os.path.join(SHARE, "estilos"))):
            r = run(["bash", "-c", f'source "{os.path.join(SHARE, "estilos", f)}"; echo "$COLORES|$FIJA|$CARPETA|$PALETA_IMAGEN"'])
            colores, fija, carpeta, pal = r.stdout.strip().split("|")
            if fija == "si":
                fijas += 1
                # Irokai 3: el tema sale de share/temas/<nombre>.json (colores_esquema lo copia a la paleta del escritorio)
                self.assertTrue(colores.startswith("builtin "), f)
                self.assertTrue(os.path.isfile(os.path.join(SHARE, "temas", colores[8:].lower() + ".json")), f)
                self.assertEqual((carpeta, pal), ("", "no"), f)
        self.assertGreaterEqual(fijas, 6)
        src = open(os.path.join(REPO, "bin", "irokai")).read()
        self.assertIn('[ "${FIJA:-}" = si ]', src)                       # el gancho del fondo la respeta
        self.assertIn('if [ -n "$CARPETA" ] && [ -d "$WALLS/$CARPETA" ]', src)   # sin carpeta: no pone un fondo al azar


class FondoSegunLaHora(Temporal):
    def test_cambia_solo_al_cambiar_de_tramo(self):
        src = open(os.path.join(REPO, "bin", "irokai")).read()
        lib = re.search(r"(?m)^tramo_del_dia\(\).*$", src).group(0) + "\n" + re.search(r"(?ms)^horario_fondo\(\) \{.*?^}", src).group(0)
        w = os.path.join(self.t, "w"); os.makedirs(os.path.join(w, "noche")); st = os.path.join(self.t, "st"); os.makedirs(st)
        open(os.path.join(w, "noche", "a.jpg"), "w").write("x")
        base = (f"STATE={st}; WALLS={w}; FONDO_NOCHE=noche; FONDO_MANANA=\n"
                f"lista_aleatorio() {{ ls {w}/$1/*; }}\nponer_fondo() {{ echo \"PUESTO $1\"; }}\n{lib}\n")
        sh = lambda hora: run(["bash", "-c", base + "horario_fondo"], env={"IROKAI_HORA": hora, "PATH": "/usr/bin:/bin"}).stdout
        self.assertIn("PUESTO", sh("23"))
        self.assertEqual(sh("02"), "")                 # mismo tramo (noche): no repite
        self.assertEqual(sh("09"), "")                 # mañana sin carpeta: no cambia
        self.assertIn("PUESTO", sh("21"))               # vuelve la noche
        self.assertEqual(run(["bash", "-c", lib.split("\n")[0] + "\ntramo_del_dia"], env={"IROKAI_HORA": "08"}).stdout.strip(), "manana")


class Perfiles(Temporal):
    def irokai(self, *a):
        return run(["bash", os.path.join(REPO, "bin", "irokai"), *a], env=self.env(IROKAI_PRUEBAS="1"))

    def test_guardar_y_volver(self):
        for n in ("noctalia", "hyprctl", "magick", "pw-play"): stub(self.stubs, n)
        st = os.path.join(self.home, ".local/state/noctalia"); os.makedirs(st)
        ajustes = os.path.join(st, "settings.toml"); open(ajustes, "w").write('[dock]\nposition = "left"\n')
        self.irokai("help")   # crea irokai.conf
        conf = os.path.join(self.home, ".config/irokai/irokai.conf")
        open(conf, "a").write("COLORES_INTENSIDAD=viva\n")
        self.assertEqual(self.irokai("perfil", "guardar", "Mi tarde").returncode, 0)
        self.assertEqual(self.irokai("perfil", "lista").stdout.strip(), "Mi tarde")
        open(ajustes, "w").write('[dock]\nposition = "bottom"\n')
        s2 = open(conf).read().replace("COLORES_INTENSIDAD=viva", "COLORES_INTENSIDAD=suave"); open(conf, "w").write(s2)
        self.assertEqual(self.irokai("perfil", "poner", "Mi tarde").returncode, 0)
        self.assertIn('"left"', open(ajustes).read())
        self.assertIn("COLORES_INTENSIDAD=viva", open(conf).read())
        self.assertNotEqual(self.irokai("perfil", "guardar", "../fuera").returncode, 0)            # nombres raros: no
        self.assertEqual(self.irokai("perfil", "borrar", "Mi tarde").returncode, 0)
        self.assertEqual(self.irokai("perfil", "lista").stdout.strip(), "")


class TiendaProbar(Perfiles):
    """«Probar» un escritorio de la tienda: guarda el tuyo, pone el otro y «quedar» se lo queda (los internos «_…» no se ven)."""
    def test_probar_y_quedarselo(self):
        import threading
        from http.server import BaseHTTPRequestHandler, HTTPServer
        for n in ("noctalia", "hyprctl", "magick", "pw-play"): stub(self.stubs, n)
        self.irokai("help")
        self.assertEqual(self.irokai("perfil", "guardar", "Otro").returncode, 0)
        pkg = os.path.join(self.t, "otro.irokai")
        self.assertEqual(self.irokai("perfil", "exportar", "Otro", pkg).returncode, 0)
        self.assertEqual(self.irokai("perfil", "borrar", "Otro").returncode, 0)
        datos = open(pkg, "rb").read()

        class H(BaseHTTPRequestHandler):
            def log_message(self, *a): pass
            def do_GET(self):
                ok = self.path.split("?")[0] == "/tienda/paquete/abc123"
                self.send_response(200 if ok else 404); self.end_headers(); self.wfile.write(datos if ok else b"{}")
        srv = HTTPServer(("127.0.0.1", 0), H); threading.Thread(target=srv.serve_forever, daemon=True).start()
        self.addCleanup(srv.shutdown)
        env = self.env(IROKAI_PRUEBAS="1", IROKAI_TIENDA=f"http://127.0.0.1:{srv.server_port}")
        ir = lambda *a: run(["bash", os.path.join(REPO, "bin", "irokai"), *a], env=env)
        r = ir("tienda", "probar", "abc123", "600")
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        perfiles = os.path.join(self.home, ".config/irokai/perfiles")
        self.assertTrue(os.path.isdir(os.path.join(perfiles, "_antes-de-probar")))
        self.assertTrue(os.path.isdir(os.path.join(perfiles, "_probando")))
        self.assertEqual(ir("perfil", "lista").stdout.strip(), "")                     # los internos no salen
        self.assertTrue(os.path.exists(os.path.join(self.home, ".local/state/irokai/.tienda-probando")))
        # probar OTRO mientras pruebas uno: tu escritorio de antes se conserva (no se guarda el que probabas) y no se acumulan
        marca = os.path.join(perfiles, "_antes-de-probar", "MARCA"); open(marca, "w").write("mío")
        r = ir("tienda", "probar", "abc123", "600")
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        self.assertTrue(os.path.exists(marca), "se perdió tu escritorio de antes")
        self.assertEqual(len([q for q in os.listdir(perfiles) if q.startswith("_probando")]), 1)
        self.assertEqual(ir("tienda", "quedar").returncode, 0)
        quedan = os.listdir(perfiles)
        self.assertNotIn("_antes-de-probar", quedan); self.assertNotIn("_probando", quedan)
        self.assertTrue(any(q.startswith("De la tienda") for q in quedan), quedan)
        self.assertFalse(os.path.exists(os.path.join(self.home, ".local/state/irokai/.tienda-probando")))
        self.assertNotEqual(ir("tienda", "quedar").returncode, 0)                       # ya no estás probando nada
        self.assertNotEqual(ir("tienda", "probar", "../x").returncode, 0)

        # prueba cortada (sesión cerrada en mitad: el temporizador murió): «recuperar» al arrancar te devuelve el tuyo
        self.assertEqual(ir("tienda", "probar", "abc123", "600").returncode, 0)
        estado = os.path.join(self.home, ".local/state/irokai/.tienda-probando")
        lineas = open(estado).read().split("\n")
        self.assertEqual(ir("tienda", "recuperar").returncode, 0)          # temporizador vivo: no toca nada
        self.assertTrue(os.path.exists(estado))
        lineas[3] = "999999999"; open(estado, "w").write("\n".join(lineas))
        self.assertEqual(ir("tienda", "recuperar").returncode, 0)
        self.assertFalse(os.path.exists(estado))
        self.assertFalse([q for q in os.listdir(perfiles) if q.startswith("_")], os.listdir(perfiles))


@unittest.skipIf(not (shutil.which("magick") or shutil.which("convert")), "sin ImageMagick")

class TiendaSubir(Perfiles):
    """«Subir» pone el perfil un momento para la captura y luego te devuelve TU escritorio (antes se quedaba el subido)."""
    def test_subir_devuelve_tu_escritorio(self):
        import threading
        from http.server import BaseHTTPRequestHandler, HTTPServer
        for n in ("noctalia", "magick", "pw-play", "xdg-open"): stub(self.stubs, n)
        stub(self.stubs, "hyprctl", 'case "$1" in monitors) echo \'[{"name":"X","focused":true}]\' ;; activeworkspace) echo \'{"id":1}\' ;; esac')
        stub(self.stubs, "grim", 'for a; do d="$a"; done; printf "\\xff\\xd8\\xff" > "$d"')
        self.irokai("help")
        cfg = os.path.join(self.home, ".config/irokai/apariencia.conf")     # algo que el perfil guarda y pone
        os.makedirs(os.path.dirname(cfg), exist_ok=True)
        with open(cfg, "w") as f: f.write("subible\n")
        self.assertEqual(self.irokai("perfil", "guardar", "Subible").returncode, 0)
        with open(cfg, "w") as f: f.write("mio\n")
        open(os.path.join(self.home, ".config/irokai/licencia"), "w").write("CLAVE=abc\nINSTANCIA=def\n")
        recibido = []

        class H(BaseHTTPRequestHandler):
            def log_message(self, *a): pass
            def do_POST(self):
                recibido.append(self.rfile.read(int(self.headers.get("Content-Length") or 0)))
                self.send_response(200); self.end_headers(); self.wfile.write(b'{"ok": true, "id": "x1y2z3"}')
        srv = HTTPServer(("127.0.0.1", 0), H); threading.Thread(target=srv.serve_forever, daemon=True).start()
        self.addCleanup(srv.shutdown)
        env = self.env(IROKAI_PRUEBAS="1", IROKAI_TIENDA=f"http://127.0.0.1:{srv.server_port}")
        r = run(["bash", os.path.join(REPO, "bin", "irokai"), "tienda", "subir", "Subible"], env=env, entrada="")
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        self.assertTrue(recibido, "no llegó nada a la tienda")
        with open(cfg) as f: self.assertEqual(f.read(), "mio\n", "se quedó puesto el perfil subido")
        self.assertNotIn("_antes-de-subir", os.listdir(os.path.join(self.home, ".config/irokai/perfiles")))

class SoporteSinDatos(Temporal):
    """El informe de soporte quita usuario y equipo sin romper el texto (con sed, un usuario «al» cambiaba cada «al»)."""
    def test_anonimiza_bien(self):
        stub(self.stubs, "hostname", "echo mi.pc")
        stub(self.stubs, "hyprctl", 'case "$1" in monitors) echo "Monitor eDP-1 (ID 0): de al@mi.pc al portatil en mixpc"; echo "  1920x1080@60 at 0x0" ;; esac')
        for n in ("wl-copy", "qs", "noctalia", "kitten"): stub(self.stubs, n)
        r = run(["bash", os.path.join(REPO, "bin", "irokai"), "soporte"], env=self.env(IROKAI_PRUEBAS="1", USER="al"), entrada="")
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        t = open(os.path.join(self.home, "irokai-soporte.txt")).read()
        self.assertIn("de usuario@equipo al portatil en mixpc", t)        # «al» (palabra) y «mixpc» intactos
        self.assertNotIn(self.home, t)


class OrdenDesconocida(Temporal):
    """Una orden que no existe lo dice (antes solo salía la ayuda) y sugiere la parecida si es una errata."""
    def test_dice_cual_y_sugiere(self):
        ir = lambda *a: run(["bash", os.path.join(REPO, "bin", "irokai"), *a], env=self.env(IROKAI_PRUEBAS="1"))
        r = ir("fodno")
        self.assertNotEqual(r.returncode, 0)
        self.assertIn("No existe la orden «fodno»", r.stderr); self.assertIn("irokai fondo", r.stderr)
        r = ir("zzzz")
        self.assertIn("No existe la orden «zzzz»", r.stderr); self.assertNotIn("querías decir", r.stderr)

    def test_subordenes_con_efectos_no_aceptan_cualquier_palabra(self):
        """«limpiar loquesea» limpiaba y pedía sudo; «vscode loquesea» lo configuraba entero; «tiempo loquesea» descargaba;
        «actualizar irokia» (errata) actualizaba todo el sistema."""
        marca = os.path.join(self.t, "llamado")
        for c in ("sudo", "paccache", "paru", "code", "fzf"):
            stub(self.stubs, c, f'echo {c} >> "{marca}"')
        ir = lambda *a: run(["bash", os.path.join(REPO, "bin", "irokai"), *a], env=self.env(IROKAI_PRUEBAS="1"))
        for c in ("pacman", "checkupdates"):
            stub(self.stubs, c, f'echo {c} >> "{marca}"')
        for orden in (("limpiar", "zzz"), ("vscode", "zzz"), ("tiempo", "zzz"), ("actualizar", "irokia")):
            r = ir(*orden)
            self.assertNotEqual(r.returncode, 0, orden)
            self.assertIn("Uso: irokai " + orden[0], r.stderr, orden)
        self.assertFalse(os.path.exists(marca), open(marca).read() if os.path.exists(marca) else "")
        # lo que sí vale sigue valiendo: «vscode es» (en español) llega a configurar VS Code
        self.assertNotIn("Uso:", ir("vscode", "es").stderr)


class Ecualizador(Temporal):
    """«irokai ecualizador»: perfiles de EasyEffects 7 y 8; solo carga uno que existe; sin EasyEffects, lista vacía."""
    def test_lista_y_carga(self):
        ir = lambda *a: run(["bash", os.path.join(REPO, "bin", "irokai"), "ecualizador", *a], env=self.env(IROKAI_PRUEBAS="1"))
        r = ir()
        self.assertEqual((r.returncode, r.stdout), (0, ""))                     # sin EasyEffects
        log = os.path.join(self.t, "ee.log")
        stub(self.stubs, "easyeffects", f'echo "$*" >> "{log}"')
        for d, n in ((".config/easyeffects/output", "Graves"), (".local/share/easyeffects/output", "Voz clara"),
                     (".config/easyeffects/output", "Voz clara")):
            os.makedirs(os.path.join(self.home, d), exist_ok=True)
            open(os.path.join(self.home, d, n + ".json"), "w").write("{}")
        self.assertEqual(ir("lista").stdout.splitlines(), ["Graves", "Voz clara"])   # (sin repetir)
        r = ir("Voz clara")
        self.assertEqual(r.returncode, 0, r.stderr); self.assertEqual(open(log).read().strip(), "-l Voz clara")
        r = ir("Inventado")
        self.assertNotEqual(r.returncode, 0); self.assertEqual(open(log).read().count("\n"), 1)


class Teclado(Temporal):
    """«irokai teclado es,us»: genera irokai/teclado.lua (solo códigos válidos: va dentro de un Lua que ejecuta Hyprland),
    añade Alt+Mayús si tu configuración no tiene otra tecla, y «sistema» lo quita."""
    def test_poner_y_quitar(self):
        log = os.path.join(self.t, "hypr.log")
        opciones = os.path.join(self.t, "opciones")
        open(opciones, "w").write("caps:escape")
        stub(self.stubs, "hyprctl", f"""case "$*" in
  "getoption input:kb_options") echo "str: $(cat '{opciones}')"; echo "set: true" ;;
  "getoption input:kb_layout") echo "str: es"; echo "set: true" ;;
  eval*) echo "$*" >> "{log}"; echo ok ;;
  *) echo "$*" >> "{log}" ;;
esac""")
        ir = lambda *a: run(["bash", os.path.join(REPO, "bin", "irokai"), "teclado", *a], env=self.env(IROKAI_PRUEBAS="1"))
        lua = os.path.join(self.home, ".config/hypr/config/irokai/teclado.lua")
        r = ir("es,us")
        self.assertEqual(r.returncode, 0, r.stderr)
        self.assertIn('kb_layout = "es,us", kb_variant = "", kb_options = "caps:escape,grp:alt_shift_toggle"', open(lua).read())
        self.assertIn("dofile('" + lua + "')", open(log).read())
        # la tecla que puso Irokai no cuenta como tuya: al cambiar a es,fr se vuelve a guardar
        open(opciones, "w").write("caps:escape,grp:alt_shift_toggle")
        ir("es,fr")
        self.assertIn('kb_options = "caps:escape,grp:alt_shift_toggle"', open(lua).read())
        # con tu propia tecla de cambio, no se toca
        open(opciones, "w").write("grp:win_space_toggle")
        ir("es,us")
        self.assertNotIn("kb_options", open(lua).read())
        for malo in ('es"); os.execute("rm', "xx", "es,us,fr,de,it", "ES"):
            self.assertNotEqual(ir(malo).returncode, 0, malo)
        self.assertNotIn("os.execute", open(lua).read())
        r = ir("sistema")
        self.assertEqual(r.returncode, 0, r.stderr)
        self.assertFalse(os.path.exists(lua))
        self.assertIn("reload config-only", open(log).read())

    def test_hyprland_lo_carga(self):
        self.assertIn('pcall(require, "config.irokai.teclado")', open(os.path.join(REPO, "config/hypr/irokai.lua")).read())


class EventoRapido(Temporal):
    """«irokai _evento volumen» (tecla de volumen mantenida: ~25 por segundo) sale enseguida sin sonidos o fuera del modo
    normal, sin leer todo el script; con sonidos sigue sonando."""
    def evento(self, sonidos, modo="normal"):
        cfg = os.path.join(self.home, ".config", "irokai"); os.makedirs(cfg, exist_ok=True)
        open(os.path.join(cfg, "irokai.conf"), "w").write(f"SONIDOS={sonidos}\n")
        st = os.path.join(self.home, ".local", "state", "irokai"); os.makedirs(st, exist_ok=True)
        open(os.path.join(st, "modo"), "w").write(modo + "\n")
        log = os.path.join(self.t, "pw.log"); open(log, "w").close()
        stub(self.stubs, "pw-play", f'echo "$*" >> "{log}"')
        r = run(["bash", os.path.join(REPO, "bin", "irokai"), "_evento", "volumen"], env=self.env(IROKAI_PRUEBAS="1"))
        time.sleep(0.3)
        return r.returncode, open(log).read()

    def test_sin_sonidos_no_suena(self):
        self.assertEqual(self.evento("no"), (0, ""))
        self.assertEqual(self.evento("si", "juego"), (0, ""))

    def test_con_sonidos_suena(self):
        rc, log = self.evento("si")
        self.assertEqual(rc, 0)
        if os.path.exists("/usr/share/sounds/freedesktop/stereo"):
            self.assertNotEqual(log, "")


class VigiaPluginFuera(Temporal):
    """Irokai 3: el temporizador que vigilaba el plugin de Noctalia (cada ~70 s) se apaga al iniciar sesión si sigue
    encendido (en un equipo que cambió de versión sin migración seguía despertándose para nada)."""
    def test_apaga_si_esta(self):
        log = os.path.join(self.t, "sc.log")
        stub(self.stubs, "systemctl", f"""echo "$*" >> "{log}"; case "$*" in *is-enabled*) exit 0 ;; esac""")
        r = run(["bash", "-c", f'source <(sed -n "/^plugin_vigia_fuera() {{/,/^}}/p" "{REPO}/bin/irokai"); tiene() {{ command -v "$1" >/dev/null; }}; plugin_vigia_fuera'], env=self.env())
        self.assertEqual(r.returncode, 0, r.stderr)
        self.assertIn("--user disable --now irokai-plugin.timer", open(log).read())
        self.assertIn("plugin_vigia_fuera;", open(os.path.join(REPO, "bin/irokai")).read())

    def test_no_toca_si_ya_esta_apagado(self):
        log = os.path.join(self.t, "sc.log")
        stub(self.stubs, "systemctl", f"""echo "$*" >> "{log}"; case "$*" in *is-enabled*) exit 1 ;; esac""")
        run(["bash", "-c", f'source <(sed -n "/^plugin_vigia_fuera() {{/,/^}}/p" "{REPO}/bin/irokai"); tiene() {{ command -v "$1" >/dev/null; }}; plugin_vigia_fuera'], env=self.env())
        self.assertNotIn("disable", open(log).read())


class Bateria(Temporal):
    """«irokai bateria»: limitar la carga (charge_control_end_threshold). Sin permiso se guarda y avisa (código 2);
    con permiso se escribe; valores fuera de 60…100 se rechazan; la regla de udev se quita al desinstalar."""
    def test_limite(self):
        sysf = os.path.join(self.t, "charge_control_end_threshold")
        with open(sysf, "w") as f: f.write("100\n")
        ir = lambda *a: run(["bash", os.path.join(REPO, "bin", "irokai"), "bateria", *a], env=self.env(IROKAI_PRUEBAS="1", IROKAI_SYS_BATERIA=sysf))
        if os.geteuid() != 0:                                            # (root escribe aunque sea de solo lectura: la CI va en un contenedor como root)
            os.chmod(sysf, 0o444)
            r = ir("limite", "80")
            self.assertEqual(r.returncode, 2, r.stdout + r.stderr)      # guardado, falta permiso
            self.assertIn("irokai bateria permiso", r.stdout)
        os.chmod(sysf, 0o644)
        r = ir("limite", "80")
        self.assertEqual(r.returncode, 0, r.stderr)
        self.assertEqual(open(sysf).read().strip(), "80")
        for malo in ("50", "101", "80; rm -rf /", ""):
            self.assertNotEqual(ir("limite", malo).returncode, 0, malo)
        self.assertEqual(open(sysf).read().strip(), "80")
        r = run(["bash", os.path.join(REPO, "bin", "irokai"), "bateria"], env=self.env(IROKAI_PRUEBAS="1", IROKAI_SYS_BATERIA=os.path.join(self.t, "no-existe")))
        self.assertNotEqual(r.returncode, 0)                            # portátil sin límite: lo dice
        self.assertIn("90-irokai-bateria.rules", open(os.path.join(REPO, "uninstall.sh")).read())


class Raton(Temporal):
    """«irokai raton»: raton.lua solo con lo que cambias (va dentro de un Lua de Hyprland: valores validados);
    «sistema» lo quita todo."""
    def test_ajustes(self):
        log = os.path.join(self.t, "hypr.log")
        stub(self.stubs, "hyprctl", f"""case "$*" in eval*) echo "$*" >> "{log}"; echo ok ;; *) echo "$*" >> "{log}" ;; esac""")
        ir = lambda *a: run(["bash", os.path.join(REPO, "bin", "irokai"), "raton", *a], env=self.env(IROKAI_PRUEBAS="1"))
        lua = os.path.join(self.home, ".config/hypr/config/irokai/raton.lua")
        r = ir("velocidad", "0,4")
        self.assertEqual(r.returncode, 0, r.stderr)
        self.assertIn("hl.config({ input = { sensitivity = 0.4 } })", open(lua).read())
        ir("toque", "si"); ir("natural", "no"); ir("aceleracion", "no")
        t = open(lua).read()
        self.assertIn('sensitivity = 0.4, accel_profile = "flat", touchpad = { natural_scroll = false, tap_to_click = true }', t)
        for malo in (["velocidad", "2"], ["velocidad", "0.4); os.execute(\"x\")"], ["toque", "quizas"], ["inventado"]):
            self.assertNotEqual(ir(*malo).returncode, 0, malo)
        self.assertNotIn("os.execute", open(lua).read())
        r = ir("sistema")
        self.assertEqual(r.returncode, 0, r.stderr)
        self.assertFalse(os.path.exists(lua))
        self.assertIn("reload config-only", open(log).read())
        self.assertIn('pcall(require, "config.irokai.raton")', open(os.path.join(REPO, "config/hypr/irokai.lua")).read())


class ErrorConAviso(Temporal):
    """Desde un botón del escritorio (IROKAI_AVISAR=1) un error sale como aviso; en la terminal, solo en la terminal."""
    def test_avisa_solo_si_lo_lanza_el_escritorio(self):
        log = os.path.join(self.t, "avisos.log")
        stub(self.stubs, "notify-send", f'echo "$*" >> "{log}"')
        ir = lambda **e: run(["bash", os.path.join(REPO, "bin", "irokai"), "animado", "aleatorio"], env=self.env(IROKAI_PRUEBAS="1", **e))
        r = ir()
        self.assertNotEqual(r.returncode, 0); self.assertIn("No hay vídeos", r.stderr)     # (antes: poner_animado "")
        self.assertFalse(os.path.exists(log))
        ir(IROKAI_AVISAR="1")
        self.assertIn("No hay vídeos", open(log).read())
        qml = open(os.path.join(REPO, "shell/servicios/Irokai.qml")).read()
        self.assertIn('execDetached(["env", "IROKAI_AVISAR=1", bin]', qml)


class JaponesArranca(Temporal):
    """«irokai japones» añade fcitx5 al arranque detrás de la línea del escritorio (con «|| noctalia» detrás no lo hacía)."""
    def test_anade_fcitx5_al_arranque(self):
        stub(self.stubs, "fcitx5")
        au = os.path.join(self.home, ".config/hypr/config/autostart.lua"); os.makedirs(os.path.dirname(au), exist_ok=True)
        with open(au, "w") as f: f.write('hl.on("hyprland.start", function ()\n    hl.exec_cmd("~/.local/bin/irokai _noctalia || noctalia")\nend)\n')
        r = run(["bash", os.path.join(REPO, "bin", "irokai-japones")], env=self.env())
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        t = open(au).read()
        self.assertIn('irokai _noctalia || noctalia")\n    hl.exec_cmd("fcitx5 -d --replace")', t)
        run(["bash", os.path.join(REPO, "bin", "irokai-japones")], env=self.env())   # dos veces: una sola línea
        self.assertEqual(open(au).read().count("fcitx5"), 1)
        # «--solo-arranque» (lo usa la actualización para quien lo activó antes): solo eso, sin perfil de fcitx5
        with open(au, "w") as f: f.write('    hl.exec_cmd("~/.local/bin/irokai _noctalia || noctalia")\n')
        r = run(["bash", os.path.join(REPO, "bin", "irokai-japones"), "--solo-arranque"], env=self.env())
        self.assertEqual(r.returncode, 0, r.stderr); self.assertIn("fcitx5 -d --replace", open(au).read())


class TiempoConElShell(Temporal):
    """Irokai 3: «irokai tiempo ciudad X» se lo dice al shell (IPC «tiempo»), no a Noctalia, y comprueba antes que la ciudad exista."""
    def test_ciudad_por_ipc(self):
        log = os.path.join(self.t, "ipc.log")
        stub(self.stubs, "qs", f'''echo "$*" >> "{log}"
            case "$*" in *"tiempo resumen"*) echo "Madrid: 10°, Despejado" ;; esac''')
        # (la ciudad se busca sin internet en share/ciudades.tsv.gz desde el 08/12/2026)
        ir = lambda *a: run(["bash", os.path.join(REPO, "bin", "irokai"), *a], env=self.env(IROKAI_PRUEBAS="1"))
        r = ir("tiempo", "ciudad", "Madrid")
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        self.assertIn("Madrid: 10°", r.stdout)
        self.assertIn("tiempo ciudad Madrid", open(log).read())
        # una ciudad que no existe no se guarda
        open(log, "w").close()
        r = ir("tiempo", "ciudad", "Qwxzyklandia")
        self.assertNotEqual(r.returncode, 0); self.assertIn("No encuentro", r.stderr)
        self.assertNotIn("tiempo ciudad", open(log).read())


class FondoSoloImagenes(Temporal):
    """«irokai fondo <archivo>» con algo que no es una imagen (un .txt, /etc/passwd) lo dice y no lo pone de fondo."""
    def test_rechaza_lo_que_no_es_imagen(self):
        stub(self.stubs, "qs"); stub(self.stubs, "hyprctl")
        txt = os.path.join(self.t, "notas.txt"); open(txt, "w").write("hola")
        estado = os.path.join(self.home, ".local/state/irokai/fondo")
        antes = open(estado).read() if os.path.exists(estado) else None
        r = run(["bash", os.path.join(REPO, "bin", "irokai"), "fondo", txt], env=self.env(IROKAI_PRUEBAS="1"))
        self.assertNotEqual(r.returncode, 0)
        self.assertIn("no es una imagen", r.stderr)
        self.assertEqual(open(estado).read() if os.path.exists(estado) else None, antes)


class FondoGenerado(Temporal):
    def test_genera_y_lo_pone(self):
        stub(self.stubs, "matugen"); stub(self.stubs, "qs")
        ir = lambda *a: run(["bash", os.path.join(REPO, "bin", "irokai"), *a], env=self.env(IROKAI_PRUEBAS="1"))
        r = ir("fondo", "generar", "degradado")
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        actual = open(os.path.join(self.home, ".local/state/irokai/fondo")).read().strip()
        self.assertIn("/irokai-generados/degradado-", actual); self.assertTrue(os.path.isfile(actual))
        self.assertNotEqual(ir("fondo", "generar", "inventado").returncode, 0)


class EditorDeEsteticas(Temporal):
    def ed(self, *a):
        return run([sys.executable, os.path.join(SHARE, "estilo_editar.py"), os.path.join(SHARE, "estilos"), os.path.join(self.t, "u"), *a])

    def test_edita_una_copia_y_se_restablece(self):
        self.assertEqual(self.ed("poner", "nord", "REDONDEO", "20").returncode, 0)
        self.assertEqual(self.ed("poner", "nord", "KANJI", "雪").returncode, 0)
        copia = os.path.join(self.t, "u", "nord.conf")
        r = run(["bash", "-c", f'source "{copia}"; echo "$REDONDEO|$KANJI|$NOMBRE"'])
        self.assertEqual(r.stdout.strip(), "20|雪|Nord")
        self.assertNotIn("REDONDEO=20", open(os.path.join(SHARE, "estilos", "nord.conf")).read())   # la de serie, intacta
        self.assertTrue(json.loads(self.ed("ver", "nord").stdout)["editada"])
        self.assertEqual(self.ed("restablecer", "nord").returncode, 0); self.assertFalse(os.path.exists(copia))

    def test_nada_ejecutable(self):
        for clave, valor in (("NOMBRE", 'x$(touch /tmp/irokai-mal)'), ("NOMBRE", "a`id`"), ("ACENTO", "zzzzzz"), ("REDONDEO", "99"),
                             ("COLORES", "builtin Nord; rm -rf ~"), ("INVENTADA", "1"), ("KANJI", '"')):
            self.assertNotEqual(self.ed("poner", "nord", clave, valor).returncode, 0, (clave, valor))
        self.assertNotEqual(self.ed("ver", "../../etc/passwd").returncode, 0)


class AtajosEditables(Temporal):
    def setUp(self):
        super().setUp()
        self.binds = os.path.join(self.t, "binds.lua"); open(self.binds, "w").write('hl.bind(mainMod .. " + Q", hl.dsp.window.close())\n')
        self.js, self.lua = os.path.join(self.t, "atajos.json"), os.path.join(self.t, "irokai-atajos-usuario.lua")

    def a(self, *x):
        return run([sys.executable, os.path.join(SHARE, "atajos_usuario.py"), os.path.join(REPO, "config/hypr/irokai-atajos.lua"),
                    self.binds, self.js, self.lua, *x])

    def test_cambiar_choques_y_restablecer(self):
        self.assertNotEqual(self.a("cambiar", "Super+Alt+K", "Super+Q").returncode, 0)          # la usa la base
        self.assertNotEqual(self.a("cambiar", "Super+Alt+K", "Super+M").returncode, 0)          # la usa Irokai
        self.assertNotEqual(self.a("cambiar", "Super+Inventada", "Super+Alt+J").returncode, 0)  # no es de Irokai
        self.assertNotEqual(self.a("cambiar", "Super+Alt+K", "Super+Alt+\"); rm").returncode, 0)
        self.assertEqual(self.a("cambiar", "super + alt + k", "Alt+Super+J").returncode, 0)
        lua = open(self.lua).read()
        self.assertIn('pcall(hl.unbind, "SUPER + ALT + K")', lua); self.assertIn('hl.bind("SUPER + ALT + J", hl.dsp.exec_cmd("qs -c irokai ipc call pantalla cafeina \'\'"))', lua)
        if TIENE("luac"): self.assertEqual(run(["luac", "-p", self.lua]).returncode, 0)
        lista = json.loads(run([sys.executable, os.path.join(SHARE, "atajos.py"), "--json", self.binds,
                                os.path.join(REPO, "config/hypr/irokai-atajos.lua"), self.lua]).stdout)
        teclas = {x["k"]: x["r"] for x in lista}
        self.assertNotIn("Super + Alt + K", teclas); self.assertEqual(teclas["Super + Alt + J"], "SUPER + ALT + K")
        # las órdenes de irokai lanzadas con una tecla avisan si fallan (IROKAI_AVISAR), también en los atajos cambiados
        r_base = re.search(r'(?m)^local R\s*=\s*"([^"]*)"', open(os.path.join(REPO, "config/hypr/irokai-atajos.lua")).read()).group(1)
        self.assertEqual(r_base, "IROKAI_AVISAR=1 ~/.local/bin/irokai ")
        self.assertIn(f'local R   = "{r_base}"', lua)
        self.assertEqual(self.a("cambiar", "Super+Alt+D", "Super+Alt+K").returncode, 0)          # la K ya está libre
        self.assertEqual(self.a("restablecer", "todo").returncode, 0)
        self.assertNotIn("hl.bind", open(self.lua).read())


class CarpetaDeFondos(Temporal):
    def test_cambiar_carpeta(self):
        for n in ("noctalia", "hyprctl", "magick"): stub(self.stubs, n)
        d = os.path.join(self.home, "Mis fondos", "verano"); os.makedirs(d); open(os.path.join(d, "a.jpg"), "w").write("x")
        irk = lambda *a: run(["bash", os.path.join(REPO, "bin", "irokai"), *a], env=self.env(IROKAI_PRUEBAS="1"))
        r = irk("fondos", "carpeta", os.path.join(self.home, "Mis fondos"))
        self.assertEqual(r.returncode, 0, r.stderr); self.assertIn("1 fondos", r.stdout)
        conf = open(os.path.join(self.home, ".config/irokai/irokai.conf")).read()
        self.assertIn('WALLPAPERS="$HOME/Mis fondos"', conf)
        self.assertEqual(irk("fondos", "carpeta").stdout.strip(), os.path.join(self.home, "Mis fondos"))   # con espacios, bien leída
        self.assertNotEqual(irk("fondos", "carpeta", "/no/existe").returncode, 0)
        mala = os.path.join(self.t, 'a$b'); os.makedirs(mala)
        self.assertNotEqual(irk("fondos", "carpeta", mala).returncode, 0)


class TerminalLegible(Temporal):
    def test_colores_ansi_distinguibles_y_legibles(self):
        sys.path.insert(0, SHARE); import terminal_legible as tl, colorsys
        tema = os.path.join(self.t, "k.conf")
        grises = "\n".join(f"color{i} #{'%02x' % (0x50 + i * 9) * 3}" for i in range(16))
        open(tema, "w").write(f"{grises}\nbackground #131313\nforeground #e2e2e2\ncolor1x #000000\n")
        run([sys.executable, os.path.join(SHARE, "terminal_legible.py"), tema])
        c = dict(re.findall(r"(?m)^(color\d+)\s+(#[0-9a-f]{6})$", open(tema).read()))
        for n, tono in tl.TONOS.items():
            for k in (n, n + 8):
                h, l, sat = colorsys.rgb_to_hls(*tl.rgb(c[f"color{k}"]))
                self.assertLess(abs((h * 360 - tono + 180) % 360 - 180), tl.MARGEN, k)
                self.assertGreaterEqual(tl.contraste(c[f"color{k}"], "#131313"), 4.5, k)
        self.assertEqual(c["color0"], "#505050")                                      # negro y blanco no se tocan
        antes = open(tema).read(); run([sys.executable, os.path.join(SHARE, "terminal_legible.py"), tema])
        self.assertEqual(open(tema).read(), antes)                                     # estable: no reescribe en bucle

    def test_tema_claro_oscurece(self):
        sys.path.insert(0, SHARE); import terminal_legible as tl
        self.assertGreaterEqual(tl.contraste(tl.arreglar("#eeeeee", 125, False, "#fafafa"), "#fafafa"), 4.5)


class CerrojoNoSeHereda(unittest.TestCase):
    def test_los_trabajos_en_segundo_plano_sueltan_el_cerrojo(self):
        """Un «( … ) &» lanzado con el cerrojo de la orden (fd 9) lo retenía hasta acabar: el aviso, 1,2 s; la recarga,
        1,2 s; la red de seguridad de «estilo», 2 s. El siguiente cambio de fondo esperaba (estética en 2,3 s → 1,2 s)."""
        src = open(os.path.join(REPO, "bin", "irokai")).read()
        # 8>&-: también el cerrojo del cambio de fondo (fd 8, revisión del 07/11)
        for trozo in ('panel-close irokai/escritorio:panel-aviso >/dev/null 2>&1 ) 8>&- 9>&- &', 'refrescar_hypr ) 8>&- 9>&- &',
                      '( colores_rapidos "$fp" ) 8>&- 9>&- &', 'estilo aplicar "$1" ) 8>&- 9>&- &', '( bienvenida "$e" ) 8>&- 9>&- &'):
            self.assertIn(trozo, src)


class CambioAutomatico(Temporal):
    def test_cada_n_minutos_sin_repetir_el_actual(self):
        src = open(os.path.join(REPO, "bin", "irokai")).read()
        lib = re.search(r"(?ms)^auto_fondo\(\) \{.*?^}", src).group(0)
        st = os.path.join(self.t, "st"); os.makedirs(st); open(os.path.join(st, "fondo"), "w").write("/w/a.jpg\n")
        open(os.path.join(st, ".auto-ultimo"), "w").write("1000\n")
        base = (f"STATE={st}; FONDO_AUTO=30\nlista_aleatorio() {{ printf '/w/a.jpg\\n/w/b.jpg\\n'; }}\n"
                f"poner_fondo() {{ echo \"PUESTO $1\"; }}\n{lib}\nauto_fondo")
        sh = lambda ahora: run(["bash", "-c", base], env={"IROKAI_AHORA": str(ahora), "PATH": "/usr/bin:/bin"}).stdout.strip()
        self.assertEqual(sh(1000 + 10 * 60), "")                     # aún no toca
        self.assertEqual(sh(1000 + 30 * 60), "PUESTO /w/b.jpg")      # toca, y nunca el que ya está
        self.assertEqual(sh(1000 + 35 * 60), "")                     # acaba de cambiar
        self.assertNotIn("wallpaper.automation.enabled true", src)    # el de Noctalia ya no se enciende


class PackDeJuegos(Temporal):
    def juegos(self, multilib=True):
        conf = os.path.join(self.t, "pacman.conf"); open(conf, "w").write("[core]\n" + ("[multilib]\n" if multilib else ""))
        # pacman: nada instalado; en los repos todo menos heroic y el meta de CachyOS
        stub(self.stubs, "pacman", 'case "$1" in -Qq) exit 1;; -Si) case "$2" in heroic-games-launcher-bin|cachyos-gaming-meta) exit 1;; esac; exit 0;; esac')
        stub(self.stubs, "sudo", f'echo "$*" > {self.t}/sudo.log')
        stub(self.stubs, "systemctl")
        return run(["bash", os.path.join(SHARE, "pack_juegos.sh")], env=self.env(IROKAI_PACMAN_CONF=conf))

    def test_instala_solo_lo_que_hay(self):
        r = self.juegos()
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        orden = open(os.path.join(self.t, "sudo.log")).read()
        self.assertIn("pacman -S --needed --noconfirm steam", orden); self.assertIn("wine-staging", orden)   # sin CachyOS: wine-staging
        self.assertNotIn("heroic", orden); self.assertIn("se omiten", r.stdout)

    def test_sin_multilib_avisa_y_no_instala(self):
        r = self.juegos(multilib=False)
        self.assertNotEqual(r.returncode, 0); self.assertIn("multilib", r.stdout)
        self.assertFalse(os.path.exists(os.path.join(self.t, "sudo.log")))

    def test_con_actualizaciones_pendientes_actualiza_antes(self):
        """Regresión 09/11: con 32 actualizaciones pendientes, «pacman -S» daba 404 y firmas no válidas y no instalaba nada."""
        stub(self.stubs, "checkupdates", "echo 'python-cbor2 6.1 -> 6.2'")
        stub(self.stubs, "irokai", f'echo actualizar >> {self.t}/orden.log')
        r = self.juegos()
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        self.assertIn("actualizar", open(os.path.join(self.t, "orden.log")).read())
        self.assertIn("Primero se actualiza el sistema", r.stdout)


class TraducirPantalla(Temporal):
    def test_ocr_y_traduccion(self):
        t = self.t
        stub(self.stubs, "slurp", "echo '0,0 10x10'"); stub(self.stubs, "grim", "echo PNG")
        stub(self.stubs, "tesseract", 'if [ "$1" = --list-langs ]; then printf "List\\neng\\njpn\\n"; else cat >/dev/null; echo "Hello world"; fi')
        stub(self.stubs, "trans", f'echo "$*" > {t}/trans.args; cat > {t}/trans.in; echo "Hola mundo"')
        stub(self.stubs, "wl-copy", f"cat > {t}/portapapeles"); stub(self.stubs, "kitty"); stub(self.stubs, "noctalia")
        r = run(["bash", os.path.join(REPO, "bin", "irokai"), "texto", "traducir"], env=self.env(IROKAI_PRUEBAS="1"))
        self.assertEqual(r.returncode, 0, r.stderr)
        self.assertEqual(open(f"{t}/portapapeles").read(), "Hola mundo")
        self.assertIn(":es", open(f"{t}/trans.args").read()); self.assertEqual(open(f"{t}/trans.in").read(), "Hello world")
        self.assertNotEqual(run(["bash", os.path.join(REPO, "bin", "irokai"), "texto", "traducir", "es;rm"], env=self.env(IROKAI_PRUEBAS="1")).returncode, 0)
        run(["bash", os.path.join(REPO, "bin", "irokai"), "texto"], env=self.env(IROKAI_PRUEBAS="1"))     # sin traducir: el original
        self.assertEqual(open(f"{t}/portapapeles").read(), "Hello world")


class ArchivosDeServicio(unittest.TestCase):
    def test_ninguno_vacio(self):
        """Regresión 30/10: irokai-horario.timer se quedó en 0 bytes y systemd lo trataba como «masked»."""
        d = os.path.join(SHARE, "systemd")
        for f in os.listdir(d):
            s = open(os.path.join(d, f)).read()
            self.assertIn("[Unit]", s, f)
            self.assertTrue(any(x in s for x in ("[Service]", "[Timer]", "[Path]")), f)
            if TIENE("systemd-analyze") and f.endswith(".timer"):
                self.assertNotIn("rror", run(["systemd-analyze", "--user", "verify", os.path.join(d, f)]).stderr, f)


class AppRapida(Temporal):
    def setUp(self):
        super().setUp()
        self.h = os.path.join(self.t, "h"); self.ap = os.path.join(self.h, ".local/share/applications"); os.makedirs(self.ap)
        for i, c in (("mi.navegador", "WebBrowser;"), ("notas", "Office;")):
            open(os.path.join(self.ap, i + ".desktop"), "w").write(f"[Desktop Entry]\nType=Application\nName={i}\nCategories={c}\n")
        stub(self.stubs, "uwsm", f'echo "$*" > {self.t}/lanzado')
        stub(self.stubs, "xdg-mime", 'echo mi.navegador.desktop')
        stub(self.stubs, "hyprctl", 'true'); stub(self.stubs, "noctalia", 'true')

    def irokai(self, *a):
        return run(["bash", os.path.join(REPO, "bin", "irokai"), *a], env=self.env(IROKAI_PRUEBAS="1", HOME=self.h, XDG_CONFIG_HOME=os.path.join(self.h, ".config")))

    def lanzado(self):
        self.assertEqual(self.irokai("app-rapida").returncode, 0)
        return open(os.path.join(self.t, "lanzado")).read().strip()

    def test_elegir_y_volver_al_predeterminado(self):
        self.assertEqual(self.lanzado(), "app -- mi.navegador.desktop")
        self.assertEqual(self.irokai("_ajuste", "APP_RAPIDA", "notas").returncode, 0)
        self.assertEqual(self.lanzado(), "app -- notas.desktop")
        os.remove(os.path.join(self.ap, "notas.desktop"))                    # desinstalada: no se queda sin abrir nada
        self.assertEqual(self.lanzado(), "app -- mi.navegador.desktop")
        self.assertEqual(self.irokai("_ajuste", "APP_RAPIDA", "auto").returncode, 0)
        self.assertEqual(json.loads(self.irokai("app-rapida", "lista").stdout)["actual"], "auto")

    def test_rechaza_ids_raros_o_inexistentes(self):
        self.assertNotEqual(self.irokai("_ajuste", "APP_RAPIDA", "a; rm x").returncode, 0)
        self.assertNotEqual(self.irokai("_ajuste", "APP_RAPIDA", "no-instalada").returncode, 0)

    def test_navegadores_primero(self):
        env = self.env(HOME=self.h)
        l = json.loads(run([sys.executable, os.path.join(SHARE, "apps.py"), "--rapida"], env=env).stdout)
        ids = [a["id"] for a in l]
        self.assertLess(ids.index("mi.navegador"), ids.index("notas"))

    def test_super_w_y_super_b(self):
        s = open(os.path.join(REPO, "config/hypr/irokai-atajos.lua"), encoding="utf-8").read()
        self.assertIn('pcall(hl.unbind, mod .. " + W")', s); self.assertIn('pcall(hl.unbind, mod .. " + B")', s)
        self.assertIn('R .. "app-rapida"', s)
        base = open(os.path.join(REPO, "share/base-hypr/config/binds.lua"), encoding="utf-8").read()
        self.assertIn('mainMod .. " + W",      hl.dsp.exec_cmd(launchPrefix .. BROWSER)', base)   # clientes y autor, la misma tecla
        self.assertNotIn('" + B"', base)                                                       # Super+B: solo modo ahorro


class Compatible(Temporal):
    def c(self, lspci, virt="none", libres=50, dri=True):
        # las gráficas se leen de /sys + pci.ids (lspci despierta la NVIDIA): se simulan ambos a partir del texto «lspci»
        pci = os.path.join(self.t, "pci"); shutil.rmtree(pci, ignore_errors=True); os.makedirs(pci)
        ids = {"8086": ["Intel Corporation", []], "10de": ["NVIDIA Corporation", []]}
        for n, linea in enumerate(l for l in lspci.split("\n") if l.strip()):
            v = "10de" if "NVIDIA" in linea else "8086"
            nombre = linea.split(ids[v][0] + " ", 1)[1].strip()
            dev = f"{n + 1:04x}"; ids[v][1].append((dev, nombre))
            d = os.path.join(pci, f"0000:0{n}:00.0"); os.makedirs(d)
            for k, x in (("class", "0x030000"), ("vendor", "0x" + v), ("device", "0x" + dev)): open(os.path.join(d, k), "w").write(x + "\n")
        db = os.path.join(self.t, "pci.ids")
        open(db, "w").write("".join(f"{v} {nom}\n" + "".join(f"\t{d}  {x}\n" for d, x in devs) for v, (nom, devs) in ids.items()))
        self.pci_env = {"IROKAI_PCI": pci, "IROKAI_PCIIDS": db}
        stub(self.stubs, "systemd-detect-virt", f'''case "$*" in *--container*) [ "{virt}" = docker ] && exit 0; exit 1;; esac; [ "{virt}" = docker ] && echo none || echo {virt}''')
        stub(self.stubs, "findmnt", "echo btrfs")
        stub(self.stubs, "df", f"echo cab; echo x 1 1 {libres * 1048576} 1% /")
        d = os.path.join(self.t, "dri"); os.makedirs(d, exist_ok=True)
        if dri: open(os.path.join(d, "renderD128"), "w").close()
        return run(["bash", os.path.join(SHARE, "compatible.sh"), self.t], env=self.env(IROKAI_DRI=d, **self.pci_env)).returncode

    def test_graficas(self):
        n = "01:00.0 VGA compatible controller: NVIDIA Corporation "
        i = "00:02.0 VGA compatible controller: Intel Corporation UHD Graphics\n"
        self.assertEqual(self.c(i + n + "GA107M [GeForce RTX 3050 Mobile]"), 0)
        self.assertEqual(self.c(n + "GK104 [GeForce GTX 680]"), 2)
        self.assertEqual(self.c(n + "G92 [GeForce 9800 GT]"), 2)
        self.assertEqual(self.c(i + n + "GK107M [GeForce GT 740M]"), 1)
        self.assertEqual(self.c(n + "GM107 [GeForce GTX 750 Ti]"), 0)        # Maxwell: sigue con soporte
        self.assertEqual(self.c(n + "GP108 [GeForce GT 1030]"), 0)
        self.assertEqual(self.c(n + "TU106 [GeForce RTX 2060]"), 0)

    def test_vm_y_disco(self):
        i = "00:02.0 VGA compatible controller: Intel Corporation UHD"
        self.assertEqual(self.c(i, virt="oracle", dri=False), 2)
        self.assertEqual(self.c(i, virt="docker", dri=False), 0)             # regresión: un contenedor no frena nada
        self.assertEqual(self.c(i, libres=2), 2)
        self.assertEqual(self.c(i, libres=3), 0)


class Varios(Temporal):
    def test_atajos_en_json_sin_teclas_f(self):
        r = run([sys.executable, os.path.join(SHARE, "atajos.py"), "--json", os.path.join(REPO, "config/hypr/irokai-atajos.lua")])
        d = json.loads(r.stdout); teclas = [x["k"] for x in d]
        self.assertIn("Super + Alt + P", teclas)                             # pantallas (teclados 60 %)
        self.assertFalse([k for k in teclas if re.search(r"\bF\d+\b", k) and "Alt + F4" not in k], teclas)

    def test_dock_poner_y_quitar(self):
        st = os.path.join(self.t, "settings.toml"); open(st, "w").write('[dock]\npinned = [\n    "kitty"\n]\n')
        d = os.path.join(SHARE, "dock.py")
        run([sys.executable, d, st, "poner", "firefox"]); self.assertIn('"firefox"', open(st).read())
        run([sys.executable, d, st, "quitar", "kitty"]); self.assertNotIn('"kitty"', open(st).read())

    def test_icono_instalar_abre_el_instalador_en_una_terminal(self):
        d = os.path.join(self.t, "mis descargas", "irokai"); os.makedirs(d)
        for f in ("Instalar Irokai.desktop", ".instalar-en-ventana.sh"): shutil.copy(os.path.join(REPO, f), d)
        if TIENE("desktop-file-validate"):
            self.assertEqual(run(["desktop-file-validate", os.path.join(d, "Instalar Irokai.desktop")]).returncode, 0)
        stub(self.stubs, "kitty", f'echo "$PWD | $*" > {self.t}/kitty.log')
        exec_ = re.search(r"(?m)^Exec=(.*)$", open(os.path.join(d, "Instalar Irokai.desktop")).read()).group(1)
        # lo que hace el gestor de archivos: «%k» = ruta del propio .desktop; las comillas siguen la especificación
        exec_ = exec_.replace("%k", "'" + os.path.join(d, "Instalar Irokai.desktop") + "'").replace('\\\\', '\\')
        run(["sh", "-c", exec_], env=self.env())
        self.assertEqual(open(os.path.join(self.t, "kitty.log")).read().strip(), f"{d} | --hold --title Instalar Irokai bash ./install.sh")

    def test_version_mayor(self):
        cuerpo = re.search(r"(?m)^version_mayor\(\).*$", open(os.path.join(REPO, "bin", "irokai")).read()).group(0)
        for a, b, esperado in (("2.0.10", "2.0.9", 0), ("2.0.1", "2.0.1", 1), ("1.9.9", "2.0.0", 1)):
            self.assertEqual(run(["bash", "-c", f"{cuerpo}\nversion_mayor {a} {b}"]).returncode, esperado, (a, b))

    def test_esperar_a(self):
        cuerpo = re.search(r"(?m)^esperar_a\(\).*$", open(os.path.join(REPO, "bin", "irokai")).read()).group(0)
        c = os.path.join(self.t, "n")
        # se cumple a la 3.ª vuelta → 0 y sin esperar de más
        t0 = time.time(); r = run(["bash", "-c", f"{cuerpo}\nesperar_a 3 bash -c 'echo >> {c}; [ $(wc -l < {c}) -ge 3 ]'"])
        self.assertEqual(r.returncode, 0); self.assertLess(time.time() - t0, 1.5)
        # nunca se cumple → 1 al agotar el tiempo
        t0 = time.time(); self.assertEqual(run(["bash", "-c", f"{cuerpo}\nesperar_a 1 false"]).returncode, 1)
        self.assertGreater(time.time() - t0, 0.9)

    @unittest.skipUnless(os.path.exists(os.path.join(REPO, "dev", "discord_actualizacion.py")), "solo en el repo privado")
    def test_discord_actualizacion(self):
        sys.path.insert(0, os.path.join(REPO, "dev")); import discord_actualizacion as d
        m = d.mensaje("2.2.0", "2026-11-03", "0.56.2", "5.4.0", ["Nuevo: presets", "Arreglado: un fallo", "otra cosa"], "123")
        e = m["embeds"][0]
        self.assertEqual(e["title"], "色界 Irokai 2.2.0"); self.assertIn("03/11/2026", e["description"])
        self.assertEqual([f["name"] for f in e["fields"]], ["✨ Nuevo", "🔧 Arreglado", "📝 Cambios", "Cómo actualizar"])
        self.assertEqual(e["fields"][0]["value"], "• presets")
        self.assertEqual((m["content"], m["allowed_mentions"]), ("<@&123>", {"roles": ["123"]}))   # solo ese rol
        self.assertEqual(d.mensaje("1.0.0", "2026-01-01", "h", "n", ["x"])["allowed_mentions"], {"parse": []})

    @unittest.skipUnless(os.path.exists(os.path.join(REPO, "dev", "mapa.py")), "solo en el repo privado")
    def test_mapa_al_dia(self):
        sys.path.insert(0, os.path.join(REPO, "dev")); import mapa
        pos = mapa.posiciones("x() {\n}\ncmd_diagnostico() {\n}\n")
        nuevo, n = mapa.actualizar("`x` :9 · `otra` :5 · **`irokai diagnostico`** (:99)", pos)
        self.assertEqual((nuevo, n), ("`x` :1 · `otra` :5 · **`irokai diagnostico`** (:3)", 2))

    def test_esquema_para(self):
        src = open(os.path.join(REPO, "bin", "irokai")).read()
        cuerpo = re.search(r"(?ms)^esquema_para\(\).*?^}", src).group(0)
        ajustes, reg = os.path.join(self.t, "settings.toml"), os.path.join(self.t, "apariencia-original.json")
        open(ajustes, "w").write('[theme]\nwallpaper_scheme = "m3-content"\n')
        def es(colores, mono, eligio):
            open(reg, "w").write('{"theme.wallpaper_scheme": null}' if eligio else "{}")
            pal = os.path.join(self.t, "pal.sh"); open(pal, "w").write("MONOCROMO=si\n" if mono else "")
            pre = f'USERCFG={self.t}; NOCT_AJUSTES={ajustes}; paleta_de() {{ echo {pal}; }}; imagen_actual() {{ :; }}\n'
            return run(["bash", "-c", pre + cuerpo + f'\nesquema_para "{colores}"']).stdout.strip()
        self.assertEqual(es("wallpaper vibrant", False, False), "wallpaper vibrant")
        self.assertEqual(es("wallpaper vibrant", True, False), "wallpaper m3-monochrome")   # blanco y negro
        self.assertEqual(es("wallpaper vibrant", True, True), "wallpaper m3-content")       # manda Apariencia
        self.assertEqual(es("builtin Kanagawa", True, False), "builtin Kanagawa")

    def test_base_de_hyprland_tiene_lo_que_el_instalador_modifica(self):
        b = os.path.join(SHARE, "base-hypr", "config")
        self.assertIn('hl.exec_cmd("noctalia")', open(os.path.join(b, "autostart.lua")).read())
        self.assertIn('noctCall .. "volume-up"', open(os.path.join(b, "binds.lua")).read())
        self.assertIn("input = {", open(os.path.join(b, "inputs.lua")).read())
        self.assertIn('mode      = "preferred",\n    position  = "auto",', open(os.path.join(b, "monitors.lua")).read())



class AppsColor(Temporal):
    """share/apps_color.py: plantilla de color de Noctalia para cada app INSTALADA (y fuera al desinstalarla)."""
    def lanzar(self, *args):
        e = self.env(); e["PATH"] = self.stubs   # solo los programas simulados: no las apps del equipo que pasa la prueba
        return run([sys.executable, os.path.join(SHARE, "apps_color.py"), *args], env=e)

    def config(self, texto):
        p = os.path.join(self.t, "config.toml"); open(p, "w").write(textwrap.dedent(texto)); return p

    def ids(self, p):
        return re.findall(r'"([^"]+)"', re.search(r"community_ids\s*=\s*\[(.*?)\]", open(p).read(), re.S).group(1))

    def test_solo_las_apps_instaladas_y_respeta_las_del_usuario(self):
        stub(self.stubs, "obs"); stub(self.stubs, "yazi")
        p = self.config('''
            [theme]
            source = "wallpaper"

                [theme.templates]
                builtin_ids = [ "gtk3" ]
                enable_community_templates = true
                community_ids = [ "discord", "vscode" ]
            ''')
        r = self.lanzar("activar", p)
        self.assertEqual(r.returncode, 0); self.assertEqual(set(r.stdout.split()), {"obs", "yazi"})
        self.assertEqual(self.ids(p), ["discord", "vscode", "yazi", "obs"])   # las del usuario, primero e intactas
        self.assertEqual(self.lanzar("activar", p).stdout.strip(), "")        # la segunda vez no cambia nada
        self.assertFalse(os.path.exists(p + ".irokai-tmp"))                    # escritura atómica, sin restos

    def test_quita_la_plantilla_al_desinstalar_la_app(self):
        stub(self.stubs, "obs")
        p = self.config('''
            [theme.templates]
            enable_community_templates = true
            community_ids = [ "discord", "obs", "yazi" ]
            ''')
        self.lanzar("activar", p)
        self.assertEqual(self.ids(p), ["discord", "obs"])   # yazi ya no está instalada; discord es del usuario

    def test_regresion_no_activa_apps_que_no_estan(self):
        # activar todas hacía que Noctalia lanzara sus scripts en cada fondo (~900 ms) y creara carpetas basura
        p = self.config('''
            [theme.templates]
            builtin_ids = [ "gtk3" ]
            ''')
        self.assertEqual(self.lanzar("activar", p).stdout.strip(), "")
        self.assertNotIn("community_ids", open(p).read())

    def test_no_activa_lo_que_pide_sudo_extensiones_o_es_opcional(self):
        for x in ("google-chrome-stable", "firefox", "steam", "vesktop", "spotify", "nvim"):
            stub(self.stubs, x)
        p = self.config('''
            [theme.templates]
            enable_community_templates = false
            community_ids = [ ]
            ''')
        self.lanzar("activar", p)
        self.assertNotIn("community_ids = [ \"", open(p).read())
        r = self.lanzar("extras", p)
        for x in ("chromium-based|", "pywalfox|", "steam|"):
            self.assertIn(x, r.stdout)

    def test_activa_las_plantillas_desactivadas(self):
        stub(self.stubs, "obs")
        p = self.config('''
            [theme.templates]
            enable_community_templates = false
            community_ids = [ ]
            ''')
        self.lanzar("activar", p)
        s = open(p).read()
        self.assertNotIn("= false", s); self.assertEqual(s.count("enable_community_templates"), 1)



class Inactividad(Temporal):
    def setUp(self):
        super().setUp()
        self.cfg = os.path.join(self.t, "config.toml"); open(self.cfg, "w").write('[dock]\nenabled = true\n')
        self.aj = os.path.join(self.t, "settings.toml"); open(self.aj, "w").write("")
        self.pl = os.path.join(REPO, "config", "noctalia", "config.toml")

    def corre(self):
        return run([sys.executable, os.path.join(SHARE, "inactividad.py"), self.pl, self.cfg, self.aj]).stdout.strip()

    def test_la_plantilla_trae_pantalla_apagada_y_bloqueo(self):
        import tomllib
        d = tomllib.load(open(self.pl, "rb"))["idle"]
        # pantalla apagada solo con el escritorio vacío (2.2.1): la orden de Irokai y, al volver, «noctalia msg dpms-on»
        self.assertEqual((d["behavior"]["screen-off"]["action"], d["behavior"]["screen-off"]["command"]), ("command", "~/.local/bin/irokai _apagar-pantalla"))
        self.assertEqual(d["behavior"]["screen-off"]["resume_command"], "noctalia msg dpms-on")
        self.assertTrue(d["behavior"]["lock"]["enabled"]); self.assertFalse(d["behavior"]["suspend"]["enabled"])

    def test_anade_si_falta_y_no_duplica(self):
        import tomllib
        self.assertEqual(self.corre(), "añadido")
        d = tomllib.load(open(self.cfg, "rb"))
        self.assertTrue(d["dock"]["enabled"]); self.assertEqual(d["idle"]["behavior"]["lock"]["timeout"], 900)
        self.assertEqual(self.corre(), ""); self.assertEqual(open(self.cfg).read().count("[idle]"), 1)

    def test_bloqueo_solo_con_el_escritorio_vacio(self):
        import tomllib
        d = tomllib.load(open(self.pl, "rb"))["idle"]["behavior"]["lock"]
        self.assertEqual((d["action"], d["command"]), ("command", "~/.local/bin/irokai _bloquear"))     # de serie
        # equipos ya instalados: el «lock» de serie pasa al de Irokai; uno cambiado en Ajustes no se toca
        open(self.cfg, "w").write('[idle.behavior.lock]\naction = "lock"\ntimeout = 900\n\n[dock]\nenabled = true\n')
        self.assertEqual(self.corre(), "bloqueo")
        d = tomllib.load(open(self.cfg, "rb"))
        self.assertEqual((d["idle"]["behavior"]["lock"]["action"], d["idle"]["behavior"]["lock"]["timeout"]), ("command", 900))
        self.assertEqual(self.corre(), "")
        open(self.cfg, "w").write('[idle.behavior.lock]\naction = "lock"\n'); open(self.aj, "w").write("[idle.behavior.lock]\nenabled = false\n")
        self.assertEqual(self.corre(), ""); self.assertIn('action = "lock"', open(self.cfg).read())
        # irokai _bloquear: con una ventana en el escritorio que se ve no bloquea; vacío o con BLOQUEO_VACIO=no, sí
        src = open(os.path.join(REPO, "bin", "irokai")).read()
        cuerpo = re.search(r"(?ms)^escritorio_con_apps\(\).*?^}", src).group(0) + "\n" + re.search(r"(?ms)^bloquear\(\).*?^}", src).group(0)
        marca = os.path.join(self.t, "bloqueado")
        stub(self.stubs, "noctalia", f'[ "$2 $3" = "session lock" ] && touch {marca}')
        def prueba(ventana_en, vacio="si"):
            clientes = json.dumps([{"mapped": True, "hidden": False, "workspace": {"id": ventana_en}}])
            stub(self.stubs, "hyprctl", f"""[ "$1" = monitors ] && echo '[{{"activeWorkspace":{{"id":1}}}}]' || echo '{clientes}'""")
            if os.path.exists(marca): os.remove(marca)
            run(["bash", "-c", f"BLOQUEO_VACIO={vacio}\n{cuerpo}\nbloquear"], env=self.env())
            return os.path.exists(marca)
        self.assertFalse(prueba(1)); self.assertTrue(prueba(2)); self.assertTrue(prueba(1, "no"))

    def test_respeta_lo_que_el_usuario_puso_en_ajustes(self):
        open(self.aj, "w").write("[idle.behavior.lock]\nenabled = false\n")
        self.assertEqual(self.corre(), ""); self.assertNotIn("[idle", open(self.cfg).read())


class EscrituraAtomica(unittest.TestCase):
    """Noctalia vigila sus archivos: instalador y desinstalador no los escriben a medias (regla del proyecto: escribir de forma atómica)."""
    def test_sin_escrituras_directas(self):
        i = open(os.path.join(REPO, "install.sh")).read(); u = open(os.path.join(REPO, "uninstall.sh")).read()
        self.assertNotRegex(i, r'(>>|cp [^\n]*) *"\$CFG/noctalia/config\.toml"')
        self.assertNotIn('apps_color.py" activar "$CFG', i)
        # (3.0: el instalador ya no escribe la configuración de Noctalia; si vuelve a hacerlo, que sea atómico)
        if "noctalia/config.toml" in i: self.assertIn('os.replace(', i)
        self.assertIn('os.replace(p + ".tmp", p)', u)
        self.assertNotIn('open(p, "w", encoding="utf-8").write(f(s))', u)


class Limpiar(Temporal):
    """«Limpiar» no desinstala nada; «limpiar paquetes» pregunta y con «No» no toca nada."""
    def corre(self, orden, entrada=""):
        src = open(os.path.join(REPO, "bin", "irokai")).read()
        f = "".join(re.search(rf"(?ms)^{n}\(\) \{{.*?^\}}", src).group(0) + "\n" for n in ("limpiar_paquetes", "cmd_limpiar"))
        log = os.path.join(self.t, "log"); open(log, "w").close()
        pre = (f"WALLS=/x; SHARE=/x; tiene(){{ return 0; }}; pacman(){{ echo \"pacman $*\" >> {log}; [[ $1 == -Qdtq ]] && echo huerfano; return 0; }}\n"
               f"sudo(){{ echo \"sudo $*\" >> {log}; }}; paru(){{ :; }}; python3(){{ echo '0 0'; }}; find(){{ :; }}; rm(){{ :; }}\n")
        r = run(["bash", "-c", pre + f + orden], entrada=entrada)
        return r.stdout, open(log).read()

    def test_limpiar_no_desinstala(self):
        sal, log = self.corre("cmd_limpiar")
        self.assertNotIn("-Rns", log); self.assertIn("paccache -rk2", log); self.assertIn("limpiar paquetes", sal)

    def test_paquetes_pregunta(self):
        self.assertNotIn("-Rns", self.corre("cmd_limpiar paquetes", "\n")[1])
        log = self.corre("cmd_limpiar paquetes", "s\n")[1]
        self.assertIn("sudo pacman -Rns huerfano", log); self.assertNotIn("--noconfirm", log)


class BibliotecasRotas(Temporal):
    def test_detecta_lo_que_falta(self):
        src = open(os.path.join(REPO, "bin", "irokai")).read()
        f = re.search(r"(?ms)^bibliotecas_rotas\(\) \{.*?^\}", src).group(0)
        pre = "tiene(){ return 0; }; ldd(){ printf '\\tlibhyprwire.so.3 => not found\\n\\tlibc.so.6 => /usr/lib/libc.so.6\\n'; }\n"
        self.assertIn("Hyprland: libhyprwire.so.3", run(["bash", "-c", pre + f + "\nbibliotecas_rotas"]).stdout)

    def test_hyprwire_se_retiene_y_el_atajo_no_salta_la_proteccion(self):
        self.assertIn('"hyprwire"', open(os.path.join(SHARE, "actualizar_seguro.py")).read())
        at = open(os.path.join(REPO, "config", "hypr", "irokai-atajos.lua")).read()
        self.assertNotIn("arch-updater", at); self.assertIn("irokai actualizar", at)


class VolverVersion(Temporal):
    """«irokai actualizar volver» baja un paso cada vez, nunca reinstala la misma versión."""
    def volver(self):
        src = open(os.path.join(REPO, "bin", "irokai")).read()
        cuerpo = re.search(r"(?ms)^volver_version\(\) \{.*?^\}", src).group(0)
        vm = re.search(r"(?m)^version_mayor\(\).*$", src).group(0)
        pre = f"HOME={self.home}; IROKAI_HOME={self.inst}; die(){{ echo \"$*\"; exit 1; }}; rsync(){{ return 1; }}\n"
        return run(["bash", "-c", pre + vm + "\n" + cuerpo + "\nvolver_version"])

    def test_cada_volver_baja_un_paso(self):
        self.inst = os.path.join(self.t, "inst"); os.makedirs(self.inst + "/bin")
        open(self.inst + "/VERSION", "w").write("2.2.3")
        for v in ("2.2.1", "2.2.2", "2.2.10"):   # 2.2.10 es posterior: no se elige
            d = os.path.join(self.home, ".local/share/irokai/versiones", v); os.makedirs(d + "/bin")
            open(d + "/VERSION", "w").write(v); stub(d + "/bin", "irokai")
        stub(self.inst + "/bin", "irokai")
        r = self.volver(); self.assertIn("Vuelta a Irokai 2.2.2", r.stdout); self.assertEqual(open(self.inst + "/VERSION").read(), "2.2.2")
        r = self.volver(); self.assertIn("Vuelta a Irokai 2.2.1", r.stdout)
        r = self.volver(); self.assertNotEqual(r.returncode, 0); self.assertIn("anteriores a la 2.2.1", r.stdout)


class BuscarFondos(Temporal):
    """Una descarga cortada o que no es imagen no deja archivos con nombre de fondo."""
    def buscar(self, respuesta):
        import http.server, threading
        class H(http.server.BaseHTTPRequestHandler):
            def log_message(self, *a): pass
            def do_GET(s):
                if "/api/" in s.path:
                    pag = "page=1" in s.path
                    url = f"http://127.0.0.1:{s.server.server_port}/wallhaven-abc.jpg"
                    cuerpo = json.dumps({"data": [{"path": url}, {"sin": "ruta"}] if pag else []}).encode(); tipo, largo = "application/json", len(cuerpo)
                else:
                    tipo, cuerpo, largo = respuesta
                s.send_response(200); s.send_header("Content-Type", tipo); s.send_header("Content-Length", str(largo)); s.end_headers(); s.wfile.write(cuerpo)
        srv = http.server.ThreadingHTTPServer(("127.0.0.1", 0), H); threading.Thread(target=srv.serve_forever, daemon=True).start()
        dest = os.path.join(self.t, "fondos")
        try:
            run([sys.executable, os.path.join(SHARE, "buscar_fondos.py"), dest, "x", "1"], env={**os.environ, "IROKAI_WALLHAVEN": f"http://127.0.0.1:{srv.server_port}"})
        finally:
            srv.shutdown(); srv.server_close()
        return sorted(os.listdir(dest))

    def test_cortada_o_no_imagen_no_deja_nada_y_luego_baja(self):
        self.assertEqual(self.buscar(("image/jpeg", b"x" * 100, 5000)), [])
        self.assertEqual(self.buscar(("text/html", b"<html>", 6)), [])
        self.assertEqual(self.buscar(("image/jpeg", b"x" * 20000, 20000)), ["wallhaven-abc.jpg"])


class ModoJuegoAuto(Temporal):
    """GameMode lanza «irokai modo juego-auto on|off» al abrir y cerrar un juego."""
    def modo(self, *args):
        src = open(os.path.join(REPO, "bin", "irokai")).read()
        cuerpo = re.search(r"(?ms)^cmd_modo\(\) \{.*?^\}", src).group(0)
        falsos = ("STATE=%s; GRAFICA_SIEMPRE=no; ENERGIA_AUTO=no; die(){ exit 1; }\n"
                  "pkill(){ :; }; pgrep(){ return 1; }; noctalia(){ :; }; grafica_dedicada(){ :; }; escribir_ajustes_hypr(){ :; }\n"
                  "aplicar_rendimiento(){ :; }; modo_vivo(){ :; }; aviso(){ :; }; energia_auto(){ :; }\n") % self.t
        for a in args:
            run(["bash", "-c", falsos + cuerpo + "\ncmd_modo " + a])
        return open(os.path.join(self.t, "modo")).read().strip()

    def al_iniciar(self, modo, marca):
        src = open(os.path.join(REPO, "bin", "irokai")).read()
        cuerpo = re.search(r"(?ms)^modo_al_iniciar\(\) \{.*?^\}", src).group(0)
        open(os.path.join(self.t, "modo"), "w").write(modo)
        if marca: open(os.path.join(self.t, ".modo-auto"), "w").close()
        falsos = f"STATE={self.t}; cmd_modo(){{ echo normal > $STATE/modo; rm -f $STATE/.modo-auto; }}; aviso(){{ echo \"AVISO $1\"; }}\n"
        return run(["bash", "-c", falsos + cuerpo + "\nmodo_al_iniciar"]).stdout

    def test_al_iniciar_quita_el_modo_que_puso_gamemode(self):
        self.assertEqual(self.al_iniciar("juego", True), "")
        self.assertEqual(open(os.path.join(self.t, "modo")).read().strip(), "normal")
        self.assertFalse(os.path.exists(os.path.join(self.t, ".modo-auto")))

    def test_al_iniciar_conserva_el_modo_manual_y_avisa(self):
        self.assertIn("Sigues en modo juego", self.al_iniciar("juego", False))
        self.assertEqual(open(os.path.join(self.t, "modo")).read().strip(), "juego")

    def test_el_juego_pone_y_quita_el_modo(self):
        self.assertEqual(self.modo("juego-auto on"), "juego")
        self.assertEqual(self.modo("juego-auto off"), "normal")

    def test_no_pisa_el_modo_juego_puesto_a_mano(self):
        self.assertEqual(self.modo("juego", "juego-auto on", "juego-auto off"), "juego")

    def test_cambiar_a_mano_durante_el_juego_lo_deja_en_manual(self):
        self.assertEqual(self.modo("juego-auto on", "ahorro", "juego-auto off"), "ahorro")

    def test_gamemode_ini_solo_si_no_existe(self):
        src = open(os.path.join(REPO, "bin", "irokai")).read()
        cuerpo = re.search(r"(?ms)^gamemode_ini\(\) \{.*?^\}", src).group(0)
        stub(self.stubs, "gamemoded")
        cfg = os.path.join(self.t, "cfg"); os.makedirs(cfg)
        orden = f'tiene(){{ command -v "$1" >/dev/null; }}; CFG={cfg}\n{cuerpo}\ngamemode_ini'
        run(["bash", "-c", orden], env=self.env())
        ini = open(os.path.join(cfg, "gamemode.ini")).read()
        self.assertIn("start=" + self.home + "/.local/bin/irokai modo juego-auto on", ini)
        self.assertIn("%command%", ini)
        open(os.path.join(cfg, "gamemode.ini"), "w").write("[general]\n")
        run(["bash", "-c", orden], env=self.env())
        self.assertEqual(open(os.path.join(cfg, "gamemode.ini")).read(), "[general]\n")


class VueltaAtras(Temporal):
    def estado(self, fs="btrfs", limine=True, gancho=True, servicio=True):
        cuerpo = re.search(r"(?ms)^vuelta_atras\(\) \{.*?^\}", open(os.path.join(REPO, "bin", "irokai")).read()).group(0)
        stub(self.stubs, "findmnt", f"echo {fs}")
        if limine: stub(self.stubs, "limine")
        stub(self.stubs, "systemctl", "exit 0" if servicio else "exit 1")
        hooks = os.path.join(self.t, "hooks"); os.makedirs(hooks)
        if gancho: open(os.path.join(hooks, "05-snap-pac-pre.hook"), "w").close()
        orden = f'tiene(){{ command -v "$1" >/dev/null; }}\n{cuerpo}\nvuelta_atras'
        return run(["bash", "-c", orden], env=self.env(IROKAI_HOOKS=hooks, PATH=self.stubs + ":/usr/bin:/bin")).stdout.strip()

    def test_todo_listo(self): self.assertEqual(self.estado(), "si")
    def test_falta_el_menu(self): self.assertEqual(self.estado(servicio=False), "sin-menu")
    def test_sin_snap_pac(self): self.assertEqual(self.estado(gancho=False), "sin-instantaneas")
    def test_sin_btrfs_no_aplica(self): self.assertEqual(self.estado(fs="ext4"), "no-aplica")


@unittest.skipUnless(os.path.exists(os.path.join(REPO, "dev", "novedades.py")), "solo en el repo privado")
class Novedades(Temporal):
    def test_acumula_la_mas_nueva_primero_y_no_duplica(self):
        p, n = os.path.join(self.t, "novedades.json"), os.path.join(REPO, "dev", "novedades.py")
        run([sys.executable, n, p, "2.0.1", "2026-10-23", "0.56.2", "5.2.1", "Uno"])
        run([sys.executable, n, p, "2.0.2", "2026-11-01", "0.56.3", "5.3.0", "Dos", "Tres"])
        run([sys.executable, n, p, "2.0.2", "2026-11-02", "0.56.3", "5.3.0", "Dos bis"])
        d = json.load(open(p))
        self.assertEqual([x["version"] for x in d], ["2.0.2", "2.0.1"])
        self.assertEqual(d[0]["notas"], ["Dos bis"]); self.assertEqual(d[1]["probado"]["noctalia"], "5.2.1")


class CompartirEsteticas(Temporal):
    def setUp(self):
        super().setUp()
        self.py = os.path.join(SHARE, "esteticas_compartir.py")
        self.estilos, self.walls = os.path.join(self.t, "estilos"), os.path.join(self.t, "Wallpapers")
        os.makedirs(self.walls)

    def paquete(self, conf, extra=()):
        import io, tarfile
        p = os.path.join(self.t, "x.irokai")
        with tarfile.open(p, "w:gz") as t:
            for nombre, datos, tipo in [("estetica.conf", conf.encode(), tarfile.REGTYPE), *extra]:
                i = tarfile.TarInfo(nombre); i.size = len(datos); i.type = tipo
                if tipo == tarfile.SYMTYPE: i.linkname = "/etc/passwd"; i.size = 0
                t.addfile(i, io.BytesIO(datos))
        return p

    def importa(self, p):
        return run([sys.executable, self.py, "importar", p, self.estilos, self.walls, os.path.join(SHARE, "estilos")])

    def test_exportar_e_importar_todas_las_esteticas_de_irokai(self):
        for f in sorted(os.listdir(os.path.join(SHARE, "estilos"))):
            p = os.path.join(self.t, f + ".irokai")
            run([sys.executable, self.py, "exportar", os.path.join(SHARE, "estilos", f), p])
            r = self.importa(p); self.assertEqual(r.returncode, 0, r.stderr); self.assertEqual(r.stderr, "", f)
            slug = r.stdout.split()[0]
            self.assertNotEqual(slug + ".conf", f)                          # no pisa la de Irokai: otro nombre
            orig = open(os.path.join(SHARE, "estilos", f)).read()
            nueva = open(os.path.join(self.estilos, slug + ".conf")).read()
            for k in ("NOMBRE", "ACENTO", "PALETA", "REDONDEO", "HUECOS"):
                v = re.search(rf"(?m)^{k}=(.*?)(\s+#.*)?$", orig)
                if v: self.assertIn(f"{k}={v.group(1)}", nueva, (f, k))

    def test_importar_no_deja_pasar_lua_entre_comillas(self):
        conf = ('NOMBRE="Bonita"\nREDONDEO="1 hl.exec_cmd(\'x\')"\nBORDE="2 hl.exec_cmd(\'x\')"\n'
                'HUECOS="5 12 hl.exec_cmd(\'x\')"\nANIMACION="../../x"\nACENTO="zzz"\n')
        r = self.importa(self.paquete(conf, [])); self.assertEqual(r.returncode, 0, r.stderr)
        texto = open(os.path.join(self.estilos, r.stdout.split()[0] + ".conf")).read()
        self.assertNotIn("hl.exec", texto); self.assertNotIn("ANIMACION", texto); self.assertNotIn("ACENTO", texto)

    def test_ajustes_lua_solo_recibe_numeros(self):
        src = open(os.path.join(REPO, "bin", "irokai")).read()
        f = re.search(r"(?ms)^escribir_ajustes_hypr\(\) \{.*?^\}", src).group(0)
        share = os.path.join(self.t, "sh"); os.makedirs(share + "/animaciones"); open(share + "/animaciones/fluida.lua", "w").close()
        malo = "1 hl.exec_cmd('x')"
        pre = (f"STATE={self.t}; SHARE={share}; HYPR_IROKAI={self.t}/hy; ANIMACIONES=auto\n"
               f"cargar_estilo(){{ REDONDEO=\"{malo}\"; BORDE=\"{malo}\"; HUECOS=\"{malo}\"; ACENTO='x\"'; ANIMACION=../../x; }}\n"
               "mezclar_paleta_imagen(){ :; }; ruta_sonido(){ :; }\n")
        run(["bash", "-c", pre + f + "\nescribir_ajustes_hypr"])
        lua = open(os.path.join(self.t, "hy", "ajustes.lua")).read()
        self.assertNotIn("hl.exec", lua); self.assertIn('IROKAI_ANIMACION  = "fluida"', lua); self.assertIn("IROKAI_REDONDEO   = 10", lua)

    def test_importar_algo_malicioso_no_ejecuta_nada(self):
        trampa = os.path.join(self.t, "pwned")
        conf = (f'NOMBRE="Bonita"\nACENTO="$(touch {trampa})"\nSIMBOLO="`touch {trampa}`"\nLOGO="a"; touch {trampa}\n'
                f'COLORES="x\\" ; touch {trampa}"\ntouch {trampa}\nREDONDEO=$(touch {trampa})\nPATH="/tmp"\nBORDE=3\n')
        import tarfile
        R = tarfile.REGTYPE
        p = self.paquete(conf, [("fondos/../../fuera.png", b"x", R), ("fondos/bien.png", b"png", R),
                                ("fondos/script.sh", b"echo", R), ("fondos/enlace.png", b"", tarfile.SYMTYPE)])
        r = self.importa(p); self.assertEqual(r.returncode, 0, r.stderr)
        slug, n = r.stdout.split()
        conf_final = os.path.join(self.estilos, slug + ".conf")
        run(["bash", "-c", f'source "{conf_final}"'])                         # lo que hace cargar_estilo
        self.assertFalse(os.path.exists(trampa))
        texto = open(conf_final).read()
        self.assertNotIn("$", texto); self.assertNotIn("`", texto); self.assertNotIn("PATH", texto)
        self.assertIn("BORDE=3", texto); self.assertIn('CARPETA="bonita"', texto)
        self.assertEqual(sorted(os.listdir(os.path.join(self.walls, slug))), ["bien.png"])
        self.assertFalse(os.path.exists(os.path.join(self.t, "fuera.png")))

    def test_sin_estetica_conf_se_rechaza(self):
        import tarfile
        p = os.path.join(self.t, "y.irokai")
        with tarfile.open(p, "w:gz"): pass
        self.assertNotEqual(self.importa(p).returncode, 0)


class Visualizadores(Temporal):
    BASE = ('[desktop_widgets]\nenabled = true\nwidget_order = [ "irk-reloj@HDMI-A-1" ]\n\n'
            '    [desktop_widgets.widget."irk-reloj@HDMI-A-1"]\n    cx = 100.0\n    cy = 100.0\n    output = "HDMI-A-1"\n    type = "irokai/escritorio:reloj"\n\n'
            '[dock]\nenabled = true\n')

    def setUp(self):
        super().setUp()
        self.p = os.path.join(self.t, "settings.toml"); open(self.p, "w").write(self.BASE)

    def v(self, *a):
        return run([sys.executable, os.path.join(SHARE, "visualizadores.py"), self.p, *a],
                   env=self.env(SALIDA="HDMI-A-1", ANCHO="1920", ALTO="1080"))

    def toml(self):
        import tomllib
        return tomllib.load(open(self.p, "rb"))

    def test_poner_cambiar_y_quitar_sin_romper_el_resto(self):
        self.assertEqual(self.v("barras", "espejo").returncode, 0)
        self.assertEqual(self.v("esfera", "pequena").returncode, 0)
        d = self.toml(); w = d["desktop_widgets"]["widget"]
        tipos = {x["type"]: x for x in w.values()}
        self.assertEqual(tipos["audio_visualizer"]["settings"], {"background": False, "mirrored": True, "bands": 32})
        self.assertEqual(tipos["tausif/ncs-visualizer:orb"]["box_width"], 220)
        self.assertEqual(d["plugin_settings"]["tausif/ncs-visualizer"]["fps"], "30")            # ligera por defecto
        self.assertTrue(d["dock"]["enabled"]); self.assertIn("irk-reloj@HDMI-A-1", w)
        self.assertEqual(len(d["desktop_widgets"]["widget_order"]), 3)
        self.v("barras", "gruesas")                                                               # cambia, no duplica
        w = self.toml()["desktop_widgets"]["widget"]
        self.assertEqual([x["settings"]["bands"] for x in w.values() if x["type"] == "audio_visualizer"], [20])
        self.v("quitar", "todo"); d = self.toml()
        self.assertEqual(list(d["desktop_widgets"]["widget"]), ["irk-reloj@HDMI-A-1"])
        self.assertEqual(d["desktop_widgets"]["widget_order"], ["irk-reloj@HDMI-A-1"])

    def test_la_lista_del_escritorio_y_no_la_del_bloqueo(self):
        import tomllib
        open(self.p, "w").write('[lockscreen_widgets]\nwidget_order = [\n    "login@X"\n]\n\n' + self.BASE.replace(
            'widget_order = [ "irk-reloj@HDMI-A-1" ]', 'widget_order = [\n    "irk-reloj@HDMI-A-1"\n]'))
        self.v("barras", "espejo")
        d = self.toml()
        self.assertEqual(d["lockscreen_widgets"]["widget_order"], ["login@X"])
        self.assertEqual(d["desktop_widgets"]["widget_order"], ["irk-barras@HDMI-A-1", "irk-reloj@HDMI-A-1"])

    def test_respeta_la_posicion_que_puso_el_usuario(self):
        self.v("barras", "espejo")
        s = open(self.p).read().replace("cx = 960.0", "cx = 976.0"); open(self.p, "w").write(s)   # movida con Super+Shift+E
        self.v("barras", "finas")
        b = [x for x in self.toml()["desktop_widgets"]["widget"].values() if x["type"] == "audio_visualizer"][0]
        self.assertEqual(b["cx"], 976.0); self.assertEqual(b["settings"]["bands"], 64)

    def test_ajustes_de_la_esfera_y_valores_raros(self):
        self.v("esfera", "mediana"); self.v("esfera-ajuste", "movimiento", "aurora")
        self.assertEqual(self.toml()["plugin_settings"]["tausif/ncs-visualizer"]["motion_model"], "aurora")
        antes = open(self.p).read()
        self.assertNotEqual(self.v("esfera-ajuste", "movimiento", "$(rm -rf ~)").returncode, 0)
        self.assertNotEqual(self.v("barras", "inventadas").returncode, 0)
        self.assertEqual(open(self.p).read(), antes)

    def test_barras_pegadas_a_cada_borde_y_del_reves(self):
        import math
        barras = lambda: [x for x in self.toml()["desktop_widgets"]["widget"].values() if x["type"] == "audio_visualizer"][0]
        estado = lambda: json.loads(self.v("estado").stdout)["barras"]
        # caja centrada en el borde (Noctalia las dibuja desde la línea central: se ve la mitad de dentro); giro en radianes
        for sitio, cx, cy, giro, largo in (("abajo", 960, 1080, 0, 1888), ("arriba", 960, 0, 180, 1888),
                                           ("izquierda", 0, 540, 90, 1048), ("derecha", 1920, 540, 270, 1048)):
            self.assertEqual(self.v("barras", "clasicas", sitio).returncode, 0)
            b = barras()
            self.assertEqual((b["cx"], b["cy"], b["box_width"], b["box_height"]), (cx, cy, largo, 512), sitio)
            self.assertAlmostEqual(b["rotation"], math.radians(giro), places=4)
            self.assertEqual((estado()["_sitio"], estado()["_invertidas"], estado()["_estilo"]), (sitio, False, "clasicas"))
        self.v("barras-invertir")                                                # derecha, del revés
        self.assertAlmostEqual(barras()["rotation"], math.radians(90), places=4); self.assertTrue(estado()["_invertidas"])
        self.v("barras", "gruesas")                                              # otro estilo: mismo sitio y sentido
        self.assertEqual((estado()["_sitio"], estado()["_invertidas"], estado()["_estilo"]), ("derecha", True, "gruesas"))
        self.v("barras-sitio", "abajo")                                          # otro sitio: mismo estilo
        self.assertEqual((barras()["cx"], barras()["cy"], estado()["_estilo"]), (960, 1080, "gruesas"))
        self.v("barras-invertir", "no"); self.assertFalse(estado()["_invertidas"])
        antes = open(self.p).read()
        self.assertNotEqual(self.v("barras-sitio", "$(id)").returncode, 0)
        self.assertNotEqual(self.v("barras", "espejo", "fuera").returncode, 0)
        self.assertEqual(open(self.p).read(), antes)

    def test_el_centro_no_se_cierra_al_cambiar(self):
        # cambiar visualizador/apariencia recarga settings.toml y Noctalia cierra el panel: debe volver a abrirse en su pestaña
        lua = open(os.path.join(SHARE, "noctalia-plugins", "escritorio", "panel-centro.luau"), encoding="utf-8").read()
        self.assertRegex(lua, r"local function sinCerrar\(cmd, despues\)[^\n]*\n\s*local volver = pestana == \"bienvenida\" and \"bienvenida-sigue\" or pestana[^\n]*\n[^\n]*panel-open irokai/escritorio:panel-centro \" \.\. volver")
        self.assertIn('local function hacer(args) sinCerrar(shq(IROKAI) .. " visualizador " .. args, cargarVis) end', lua)
        self.assertIn('sinCerrar(shq(IROKAI) .. " apariencia " .. args, cargarApariencia)', lua)
        # diagnóstico y estado de las apps se leen en el propio Centro (sin terminal); Esc vuelve primero del resultado
        self.assertIn('verSalida("Diagnóstico", "diagnostico")', lua); self.assertIn('verSalida("Apps a juego", "apps")', lua)
        self.assertNotIn('terminalAbierta("diagnostico")', lua)
        self.assertRegex(lua, r"if salida then salida = nil; render\(\)\s*\n\s*elseif buscaTodo ~= \"\" then[^\n]*\n\s*else panel.close\(\) end")
        # «Siempre a la vista»: la marca la respeta irokai.lua antes de mirar si el escritorio está tapado
        hypr = open(os.path.join(REPO, "config", "hypr", "irokai.lua"), encoding="utf-8").read()
        self.assertLess(hypr.index('".widgets-siempre"'), hypr.index("if escritorio_tapado() then"))
        self.assertIn('interruptor("WIDGETS_SIEMPRE", siempre)', lua)


class WidgetsIniciales(Temporal):
    def w(self, p):
        return run([sys.executable, os.path.join(SHARE, "widgets_iniciales.py"), p, "HDMI-A-1", "1920", "1080"])

    def test_solo_la_lista_del_escritorio(self):
        # regresión 27/10: con [lockscreen_widgets] antes, los widgets se añadían a la lista de la pantalla de bloqueo
        import tomllib
        p = os.path.join(self.t, "settings.toml")
        open(p, "w").write('[lockscreen_widgets]\nenabled = false\nwidget_order = [\n    "login@X"\n]\n\n'
                           '[desktop_widgets]\nenabled = true\nwidget_order = [\n    "ondas@X"\n]\n')
        self.assertEqual(self.w(p).stdout.strip(), "puestos")
        d = tomllib.load(open(p, "rb"))
        self.assertEqual(d["lockscreen_widgets"]["widget_order"], ["login@X"])
        self.assertEqual(d["desktop_widgets"]["widget_order"][0], "ondas@X")
        self.assertEqual(len(d["desktop_widgets"]["widget_order"]), 5)
        self.assertEqual(set(d["desktop_widgets"]["widget_order"][1:]), set(d["desktop_widgets"]["widget"]))   # los 4 de Irokai

    def test_instalacion_nueva_y_sin_pisar_lo_del_usuario(self):
        import tomllib
        p = os.path.join(self.t, "st", "settings.toml")                          # aún no existe (instalado desde TTY)
        self.assertEqual(self.w(p).stdout.strip(), "puestos")
        d = tomllib.load(open(p, "rb"))["desktop_widgets"]
        tipos = sorted(x["type"] for x in d["widget"].values())
        self.assertEqual(tipos, ["fancy_audio_visualizer"] + [f"irokai/escritorio:{t}" for t in ("musica", "reloj", "sistema", "tiempo")])
        self.assertEqual(len(d["widget_order"]), 5)
        antes = open(p).read()
        self.assertEqual(self.w(p).stdout.strip(), "ya había"); self.assertEqual(open(p).read(), antes)   # una vez
        q = os.path.join(self.t, "otro.toml"); open(q, "w").write('[dock]\nenabled = true\n')
        self.w(q); self.assertTrue(tomllib.load(open(q, "rb"))["dock"]["enabled"])                       # el resto, intacto
        self.assertNotEqual(run([sys.executable, os.path.join(SHARE, "widgets_iniciales.py"), q, "$(x)", "1", "1"]).returncode, 0)


class ColorVisualizadores(Temporal):
    def test_color_de_barras_se_conserva_al_cambiar_estilo(self):
        p = os.path.join(self.t, "s.toml"); open(p, "w").write("[desktop_widgets]\nenabled = true\n")
        v = lambda *x: run([sys.executable, os.path.join(SHARE, "visualizadores.py"), p, *x], env=self.env())
        self.assertNotEqual(v("color", "barras", "primario").returncode, 0)                          # aún no hay barras
        v("barras", "espejo", "abajo")
        self.assertEqual(v("color", "barras", "primario-terciario").returncode, 0)
        v("barras", "finas"); v("barras-sitio", "arriba")
        e = json.loads(v("estado").stdout)["barras"]
        self.assertEqual((e["_color"], e["_estilo"]), ("primario-terciario", "finas"))
        self.assertNotEqual(v("color", "barras", "rosa").returncode, 0)
        v("color", "barras", "serie")
        self.assertNotIn("color_1", open(p).read())


class Apariencia(Temporal):
    BASE = ('[dock]\nbackground_opacity = 0.0\npinned = [ "kitty" ]\n\n[desktop_widgets]\nenabled = true\n\n'
            '    [desktop_widgets.widget."irk-reloj@HDMI-A-1"]\n    cx = 100.0\n    type = "irokai/escritorio:reloj"\n\n'
            '    [desktop_widgets.widget."barras@HDMI-A-1"]\n    type = "audio_visualizer"\n\n'
            '        [desktop_widgets.widget."barras@HDMI-A-1".settings]\n        background = false\n')

    def setUp(self):
        super().setUp()
        self.p = os.path.join(self.t, "settings.toml"); open(self.p, "w").write(self.BASE)
        self.act = os.path.join(self.t, "actuales.json"); json.dump({"dock": {"position": "bottom"}}, open(self.act, "w"))

    def a(self, *x):
        return run([sys.executable, os.path.join(SHARE, "apariencia.py"), self.p, *x], env=self.env(ACTUALES=self.act))

    def toml(self):
        import tomllib
        return tomllib.load(open(self.p, "rb"))

    def test_catalogo_para_el_centro(self):
        d = json.loads(self.a("catalogo").stdout)
        ids = [o["id"] for z in d["zonas"] for o in z["op"]]
        self.assertIn("d-pos", ids); self.assertIn("w-estilo", ids)
        dpos = [o for z in d["zonas"] for o in z["op"] if o["id"] == "d-pos"][0]
        self.assertEqual(dpos["actual"], "bottom"); self.assertEqual(len(dpos["o"]), len(dpos["v"]))

    def test_cambiar_y_restablecer_deja_todo_como_estaba(self):
        import tomllib
        antes = tomllib.loads(self.BASE)
        self.assertEqual(self.a("set", "d-fondo", "0.6").returncode, 0)
        self.assertEqual(self.a("set", "b-pos", "bottom").returncode, 0)
        self.assertEqual(self.a("set", "w-estilo", "cristal").returncode, 0)
        d = self.toml()
        self.assertEqual(d["dock"]["background_opacity"], 0.6); self.assertEqual(d["bar"]["default"]["position"], "bottom")
        w = d["desktop_widgets"]["widget"]
        self.assertEqual(w["irk-reloj@HDMI-A-1"]["settings"], {"background_opacity": 0.35})
        self.assertEqual(w["barras@HDMI-A-1"]["settings"], {"background": False})       # solo los widgets de Irokai
        self.assertEqual(self.a("restablecer").returncode, 0)
        self.assertEqual(self.toml(), antes)                                              # incluido el 0.0 del dock

    def test_estilos_de_barra(self):
        import tomllib
        antes = tomllib.loads(self.BASE)
        self.assertEqual(self.a("set", "b-estilo", "isla").returncode, 0)
        b = self.toml()["bar"]["default"]
        self.assertEqual((b["margin_ends"], b["capsule"], b["radius_top_left"]), (320, False, 20))
        self.assertEqual(self.a("set", "b-estilo", "pegada").returncode, 0)
        self.assertEqual(self.toml()["bar"]["default"]["margin_edge"], 0)
        self.assertEqual(self.a("restablecer", "barra").returncode, 0)
        self.assertEqual(self.toml(), antes)                                              # sin rastro
        sys.path.insert(0, SHARE); import apariencia as ap
        if TIENE("noctalia"):
            for n, claves in ap.BARRAS.items():
                f = os.path.join(self.t, "b.toml"); t = ""
                for k, v in claves.items(): t = ap.poner_clave(t, "bar.default", k, ap.literal(v))
                open(f, "w").write(t); r = run(["noctalia", "config", "validate", f])
                self.assertNotIn("WARN", r.stdout + r.stderr, n)

    def test_deshacer_vuelve_al_estado_anterior(self):
        self.assertFalse(json.loads(self.a("catalogo").stdout)["deshacer"])
        self.assertEqual(self.a("set", "p-texto", "grande").returncode, 0)
        antes = open(self.p).read()
        self.assertEqual(self.a("preset", "cristal").returncode, 0)
        self.assertTrue(json.loads(self.a("catalogo").stdout)["deshacer"])
        self.assertEqual(self.a("deshacer").returncode, 0)
        self.assertEqual(open(self.p).read(), antes)                                      # settings.toml como estaba
        self.assertIn("TEXTO=grande", open(os.path.join(self.home, ".config/irokai/apariencia.conf")).read())
        self.assertNotEqual(self.a("deshacer").returncode, 0)                             # solo un paso

    def test_deshacer_no_pisa_cambios_de_otros(self):
        self.assertEqual(self.a("set", "d-pos", "left").returncode, 0)
        open(self.p, "a").write('\n[location]\naddress = "Madrid"\n')                  # p. ej. el tiempo, después
        r = self.a("deshacer")
        self.assertNotEqual(r.returncode, 0); self.assertIn("Madrid", open(self.p).read())

    def test_poner_y_leer_claves_de_noctalia(self):
        # el resto de Irokai (tiempo, cambio de fondo) escribe aquí: la capa que manda, atómica, y lee lo que está en uso
        cfg = os.path.join(self.t, "cfg", "noctalia"); os.makedirs(cfg)
        open(os.path.join(cfg, "config.toml"), "w").write('[location]\naddress = "Madrid"\nauto_locate = true\n')
        env = {"XDG_CONFIG_HOME": os.path.join(self.t, "cfg")}
        r = run([sys.executable, os.path.join(SHARE, "apariencia.py"), self.p, "poner", "location.auto_locate", "false",
                 "location.address", "La Coruña", "wallpaper.automation.interval_seconds", "900"], env=self.env(**env))
        self.assertEqual(r.returncode, 0, r.stderr)
        d = self.toml()
        self.assertEqual((d["location"]["address"], d["wallpaper"]["automation"]["interval_seconds"]), ("La Coruña", 900))
        self.assertTrue(d["dock"]["pinned"])                                                          # el resto, intacto
        r = run([sys.executable, os.path.join(SHARE, "apariencia.py"), self.p, "leer", "location.address", "location.auto_locate",
                 "weather.enabled"], env=self.env(**env))
        self.assertEqual(r.stdout.split("\n")[:3], ["La Coruña", "false", ""])                     # settings.toml manda
        antes = open(self.p).read()
        for malo in (["location.address", 'x" = 1'], ["Location.address", "x"], ["location.address"]):
            self.assertNotEqual(run([sys.executable, os.path.join(SHARE, "apariencia.py"), self.p, "poner", *malo]).returncode, 0)
        self.assertEqual(open(self.p).read(), antes)

    def test_diseno_y_color_de_los_widgets(self):
        cat = lambda: {o["id"]: o["actual"] for z in json.loads(self.a("catalogo").stdout)["zonas"] for o in z["op"]}
        self.assertEqual((cat()["w-diseno"], cat()["w-acento"]), ("moderno", "primary"))          # de serie
        self.assertEqual(self.a("set", "w-diseno", "clasico").returncode, 0)
        self.assertEqual(self.a("set", "w-acento", "tertiary").returncode, 0)
        w = self.toml()["desktop_widgets"]["widget"]
        self.assertEqual(w["irk-reloj@HDMI-A-1"]["settings"], {"diseno": "clasico", "acento": "tertiary"})
        self.assertEqual(w["barras@HDMI-A-1"]["settings"], {"background": False})                  # solo los de Irokai
        self.assertEqual((cat()["w-diseno"], cat()["w-acento"]), ("clasico", "tertiary"))
        self.assertNotEqual(self.a("set", "w-diseno", "raro").returncode, 0)
        self.a("restablecer", "widgets")
        self.assertNotIn("diseno", self.toml()["desktop_widgets"]["widget"]["irk-reloj@HDMI-A-1"].get("settings", {}))

    def test_colores_en_un_solo_sitio(self):
        """Apariencia → Colores: todo lo que tiene color, con las mismas palabras; las barras de música también."""
        d = json.loads(self.a("catalogo").stdout)
        col = {o["id"]: o for o in d["zonas"][0]["op"]}
        self.assertEqual(d["zonas"][0]["id"], "colores")
        self.assertEqual(set(col), {"c-principal", "p-color", "w-acento", "c-barras", "c-esfera"})   # las ondas no admiten color
        self.assertFalse(col["c-barras"].get("falta"))
        self.assertEqual(col["c-barras"]["actual"], "serie")
        self.assertEqual(self.a("set", "c-barras", "secundario-terciario").returncode, 0)
        b = self.toml()["desktop_widgets"]["widget"]["barras@HDMI-A-1"]["settings"]
        self.assertEqual((b["color_1"], b["color_2"], b["background"]), ("secondary", "tertiary", False))
        self.assertEqual({o["id"]: o["actual"] for o in json.loads(self.a("catalogo").stdout)["zonas"][0]["op"]}["c-barras"], "secundario-terciario")
        self.a("restablecer", "colores")
        self.assertNotIn("color_1", self.toml()["desktop_widgets"]["widget"]["barras@HDMI-A-1"]["settings"])

    def test_sin_widgets_de_irokai_no_hay_menu_que_no_hace_nada(self):
        open(self.p, "w").write(self.BASE.replace('"irokai/escritorio:reloj"', '"clock"'))
        col = {o["id"]: o for z in json.loads(self.a("catalogo").stdout)["zonas"] for o in z["op"]}
        self.assertTrue(col["w-acento"]["falta"] and col["w-diseno"]["falta"] and col["w-estilo"]["falta"])
        self.assertNotEqual(self.a("set", "w-acento", "secondary").returncode, 0)
        self.assertEqual(self.a("preset", "minimal").returncode, 0)                                  # los presets siguen valiendo

    def test_presets_seguidos_y_valores_no_validos(self):
        import tomllib
        for p in ("minimal", "cristal", "grande", "ligero", "irokai"):
            self.assertEqual(self.a("preset", p).returncode, 0, p)
        self.assertEqual(self.toml(), tomllib.loads(self.BASE))                          # «irokai» = de serie
        antes = open(self.p).read()
        self.assertNotEqual(self.a("set", "d-pos", "arriba; rm -rf ~").returncode, 0)
        self.assertNotEqual(self.a("set", "inventada", "1").returncode, 0)
        self.assertEqual(open(self.p).read(), antes)

    @unittest.skipUnless(TIENE("noctalia"), "falta noctalia")
    def test_todos_los_valores_del_catalogo_los_acepta_noctalia(self):
        sys.path.insert(0, SHARE); import apariencia as ap
        malos = []
        for o in ap.OPCIONES:
            if o[5].startswith("irokai:"): continue
            for v, _ in o[4]:
                f = os.path.join(self.t, "v.toml"); open(f, "w").write(ap.poner_clave("", *o[5].rsplit(".", 1), ap.toml_de(o[5], v)))
                if "WARN" in run(["noctalia", "config", "validate", f]).stdout + run(["noctalia", "config", "validate", f]).stderr: malos.append(f"{o[0]}={v}")
        self.assertEqual(malos, [])


class AjustesDelCentro(Temporal):
    """«irokai _ajuste» recibe lo que manda el Centro: solo valores de su lista (la ciudad, solo texto normal)."""
    def ajuste(self, *args, pre=""):
        src = open(os.path.join(REPO, "bin", "irokai")).read()
        cuerpo = re.search(r"(?ms)^ajuste\(\) \{.*?^\}", src).group(0)
        log = os.path.join(self.t, "log")
        falsos = "".join(f'{f}(){{ echo "{f} $*" >> {log}; }}; ' for f in
                         ("cmd_sonidos", "cmd_fondo", "cmd_tiempo", "cmd_animaciones", "conf_set", "sonido", "cmd_modo", "cmd_hz"))
        orden = f'CONF=/dev/null; STATE={self.t}; shell_vivo(){{ return 1; }}; {pre}\nIROKAI_HOME={self.t}; mkdir -p {self.t}/bin; printf "#!/bin/sh\\necho pantallas \\$* >> {log}\\n" > {self.t}/bin/pantallas; chmod +x {self.t}/bin/pantallas\n{falsos}\n{cuerpo}\najuste "$@"'
        r = run(["bash", "-c", orden, "_", *args])
        return r.returncode, (open(log).read() if os.path.exists(log) else "")

    def test_valores_validos(self):
        for args, esperado in ((("FONDO_AUTO", "30"), "cmd_fondo auto 30"), (("SONIDOS_NIVEL", "todo"), "cmd_sonidos todo"),
                               (("PANTALLAS_MODO", "espejo"), "pantallas espejo"), (("TIEMPO_CIUDAD", "San Sebastián"), "cmd_tiempo ciudad San Sebastián"),
                               (("TIEMPO_CIUDAD", "auto"), "cmd_tiempo auto"), (("REDUCIR_ANIM", "si"), "cmd_animaciones minima")):
            rc, log = self.ajuste(*args)
            self.assertEqual(rc, 0, args); self.assertIn(esperado, log, args)
            os.remove(os.path.join(self.t, "log"))

    def test_reducir_animaciones_devuelve_las_tuyas(self):
        # quitar «Reducir animaciones» vuelve a las que tenías, no a «auto» (04/12/2026, clic real en el Centro)
        self.assertEqual(self.ajuste("REDUCIR_ANIM", "si", pre="ANIMACIONES=suave")[0], 0)
        rc, log = self.ajuste("REDUCIR_ANIM", "no", pre="ANIMACIONES=minima; REDUCIR_ANIM=si")
        self.assertEqual(rc, 0)
        self.assertIn("cmd_animaciones suave", log)
        self.assertNotIn("cmd_animaciones auto", log)
        self.assertFalse(os.path.exists(os.path.join(self.t, ".reducir-antes")))

    def test_valores_raros_se_rechazan_sin_ejecutar_nada(self):
        for args in (("FONDO_AUTO", "7"), ("SONIDOS_VOLUMEN", "9"), ("PANTALLAS_MODO", "todas"), ("PANTALLA_POS", "$(id)"),
                     ("TIEMPO_CIUDAD", "Bad;echo x"), ("TIEMPO_CIUDAD", "A$(id)"), ("TIEMPO_CIUDAD", "x`id`"), ("INVENTADA", "1")):
            rc, log = self.ajuste(*args)
            self.assertNotEqual(rc, 0, args); self.assertEqual(log, "", args)


class FondosPorEnlace(Temporal):
    """Carpeta de fondos que pasa por un enlace (otro disco): ♥ y ocultar tienen que seguir valiendo."""
    def test_ocultar_y_favorito(self):
        real = os.path.join(self.t, "disco", "Wallpapers", "cat"); os.makedirs(real)
        os.makedirs(os.path.join(self.home, "Imágenes"))
        os.symlink(os.path.dirname(real), os.path.join(self.home, "Imágenes", "Wallpapers"))
        for n in ("a.jpg", "b.jpg"): open(os.path.join(real, n), "w").write("x")
        logica = os.path.join(self.home, "Imágenes", "Wallpapers", "cat", "a.jpg")
        env = self.env(IROKAI_PRUEBAS="1")
        ir = lambda *a: run(["bash", os.path.join(REPO, "bin", "irokai"), *a], env=env)
        self.assertEqual(ir("fondo", "ocultar", os.path.join(real, "a.jpg")).returncode, 0)     # marcado con la ruta real
        ocultos = open(os.path.join(self.home, ".config/irokai/fondos-ocultos")).read().split("\n")
        self.assertIn(logica, ocultos)                                                          # …y se reconoce con la de la carpeta
        self.assertEqual(ir("fondo", "mostrar", logica).returncode, 0)
        self.assertEqual(open(os.path.join(self.home, ".config/irokai/fondos-ocultos")).read().strip(), "")


class Grabar(Temporal):
    def irokai(self, *a):
        return run(["bash", os.path.join(REPO, "bin", "irokai"), *a], env=self.env(IROKAI_PRUEBAS="1"))

    def preparar(self, wf):
        stub(self.stubs, "hyprctl", """case "$*" in monitors*) echo '[{"name":"HDMI-A-1","focused":false},{"name":"DP-2","focused":true}]';; esac""")
        stub(self.stubs, "wf-recorder", f'echo "$*" >> {self.t}/wf.log\n{wf}')
        stub(self.stubs, "noctalia", f'echo "$*" >> {self.t}/noct.log'); stub(self.stubs, "pactl", "true"); stub(self.stubs, "pw-play", "true")

    def test_graba_la_pantalla_con_foco(self):
        self.preparar("sleep 5")
        self.assertEqual(self.irokai("grabar").returncode, 0)
        self.assertIn("-o DP-2", open(os.path.join(self.t, "wf.log")).read())
        self.irokai("grabar", "parar")

    def test_si_no_graba_no_dice_grabando(self):
        self.preparar("exit 1")
        self.assertNotEqual(self.irokai("grabar").returncode, 0)
        self.assertFalse(os.path.exists(os.path.join(self.home, ".local/state/irokai/.grabando")))


class ClaveSoloAlServidor(Temporal):
    """version.json no va firmado: una dirección ajena en «zip» no recibe la clave guardada (instalaciones antiguas por zip)."""
    def test_servidor_ajeno(self):
        inst = os.path.join(self.t, "inst"); os.makedirs(inst)
        for d in ("bin", "share"): shutil.copytree(os.path.join(REPO, d), os.path.join(inst, d))
        open(os.path.join(inst, "VERSION"), "w").write("1.0.0\n")
        open(os.path.join(inst, "share/tienda.conf"), "w").write("TIENDA_URL=https://web.prueba\nSERVIDOR=https://servidor.prueba\n")
        os.makedirs(os.path.join(self.home, ".config/irokai"))
        open(os.path.join(self.home, ".config/irokai/licencia"), "w").write('CLAVE="SECRETA"\nINSTANCIA="i"\n')
        for destino, llega in (("https://malo.prueba/d?c={clave}", False), ("https://servidor.prueba/d?c={clave}", True)):
            log = os.path.join(self.t, "curl.log"); open(log, "w").close()
            stub(self.stubs, "curl", f"""echo "$*" >> {log}
                case "$*" in *version.json*) echo '{{"version":"9.9.9","zip":"{destino}"}}';; *) echo 500;; esac""")
            run(["bash", os.path.join(inst, "bin/irokai"), "actualizar", "comprobar"], env=self.env(IROKAI_PRUEBAS="1"), entrada="s\n")
            self.assertEqual("SECRETA" in open(log).read(), llega, destino)


class CanalBeta(Temporal):
    """Canal beta («irokai canal beta», o testers de las instalaciones antiguas): reciben la más nueva entre version.json y beta.json; el resto, solo version.json."""
    def ofrecida(self, canal, estable, beta, tipo="personal"):
        stub(self.stubs, "curl", f'case "$*" in *beta.json*) echo \'{{"version":"{beta}"}}\';; *) echo \'{{"version":"{estable}"}}\';; esac')
        src = open(os.path.join(REPO, "bin", "irokai")).read()
        fn = re.search(r"(?m)^version_mayor\(\).*$", src).group(0) + "\n"
        fn += "".join(re.search(rf"(?ms)^{n}\(\) \{{.*?^\}}", src).group(0) + "\n" for n in ("canal_efectivo", "json_actualizacion"))
        open(os.path.join(self.t, "licencia"), "w").write(f'CLAVE="IRK1-x"\nTIPO="{tipo}"\n')
        r = run(["bash", "-c", f"SHARE={self.t}; USERCFG={self.t}; CANAL={canal}\n{fn}json_actualizacion"], env=self.env())
        return json.loads(r.stdout)["version"]

    def test_tester_recibe_la_beta_sin_escribir_nada(self):
        self.assertEqual(self.ofrecida("", "2.2.7", "2.2.8", tipo="probador"), "2.2.8")
        self.assertEqual(self.ofrecida("", "2.2.7", "2.2.8", tipo="personal"), "2.2.7")

    def test_estable_no_ve_la_beta(self):
        self.assertEqual(self.ofrecida("estable", "2.2.7", "2.2.8"), "2.2.7")

    def test_beta_recibe_la_beta(self):
        self.assertEqual(self.ofrecida("beta", "2.2.7", "2.2.8"), "2.2.8")

    def test_beta_recibe_la_estable_si_es_mas_nueva(self):
        self.assertEqual(self.ofrecida("beta", "2.3.0", "2.2.8"), "2.3.0")


class RelojDia(unittest.TestCase):
    """Diseño «Día» del reloj: letra libre incluida (OFL) y sus ajustes."""
    def test_letra_y_ajustes(self):
        import tomllib
        self.assertTrue(os.path.exists(os.path.join(SHARE, "fuentes", "Michroma-Regular.ttf")))
        self.assertIn("SIL Open Font License", open(os.path.join(SHARE, "fuentes", "Michroma-OFL.txt")).read())   # se puede vender
        t = tomllib.load(open(os.path.join(SHARE, "noctalia-plugins", "escritorio", "plugin.toml"), "rb"))
        reloj = next(w for w in t["desktop_widget"] if w["id"] == "reloj")
        claves = {x["key"]: x for x in reloj["setting"]}
        self.assertIn("dia", [o["value"] for o in claves["diseno"]["options"]])
        for k in ("texto", "texto2", "peso_dia", "idioma_dia", "fecha_dia", "hora_dia", "sombra_dia", "kanji_dia"): self.assertIn(k, claves)
        lua = open(os.path.join(SHARE, "noctalia-plugins", "escritorio", "reloj.luau")).read()
        self.assertIn('fontFamily = C.cfg("letra_dia", "Irokai Display")', lua)
        self.assertIn("SIL Open Font License", open(os.path.join(SHARE, "fuentes", "IrokaiDisplay-OFL.txt")).read())
        self.assertTrue(os.path.exists(os.path.join(REPO, "dev", "fuentes", "irokai_display.py")))   # se puede regenerar
        fu = os.path.join(SHARE, "fuentes")
        for ttf, lic in (("Syncopate-Bold.ttf", "Syncopate-LICENSE.txt"), ("Orbitron.ttf", "Orbitron-OFL.txt"),
                         ("Audiowide-Regular.ttf", "Audiowide-OFL.txt"), ("ZenDots-Regular.ttf", "ZenDots-OFL.txt")):
            self.assertTrue(os.path.exists(os.path.join(fu, ttf)), ttf)
            self.assertRegex(open(os.path.join(fu, lic)).read(), r"SIL Open Font License|Apache License")   # libres para vender
        self.assertFalse([f for f in os.listdir(fu) if "anurati" in f.lower()])   # Anurati no es libre: no se incluye
        letras = [o["value"] for o in claves["letra_dia"]["options"]]
        self.assertEqual(letras[:2], ["Irokai Display", "Irokai Display Bold"])
        self.assertTrue(os.path.exists(os.path.join(fu, "IrokaiDisplayBold.ttf"))); self.assertIn("Anurati", letras)
        self.assertNotRegex(lua, r'"#[0-9a-fA-F]{6}/')   # Noctalia no acepta hex con transparencia («alpha suffix requires a color role»)
        b = open(os.path.join(REPO, "bin", "irokai")).read()
        self.assertIn("fuentes_irokai", b)
        self.assertRegex(b, r"_instalar-extras\).*fuentes_irokai")   # también en una instalación nueva (install.sh → _instalar-extras)


class AjustesDeWidgets(unittest.TestCase):
    """Super+M → Widgets: los ajustes de cada widget sin el modo edición."""
    TOML = textwrap.dedent('''\
        [desktop_widgets]
        enabled = true

            [desktop_widgets.widget.desktop-widget-0000000000000002]
            cx = 10.0
            type = "irokai/escritorio:reloj"

                [desktop_widgets.widget.desktop-widget-0000000000000002.settings]
                diseno = "dia"

            [desktop_widgets.widget."irk-barras@HDMI-A-1"]
            type = "audio_visualizer"

            [desktop_widgets.widget."w2@HDMI-A-1"]
            type = "irokai/escritorio:tiempo"
        ''')

    def correr(self, *a):
        d = tempfile.mkdtemp(); f = os.path.join(d, "settings.toml"); open(f, "w").write(self.TOML)
        r = subprocess.run([sys.executable, os.path.join(SHARE, "apariencia.py"), f, *a], capture_output=True, text=True)
        return r, open(f).read()

    def test_lista_con_ids_sin_comillas(self):   # Noctalia escribe «widget.desktop-widget-…» sin comillas: antes no se veía
        r, _ = self.correr("widgets")
        d = json.loads(r.stdout)
        self.assertEqual([(w["tipo"], w["nombre"]) for w in d], [("reloj", "Irokai Reloj"), ("tiempo", "Irokai Clima")])
        aj = {a["clave"]: a["valor"] for a in d[0]["ajustes"]}
        self.assertEqual(aj["diseno"], "dia"); self.assertIs(aj["segundos"], True); self.assertEqual(aj["tamano"], 64)

    def test_poner_y_validar(self):
        w = "desktop-widget-0000000000000002"
        r, s = self.correr("wset", w, "kanji_dia", "true"); self.assertEqual(r.returncode, 0, r.stderr)
        self.assertIn("kanji_dia = true", s); self.assertEqual(s.count("[desktop_widgets.widget.desktop-widget-0000000000000002.settings]"), 1)
        r, s = self.correr("wset", w, "tamano", "999"); self.assertIn("tamano = 140", s)          # dentro del mínimo/máximo
        r, s = self.correr("wset", w, "diseno", "defecto"); self.assertNotIn('diseno = "dia"', s)  # vuelve al de serie
        for malo in (("diseno", "xx"), ("noexiste", "1"), ("segundos", "quizas"), ("ciudad_extra", 'a"b')):
            r, _ = self.correr("wset", w, *malo); self.assertNotEqual(r.returncode, 0, malo)
        r, s = self.correr("wset", "w2@HDMI-A-1", "dias", "5"); self.assertEqual(r.returncode, 0, r.stderr)
        import tomllib; tomllib.loads(s)   # sigue siendo TOML válido

    def test_fondo_colores_y_dia_sin_tarjeta(self):
        w = "desktop-widget-0000000000000002"
        r, _ = self.correr("widgets"); aj = {a["clave"]: a for a in json.loads(r.stdout)[0]["ajustes"]}
        self.assertEqual(aj["fondo_w"]["valor"], "tarjeta")   # sin «background»: la tarjeta de serie
        r, s = self.correr("wset", w, "fondo_w", "cristal"); self.assertIn("background_opacity = 0.35", s)
        r, s = self.correr("wset", w, "fondo_w", "tarjeta"); self.assertNotIn("background", s)
        r, s = self.correr("wset", "w2@HDMI-A-1", "diseno", "moderno"); self.assertNotIn("background = false", s)
        r, s = self.correr("wset", w, "texto", "acento"); self.assertIn('texto = "acento"', s)
        r, _ = self.correr("wset", w, "fondo_w", "rosa"); self.assertNotEqual(r.returncode, 0)

    def test_dia_quita_la_tarjeta(self):   # con la tarjeta de Noctalia salía un borde y doble sombra
        self.TOML = self.TOML.replace('diseno = "dia"', 'segundos = true')
        r, s = self.correr("wset", "desktop-widget-0000000000000002", "diseno", "dia")
        self.assertIn("background = false", s); self.assertIn('diseno = "dia"', s)

    def test_migrar_tinta_dia(self):
        self.TOML = self.TOML.replace('diseno = "dia"', 'diseno = "dia"\n                tinta_dia = "acento"')
        r, s = self.correr("migrar-widgets"); self.assertEqual(r.returncode, 0, r.stderr)
        self.assertNotIn("tinta_dia", s); self.assertIn('texto = "acento"', s)
        self.assertIn("background = false", s)   # relojes «Día» que ya había: sin la tarjeta (borde y doble sombra)
        self.assertIn("migrar-widgets", open(os.path.join(REPO, "bin", "irokai")).read())

    def test_centro_y_clic_derecho(self):
        e = os.path.join(SHARE, "noctalia-plugins", "escritorio")
        c = open(os.path.join(e, "panel-centro.luau")).read()
        self.assertIn('{ "widgets", "layout-grid", "Widgets" }', c); self.assertIn('apariencia wset', c)
        self.assertIn('c:match("^widget:([^:]*):?(%a*)$")', c)
        for w in ("reloj", "tiempo", "sistema", "musica"):
            self.assertIn(f'C.raiz({{ tipo = "{w}"', open(os.path.join(e, w + ".luau")).read())
        com = open(os.path.join(e, "comun.luau")).read()
        self.assertNotIn("onRightClick", com)   # Noctalia no lo admite en una columna («has no prop 'onRightClick'»)
        for w in ("reloj", "tiempo", "sistema", "musica"):
            self.assertIn(f'C.botonAjustes("{w}")', open(os.path.join(e, w + ".luau")).read())   # ⚙ al desplegar
        import tomllib
        t = tomllib.load(open(os.path.join(e, "plugin.toml"), "rb"))
        self.assertEqual({w["id"]: w.get("name") for w in t["desktop_widget"]},
                         {"sistema": "Irokai Sistema", "reloj": "Irokai Reloj", "tiempo": "Irokai Clima", "musica": "Irokai Música"})
        self.assertGreaterEqual(next(p for p in t["panel"] if p["id"] == "panel-reloj")["height"], 700)   # el cronómetro se salía

    def test_sin_huecos_en_el_reloj(self):   # «{ x and a or nil, b }» → «ui tree node is not a table» y el reloj en blanco
        lua = open(os.path.join(SHARE, "noctalia-plugins", "escritorio", "reloj.luau")).read()
        self.assertGreaterEqual(lua.count("C.compacto("), 4)


class FondosMarca(unittest.TestCase):
    """Fondos de la marca (色界): 5 colores, el 1 es el de una instalación nueva."""
    def test_categoria_y_fondo_de_instalacion(self):
        g = open(os.path.join(SHARE, "originales", "generar.py")).read()
        self.assertIn('"irokai": marca', g); self.assertIn('"irokai": 5', g)
        self.assertIsNone(re.search(r"@[a-z0-9_.]{3,}", g))                    # nada personal en los fondos (ni @cuentas)
        inst = open(os.path.join(REPO, "install.sh")).read()
        self.assertIn('irokai fondo "$WALLS/irokai/irokai-irokai-1.png"', inst.replace('"$BIN/irokai"', "irokai"))
        self.assertIn('--solo irokai --sin-animados', open(os.path.join(REPO, "bin", "irokai")).read())   # clientes que actualizan


class ColoresPropios(Temporal):
    """Cualquier RGB para cada color de la paleta (barra, widgets, paneles…), por encima de los del fondo."""
    def test_paleta_con_colores_propios(self):
        src = os.path.join(self.t, "m3.json")
        json.dump({"colors": {k: {"dark": "#405060"} for k in ("primary", "secondary", "tertiary", "surface", "surface_variant",
                   "on_surface", "on_surface_variant", "outline", "error", "on_error")}}, open(src, "w"))
        dst = os.path.join(self.t, "viva.json")
        r = run([sys.executable, os.path.join(SHARE, "paleta_viva.py"), src, dst, "0", "--propios", "primary=#00ff66 surface=#101010 malo=#zzzzzz texto=rojo"])
        self.assertEqual(r.returncode, 0, r.stderr)
        d = json.load(open(dst))["dark"]
        self.assertEqual((d["mPrimary"], d["mSurface"]), ("#00ff66", "#101010"))
        self.assertNotEqual(d["mSecondary"], "#00ff66")                         # los demás siguen saliendo del fondo

    def test_comando_valida(self):
        b = open(os.path.join(REPO, "bin", "irokai")).read()
        self.assertIn("propio|rgb)", b); self.assertIn('--propios "${COLORES_PROPIOS:-}"', b)
        self.assertIn('[ -n "${COLORES_PROPIOS:-}" ]', b)                     # con colores propios se usa la paleta de Irokai
        self.assertIn("tusColores()", open(os.path.join(SHARE, "noctalia-plugins", "escritorio", "panel-centro.luau")).read())


class SelectorFondosRobusto(unittest.TestCase):
    """Regresión 10/11: el panal petaba (fileExists(nil)) y se quedaban huecos con fondos nuevos sin miniatura."""
    def test_panal_y_cola(self):
        lua = open(os.path.join(SHARE, "noctalia-plugins", "escritorio", "panel-fondos.luau")).read()
        self.assertIn("(r and noctalia.fileExists(r))", lua)             # r = nil mientras se genera
        self.assertIn("enMarcha < 3", lua)                              # cola: como mucho 3 a la vez
        self.assertIn("now - p < 20000".replace("now", "noctalia.nowMs()"), lua)   # petición perdida → se repite
        self.assertIn('if (src or "") == "" then', lua)                 # sin miniatura base → del original

    def test_sin_props_que_noctalia_ignora(self):
        import glob, re
        for f in glob.glob(os.path.join(SHARE, "noctalia-plugins", "escritorio", "*.luau")):
            t = open(f).read()
            self.assertIsNone(re.search(r"ui\.label\(\{[^\n]*minWidth", t), os.path.basename(f))
            self.assertIsNone(re.search(r"ui\.glyph\(\{[^\n]*tooltip", t), os.path.basename(f))

    def test_filtro_de_color_coherente(self):
        """Regresión 10/11: elegido un color no había forma visible de volver a todos, y al cambiar de categoría salía vacío."""
        lua = open(os.path.join(SHARE, "noctalia-plugins", "escritorio", "panel-fondos.luau")).read()
        self.assertIn('text = "Todos los colores"', lua)
        self.assertIn("if not hay then color = nil end", lua)          # categoría sin ese color: se quita el filtro
        self.assertIn('text = "Quitar el color"', lua)                 # y salida desde «No hay fondos aquí»
        self.assertIn('"Orden: " .. oa[2]', lua)                        # el orden no se confunde con el filtro


class EscritorioVigilante(Temporal):
    """Irokai 3: si Irokai Shell se cae, «irokai _escritorio» lo vuelve a abrir; con 3 caídas seguidas arranca Noctalia
    para no dejar a nadie sin barra, y lo apunta en escritorio.log (lo enseña el diagnóstico)."""
    def test_tres_caidas_arranca_noctalia(self):
        log = os.path.join(self.t, "qs.log")
        stub(self.stubs, "qs", f'echo "$*" >> {log}; exit 1')
        stub(self.stubs, "noctalia", f'echo noctalia >> {log}')
        stub(self.stubs, "pgrep", "exit 1")        # sin otro «qs -c irokai»: en un PC de desarrollo el escritorio de verdad cortaba el bucle
        stub(self.stubs, "pkill", "exit 0")
        stub(self.stubs, "hyprctl", "exit 0")      # la sesión sigue abierta (si no, no es una caída)
        r = run(["bash", os.path.join(REPO, "bin", "irokai"), "_escritorio"], env=self.env(IROKAI_PRUEBAS="1"), timeout=30)
        lineas = open(log).read().split()
        self.assertEqual(open(log).read().count("-c irokai"), 3, r.stderr)
        self.assertEqual(lineas[-1], "noctalia")
        reg = open(os.path.join(self.home, ".local", "state", "irokai", "escritorio.log")).read()
        self.assertIn("3 caídas seguidas", reg)

    def test_salida_normal_no_reinicia(self):
        log = os.path.join(self.t, "qs.log")
        stub(self.stubs, "qs", f'echo "$*" >> {log}; exit 0')
        run(["bash", os.path.join(REPO, "bin", "irokai"), "_escritorio"], env=self.env(IROKAI_PRUEBAS="1"), timeout=30)
        self.assertEqual(open(log).read().count("-c irokai"), 1)



# ───────────────────────── dock de Irokai Shell desde la terminal ─────────────────────────
class DockShell(Temporal):
    """«irokai dock» cambia las apps fijadas del dock de Irokai Shell (en 3.0 seguía tocando el de Noctalia y no hacía nada).
    Sin el escritorio en marcha solo se toca dockFijados (antes se iba a borrar el resto de ajustes)."""
    def dock(self, *a):
        src = open(os.path.join(REPO, "bin", "irokai")).read()
        f = re.search(r"(?ms)^cmd_dock\(\) \{.*?^\}", src).group(0)
        pre = f"CFG={self.home}/.config; SHARE={SHARE}; c_g=; c_r=; shell_vivo(){{ return 1; }}\n"
        return run(["bash", "-c", pre + f + '\ncmd_dock "$@"', "x", *a], env=self.env())

    def test_poner_quitar_y_mover_sin_tocar_lo_demas(self):
        sj = os.path.join(self.home, ".config", "irokai", "shell.json"); os.makedirs(os.path.dirname(sj))
        json.dump({"dockFijados": ["kitty", "firefox"], "radio": 6}, open(sj, "w"))
        self.assertEqual(self.dock("poner", "code").returncode, 0)
        self.assertIn("ya está", self.dock("poner", "Code").stdout)
        self.assertEqual(self.dock("subir", "code").returncode, 0)
        d = json.load(open(sj))
        self.assertEqual(d["dockFijados"], ["kitty", "code", "firefox"]); self.assertEqual(d["radio"], 6)
        self.assertEqual(self.dock("quitar", "kitty").returncode, 0)
        self.assertNotEqual(self.dock("quitar", "no-esta").returncode, 0)
        self.assertEqual(self.dock("lista").stdout.split(), ["code", "firefox"])


class PerfilPorPantalla(Temporal):
    """Perfiles automáticos: PERFIL_EXTERNA con el monitor externo, PERFIL_PORTATIL sin él; sin repetir en cada parpadeo."""
    def test_cambia_segun_la_pantalla(self):
        src = open(os.path.join(REPO, "bin", "irokai")).read()
        f = re.search(r"(?ms)^perfil_por_pantalla\(\) \{.*?^\}", src).group(0)
        sysd = os.path.join(self.t, "sys", "class", "drm")
        for p in ("card1-eDP-1", "card1-HDMI-A-1"):
            os.makedirs(os.path.join(sysd, p)); open(os.path.join(sysd, p, "status"), "w").write("connected\n")
        for n in ("Trabajo", "Viaje"):
            os.makedirs(os.path.join(self.home, ".config", "irokai", "perfiles", n))
        st = os.path.join(self.t, "st"); os.makedirs(st)
        pre = (f'CFG={self.home}/.config; STATE={st}; IROKAI_SYS={self.t}/sys; PERFIL_EXTERNA=Trabajo; PERFIL_PORTATIL=Viaje\n'
               'cmd_perfil(){ echo "PUESTO $2" >> "$STATE/log"; }; aviso(){ :; }\n')
        corre = lambda: run(["bash", "-c", pre + f + "\nperfil_por_pantalla"], env=self.env())
        corre(); corre()
        open(os.path.join(sysd, "card1-HDMI-A-1", "status"), "w").write("disconnected\n")
        corre()
        self.assertEqual(open(os.path.join(st, "log")).read().split("\n")[:-1], ["PUESTO Trabajo", "PUESTO Viaje"])


class PerfilPorHora(Temporal):
    """Perfiles automáticos por la hora: PERFIL_DIA (7-20 h) y PERFIL_NOCHE; una vez por tramo, nunca jugando."""
    def test_dia_y_noche(self):
        src = open(os.path.join(REPO, "bin", "irokai")).read()
        f = "\n".join(re.search(rf"(?ms)^{n}\(\) \{{.*?^\}}" if n != "tramo_del_dia" else r"(?m)^tramo_del_dia\(\) \{.*$", src).group(0)
                      for n in ("tramo_del_dia", "perfil_por_hora"))
        for n in ("Claro", "Oscuro"):
            os.makedirs(os.path.join(self.home, ".config", "irokai", "perfiles", n))
        st = os.path.join(self.t, "st"); os.makedirs(st)
        pre = (f'CFG={self.home}/.config; STATE={st}; PERFIL_DIA=Claro; PERFIL_NOCHE=Oscuro\n'
               'cmd_perfil(){ echo "PUESTO $2" >> "$STATE/log"; }; aviso(){ :; }\n')
        corre = lambda h: run(["bash", "-c", pre + f + "\nperfil_por_hora"], env=self.env(IROKAI_HORA=h))
        corre("09"); corre("15"); corre("22"); corre("23")
        open(os.path.join(st, "modo"), "w").write("juego\n")
        corre("08")
        self.assertEqual(open(os.path.join(st, "log")).read().split("\n")[:-1], ["PUESTO Claro", "PUESTO Oscuro"])
