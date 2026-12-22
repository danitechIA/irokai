"""22/12/2026, monitor del sistema: el gasto de CPU es el de ahora (dos lecturas; el de ps es la media de toda la vida del
proceso), se ordena por CPU o RAM, las filas no se mueven con el ratón encima, no se puede cerrar el compositor sea cual
sea, y la red no cuenta dos veces lo que pasa por una VPN o un contenedor. Además: presentar no guarda «No molestar»."""
import json, shutil, subprocess, unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3]


def js(cuerpo):
    f = (R / "shell/servicios/Procesos.js").read_text(encoding="utf-8").replace(".pragma library", "")
    r = subprocess.run(["node", "-e", f + "\nconsole.log(JSON.stringify((() => {" + cuerpo + "})()))"], capture_output=True, text=True, timeout=30)
    assert r.returncode == 0, r.stderr
    return json.loads(r.stdout)


@unittest.skipUnless(shutil.which("node"), "sin node")
class Procesos(unittest.TestCase):
    def test_gasto_de_ahora(self):
        r = js(r"""const a = leer("10 1 yo 1000 50.0 2048 viejo\n11 1 yo 0 0.0 1024 nuevo app", "yo")
            const b = leer("10 1 yo 1000 49.0 2048 viejo\n11 1 yo 200 9.0 1024 nuevo app\n12 1 yo 500 9.0 1024 recien", "yo")
            return ahora(b, tics(a), 2).map(p => [p.nombre, p.cpu])""")
        self.assertEqual(r, [["viejo", 0], ["nuevo app", 100], ["recien", 0]])

    def test_agrupa_ordena_y_se_esta_quieto(self):
        r = js(r"""const g = agrupar(leer("1 0 yo 0 10 10240 a\n3 1 yo 0 20 10240 a\n4 1 yo 0 5 90000 b\n5 1 root 0 90 1 c", "yo"), 1)
            return [ordenar(g, "cpu").map(x => x.nombre), ordenar(g, "ram").map(x => x.nombre), ordenar(g, "cpu", ["b", "ido", "a"]).map(x => x.nombre),
                    g[0].n, g[0].cpu, g.map(x => x.propio)]""")
        self.assertEqual(r, [["c", "a", "b"], ["b", "a", "c"], ["b", "a", "c"], 2, 30, [True, True, False]])

    def test_lo_vital_no_se_cierra(self):
        r = js(r"""return ["Hyprland", "sway", "niri", "labwc", "river", "wayfire", "kwin_wayland", "cosmic-comp", "qs", "systemd", "hyprlock", "firefox", "kitty"]
            .map(n => leer("9 1 yo 0 0 1 " + n, "yo")[0].propio)""")
        self.assertEqual(r, [False] * 11 + [True] * 2)

    def test_el_medidor_no_sale(self):
        r = js(r"""return leer("7 1 yo 0 0 1 sh\n8 7 yo 0 0 1 ps\n9 7 yo 0 0 1 awk\n10 1 yo 0 0 1 awk\n2 0 root 0 0 0 kthreadd\n5 2 root 0 0 0 kworker", "yo").map(p => p.pid)""")
        self.assertEqual(r, [10])

    def test_red_sin_contar_doble(self):
        r = js(r"""return red("a\nb\n lo: 5 0 0 0 0 0 0 0 5\nwlan0: 100 0 0 0 0 0 0 0 7\n tun0: 90 0 0 0 0 0 0 0 6\ndocker0: 3 0 0 0 0 0 0 0 3\nenp3s0:1 0 0 0 0 0 0 0 1\n")""")
        self.assertEqual(r, [101, 8])

    def test_lo_que_da_el_guion_se_entiende(self):
        t = subprocess.run(["sh", str(R / "share/procesos.sh")], capture_output=True, text=True, timeout=30).stdout
        lineas = [l for l in t.splitlines() if l.strip()]
        n = js("return leer(" + json.dumps(t) + ", 'x').length")
        self.assertGreater(n, 0)
        self.assertRegex(lineas[0], r"^\d+ \d+ \S+ \d+ [\d.]+ \d+ \S")


class Presentar(unittest.TestCase):
    def test_no_toca_el_ajuste(self):
        self.assertNotIn("noMolestar =", (R / "shell/servicios/Pantalla.qml").read_text(encoding="utf-8"))
        self.assertIn("Ajustes.a.noMolestar || Pantalla.presentando", (R / "shell/servicios/Notificaciones.qml").read_text(encoding="utf-8"))


if __name__ == "__main__":
    unittest.main()
