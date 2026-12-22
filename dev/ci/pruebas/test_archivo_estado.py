"""22/12/2026: en una instalación nueva el botón «Modo juego» no se encendía hasta volver a entrar, porque un FileView no se
entera de que aparece un archivo que no existía. Los estados de una palabra usan ArchivoEstado, que lo crea."""
import re, unittest
from pathlib import Path
S = Path(__file__).resolve().parents[3] / "shell"
def lee(f): return (S / f).read_text(encoding="utf-8")

class Estado(unittest.TestCase):
    def test_se_crea_si_falta(self):
        t = lee("nucleo/ArchivoEstado.qml")
        self.assertIn("onLoadFailed", t); self.assertIn("FileNotFound", t); self.assertIn('Quickshell.env("XDG_STATE_HOME")', t)
        self.assertIn("ArchivoEstado 1.0 ArchivoEstado.qml", lee("nucleo/qmldir"))

    def test_modo_nunca_vacio(self):
        # bash reads it with «cat modo || echo normal»: an empty file would be neither
        self.assertIn('nombre: "modo"; inicial: "normal"', lee("servicios/Irokai.qml"))

    def test_nadie_vigila_un_estado_a_mano(self):
        for f in S.rglob("*.qml"):
            if f.name == "ArchivoEstado.qml": continue
            for b in re.findall(r"FileView \{.{0,300}", f.read_text(encoding="utf-8"), re.S):
                if "watchChanges: true" in b: self.assertNotRegex(b.split("watchChanges")[0], r'/irokai/(modo|\.nivel|actualizaciones)', f.name)

    def test_paleta_se_busca_hasta_que_existe(self):
        self.assertIn("running: !archivo.loaded; onTriggered: archivo.reload()", lee("nucleo/Paleta.qml"))

if __name__ == "__main__": unittest.main()
