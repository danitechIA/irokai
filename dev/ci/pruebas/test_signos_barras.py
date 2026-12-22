"""Lo que dicen los iconos de estado es lo mismo en todas las barras (servicios/Signos.qml), con su distro, teclado y grados."""
import json, re, shutil, subprocess, unittest
from pathlib import Path

SH = Path(__file__).resolve().parents[3] / "shell"
BARRAS = sorted((SH / "modulos/barra").glob("Barra*.qml"))


def leer(f): return (SH / f).read_text(encoding="utf-8")


def node(archivo, expresion):
    codigo = leer(archivo).replace(".pragma library", "") + "\nconsole.log(JSON.stringify(" + expresion + "))"
    r = subprocess.run(["node", "-e", codigo], capture_output=True, text=True, timeout=30)
    assert r.returncode == 0, r.stderr
    return json.loads(r.stdout)


class Signos(unittest.TestCase):
    @unittest.skipUnless(shutil.which("node"), "sin node")
    def test_teclado(self):
        """«Spanish» salía como SP y «German» como GE."""
        r = node("servicios/Teclas.js", '["Spanish","German (Switzerland)","English (US)","English (UK)","English (Dvorak)","Klingon","",null].map(corto)')
        self.assertEqual(r, ["ES", "DE", "US", "UK", "EN", "KL", "", ""])

    @unittest.skipUnless(shutil.which("node"), "sin node")
    def test_sello_de_la_distro(self):
        """El sello era el de Arch también en Fedora."""
        casos = ["ID=arch", "NAME=X\nID=cachyos\nID_LIKE=arch", "ID=fedora", 'ID=linuxmint\nID_LIKE="ubuntu debian"', 'ID="opensuse-tumbleweed"\nID_LIKE="opensuse suse"', "ID=rara", ""]
        r = node("servicios/Distro.js", json.dumps(casos) + ".map(sello)")
        s = node("servicios/Distro.js", "SELLOS")
        self.assertEqual(r[:5], [s["arch"], s["arch"], s["fedora"], s["ubuntu"], s["opensuse"]])
        self.assertEqual(r[5], r[6]); self.assertNotIn(r[5], s.values())
        for f in BARRAS: self.assertNotIn('"\U000f08c7"', f.read_text(encoding="utf-8"), f.name)

    def test_una_sola_verdad(self):
        """Ninguna barra vuelve a decidir por su cuenta el icono de red, volumen o batería."""
        for f in BARRAS:
            t = f.read_text(encoding="utf-8")
            self.assertNotIn('"signal_wifi_', t, f.name); self.assertNotIn('"volume_up"', t, f.name); self.assertNotIn('"battery_" +', t, f.name)

    def test_rueda_por_pasos(self):
        """Cada evento de un touchpad contaba como una muesca entera: el volumen saltaba."""
        for f in BARRAS:
            t = f.read_text(encoding="utf-8")
            self.assertNotIn("angleDelta", t, f.name); self.assertNotRegex(t, r"\bWheelHandler\b", f.name)
        self.assertIn("PointerDevice.TouchPad", leer("componentes/RuedaPasos.qml"))

    def test_grados(self):
        """Los grados pasan todos por Tiempo.grados: con Fahrenheit no puede quedar un sitio en Celsius."""
        self.assertIn('k: "grados"', leer("nucleo/Esquema.js"))
        for f in SH.rglob("*.qml"):
            if f.name == "Tiempo.qml": continue
            self.assertNotRegex(f.read_text(encoding="utf-8"), r"\.(temp|max|min|sensacion)\)? \+ [^\n]{0,12}\"°", f.name)

    def test_iconos_con_gemelo(self):
        """Sin la fuente Material, un icono sin gemelo se quedaba en un punto."""
        js = leer("nucleo/IconosMaterial.js")
        hay = set(re.findall(r'": "([a-z0-9_]+)"', js)) | set(re.findall(r'\b([a-z0-9_]+): "', js.split("OTROS")[1]))
        faltan = set()
        for f in SH.rglob("*.qml"):
            for l in f.read_text(encoding="utf-8").splitlines():
                if re.search(r"IconoM|Ico |Util|icono:|text: ", l): faltan |= {x for x in re.findall(r'"([a-z][a-z0-9]*(?:_[a-z0-9]+)+)"', l) if x not in hay}
        self.assertEqual(faltan, set())

    def test_ajustes_de_fabrica(self):
        """Un ajuste con «~/» salía siempre como cambiado, y restablecer su pestaña dejaba la ruta sin expandir."""
        t = leer("nucleo/Ajustes.qml")
        self.assertRegex(t, r"function restablecerPestana\(p\) \{.*expandir\(\) \}")
        self.assertRegex(t, r"function esDeFabrica\(k\) \{.*home \+ d\.slice\(1\)")

    def test_riel_a_un_lado(self):
        """Elegir «Riel» con la barra arriba sacaba otra barra sin avisar."""
        t = leer("nucleo/Ajustes.qml")
        self.assertIn('if (k === "barraCara") objeto.barraPosicion = "izquierda"', t)
        self.assertIn("!raiz.deshaciendo && !raiz.aplicando) raiz.encajar(k)", t)


if __name__ == "__main__":
    unittest.main()
