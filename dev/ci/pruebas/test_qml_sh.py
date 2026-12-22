"""qml.sh tiene que FALLAR con un QML roto: del 21 al 22/12/2026 guardaba los errores en archivos ocultos y daba siempre ✔."""
import os, shutil, subprocess, tempfile, unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3]
HAY = shutil.which("qmllint") or os.path.exists("/usr/lib/qt6/bin/qmllint")


@unittest.skipUnless(HAY, "sin qmllint")
class QmlSh(unittest.TestCase):
    def pasar(self, cuerpo):
        with tempfile.TemporaryDirectory() as d:
            ci, sub = Path(d) / "dev/ci", Path(d) / "shell/componentes"
            ci.mkdir(parents=True); sub.mkdir(parents=True)
            shutil.copy(R / "dev/ci/qml.sh", ci)
            (sub / "X.qml").write_text("import QtQuick\n" + cuerpo + "\n", encoding="utf-8")
            (sub / "qmldir").write_text("X 1.0 X.qml\n", encoding="utf-8")
            for c in ("servicios", "nucleo"):
                (Path(d) / "shell" / c).mkdir()
                (Path(d) / "shell" / c / "Y.qml").write_text("import QtQuick\nItem {}\n", encoding="utf-8")
                (Path(d) / "shell" / c / "qmldir").write_text("Y 1.0 Y.qml\n", encoding="utf-8")
            return subprocess.run(["bash", str(ci / "qml.sh")], capture_output=True, text=True, timeout=120)

    def test_uno_bueno_pasa(self):
        r = self.pasar("Item { property int a: 1 }")
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)

    def test_uno_roto_falla(self):
        r = self.pasar("Item { property bool a: true, b: false }")
        self.assertNotEqual(r.returncode, 0, r.stdout); self.assertIn("X.qml", r.stdout)


if __name__ == "__main__":
    unittest.main()
