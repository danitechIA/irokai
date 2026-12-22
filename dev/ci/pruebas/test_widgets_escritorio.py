"""Widgets de escritorio nuevos (22/12/2026): Carpeta, Buscador, De un vistazo y el reloj de láminas."""
import re, subprocess, tempfile, unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3]
W = R / "shell/modulos/widgets"


def lee(n): return (W / n).read_text(encoding="utf-8")


class Carpeta(unittest.TestCase):
    def orden(self):
        t = lee("CarpetaW.qml"); i = t.index('command: ["sh", "-c", '); j = t.index(', "sh", raiz.pedida]', i)
        return "".join(eval(x) for x in re.findall(r"'(?:[^'\\]|\\.)*'", t[i:j]))

    def busca(self, casa, pedida, dirs):
        b = casa / "bin"; b.mkdir(exist_ok=True); x = b / "xdg-user-dir"
        x.write_text("#!/bin/sh\ncase $1 in DESKTOP) echo '%s';; DOWNLOAD) echo '%s';; esac\n" % dirs); x.chmod(0o755)
        return subprocess.run(["sh", "-c", self.orden(), "sh", pedida], env={"HOME": str(casa), "PATH": f"{b}:/usr/bin:/bin"}, capture_output=True, text=True).stdout

    def test_que_carpeta(self):
        with tempfile.TemporaryDirectory() as d:
            casa = Path(d); e, b = casa / "Escritorio", casa / "Mis descargas"
            e.mkdir(); b.mkdir(); (b / "a.txt").touch()
            self.assertEqual(self.busca(casa, "", (e, b)), str(b))                 # el escritorio, vacío: las descargas
            (e / "b.txt").touch()
            self.assertEqual(self.busca(casa, "", (e, b)), str(e))
            self.assertEqual(self.busca(casa, "", (casa, casa / "no")), str(casa))  # sin carpetas del sistema: la personal
            self.assertEqual(self.busca(casa, "~/Mis descargas", (e, b)), str(b))
            self.assertEqual(self.busca(casa, "~/noexiste", (e, b)), "")            # se dice, no se enseña otra
            self.assertEqual(self.busca(casa, "$(touch x)", (e, b)), "")

    def test_abre_sin_consola(self):
        t = lee("CarpetaW.qml")
        self.assertIn('execDetached(["xdg-open", a.modelData.ruta])', t)          # lista de argumentos: un nombre raro no es una orden
        self.assertIn("JSON.stringify(l) !== JSON.stringify(archivos)", t)        # solo se redibuja si cambia algo


class Otros(unittest.TestCase):
    def test_paneles_que_abre_existen(self):
        shell = (R / "shell/shell.qml").read_text(encoding="utf-8")
        for n in re.findall(r', "(\w+)"\]$|"(\w+)"\]\n', lee("VistazoW.qml")):
            self.assertIn(f'"{n[0] or n[1]}"', shell)
        self.assertIn('Paneles.abrir("lanzador", "")', lee("BuscadorW.qml"))

    def test_laminas_no_gira_escondida(self):
        self.assertIn("if (!ahora || !visible)", lee("Laminas.qml"))


if __name__ == "__main__":
    unittest.main()
