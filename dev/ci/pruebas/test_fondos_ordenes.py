"""Órdenes de fondos: siguiente/anterior con la carpeta en un enlace, añadir sin pisar nada, y descargas solo de imágenes de verdad."""
import http.server, os, shutil, struct, subprocess, sys, tempfile, threading, unittest, zlib
from pathlib import Path

R = Path(__file__).resolve().parents[3]


def png(n):
    """Un PNG de 1×1 distinto para cada n."""
    def t(k, d): return struct.pack(">I", len(d)) + k + d + struct.pack(">I", zlib.crc32(k + d))
    return b"\x89PNG\r\n\x1a\n" + t(b"IHDR", struct.pack(">IIBBBBB", 1, 1, 8, 2, 0, 0, 0)) + t(b"IDAT", zlib.compress(bytes([0, n, n, n]))) + t(b"IEND", b"")


class Web(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        d, falta = {"/web.jpg": (b"<html>hola</html>", 0), "/mi%20foto?x=1": (png(9), 0), "/cortada.png": (png(8), 50)}.get(self.path, (None, 0))
        if d is None: return self.send_error(404)
        self.send_response(200); self.send_header("Content-Length", str(len(d) + falta)); self.end_headers(); self.wfile.write(d)

    def log_message(self, *a): pass


class Ordenes(unittest.TestCase):
    def setUp(self):
        self.t = Path(tempfile.mkdtemp(prefix="irokai-fondos-")); self.addCleanup(shutil.rmtree, self.t, True)
        (self.t / "disco/anime").mkdir(parents=True); (self.t / "estado").mkdir()
        for i in "abc": (self.t / f"disco/anime/{i}.png").write_bytes(png(ord(i)))
        (self.t / "Wallpapers").symlink_to(self.t / "disco")

    def sh(self, guion, falla=False):
        """El módulo de verdad, con el escritorio y los avisos de mentira."""
        pre = f'''T="{self.t}"; WALLS="$T/Wallpapers"; ANIM_DIR="$WALLS/animados"; STATE="$T/estado"; CACHE="$T/cache"; USERCFG="$T/conf"; SHARE="{R}/share"; CONF="$T/c"
            IMG_RE='.*\\.(jpg|jpeg|png|webp|bmp)$'; VID_RE='.*\\.(mp4|webm|mkv|mov|gif)$'; export IROKAI_ESPERA_FONDO=0
            aviso() {{ :; }}; hecho() {{ :; }}; di() {{ :; }}; die() {{ echo "ERROR $1"; exit 1; }}; sleep() {{ :; }}; hyprctl() {{ return 1; }}
            . "{R}/lib/irokai/50-wallpaper.sh"
            parar_mpvpaper() {{ :; }}; wallpaper_get() {{ :; }}; wallpaper_set() {{ :; }}; colores_rapidos() {{ :; }}; qs_ipc() {{ :; }}; a_pantalla() {{ echo "$1"; }}; sincronizar_pantalla() {{ :; }}
            poner_animado() {{ echo "ANIMADO $1"; }}
            puesto() {{ basename "$(cat "$STATE/fondo")"; }}
            '''
        r = subprocess.run(["bash", "-c", pre + guion], capture_output=True, text=True, timeout=40)
        self.assertEqual((r.returncode != 0, r.stderr), (falla, ""), r.stdout)
        return r.stdout.split("\n")[:-1]

    def test_siguiente_y_anterior_con_la_carpeta_enlazada(self):
        self.assertEqual(self.sh('cmd_fondo "$WALLS/anime/a.png"; for x in siguiente siguiente siguiente anterior; do cmd_fondo $x; puesto; done'), ["b.png", "c.png", "a.png", "c.png"])
        # y si lo guardado era la ruta real (de una versión anterior)
        self.assertEqual(self.sh('echo "$T/disco/anime/b.png" > "$STATE/fondo"; cmd_fondo siguiente; puesto'), ["c.png"])

    def test_aleatorio_nunca_repite_el_de_ahora(self):
        r = self.sh('cmd_fondo "$T/disco/anime/a.png"; for i in $(seq 15); do x="$(puesto)"; cmd_fondo aleatorio; [ "$x" != "$(puesto)" ] || echo REPITE; done')
        self.assertEqual(r, [])

    def test_ocultar_un_fondo_que_es_un_enlace(self):
        (self.t / "otro.png").write_bytes(png(1)); (self.t / "disco/anime/d.png").symlink_to(self.t / "otro.png")
        self.assertEqual(self.sh('mkdir -p "$USERCFG"; cmd_fondo ocultar "$WALLS/anime/d.png" >/dev/null; lista_fondos | grep -c .; cmd_fondo mostrar "$WALLS/anime/d.png" >/dev/null; lista_fondos | grep -c .'), ["3", "4"])

    def test_anadir_no_pisa_ni_pone_el_viejo(self):
        for i in (1, 2): (self.t / f"d{i}").mkdir(); (self.t / f"d{i}/foto.png").write_bytes(png(i))
        r = self.sh('for d in d1 d2 d2; do cmd_fondo añadir "$T/$d/foto.png" >/dev/null; puesto; done')
        self.assertEqual(r, ["foto.png", "foto-2.png", "foto-2.png"])
        self.assertEqual((self.t / "disco/mios/foto.png").read_bytes(), png(1))

    def test_anadir_algo_que_no_es_imagen(self):
        (self.t / "nota.txt").write_text("hola"); (self.t / "vacia").mkdir()
        self.assertIn("ERROR", self.sh('cmd_fondo añadir "$T/nota.txt"', True)[0])
        self.assertIn("ERROR", self.sh('cmd_fondo añadir "$T/vacia"', True)[0])

    def test_descargas(self):
        s = http.server.ThreadingHTTPServer(("127.0.0.1", 0), Web); self.addCleanup(s.server_close); self.addCleanup(s.shutdown)
        threading.Thread(target=s.serve_forever, daemon=True).start(); u = f"http://127.0.0.1:{s.server_port}"
        for _ in range(2):      # la segunda vez no la repite
            self.assertEqual(self.sh(f'cmd_fondo añadir "{u}/mi%20foto?x=1" >/dev/null; puesto'), ["mi foto.png"])
        for malo in ("web.jpg", "cortada.png", "no-existe.png"):
            self.assertIn("ERROR No se pudo descargar: ", self.sh(f'cmd_fondo añadir "{u}/{malo}"', True)[0])
        self.assertEqual(os.listdir(self.t / "disco/mios"), ["mi foto.png"])        # ni restos a medias

    def test_pantallas_fuera_de_hyprland(self):
        t = (R / "lib/irokai/10-desktop.sh").read_text(encoding="utf-8"); i = t.index("monitores_json() {"); f = t[i:t.index("; }\n", i) + 4]
        self.assertEqual(self.sh(f + '''qs_ipc() { echo '[{"name":"DP-1","width":3840,"height":2160,"focused":true}]'; }; tam_pantalla'''), ["3840 2160"])
        self.assertEqual(self.sh(f + '''rm -f "$STATE/.pantalla-tam"; qs_ipc() { :; }; tam_pantalla; [ -e "$STATE/.pantalla-tam" ] || echo sin guardar'''), ["1920 1080", "sin guardar"])


if __name__ == "__main__":
    unittest.main()
