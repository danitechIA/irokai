"""Aviso de Bloq Mayús al escribir contraseñas: antes la pantalla de bloqueo tenía el aviso pero nadie lo encendía
(bloqMayus siempre false). Ahora lo da el servicio Teclado (hyprctl devices) mientras alguien lo pide."""
import re, unittest
from pathlib import Path

RAIZ = Path(__file__).resolve().parents[3]
lee = lambda f: (RAIZ / f).read_text(encoding="utf-8")


class BloqMayus(unittest.TestCase):
    def test_servicio(self):
        t = lee("shell/servicios/Teclado.qml")
        self.assertIn('["hyprctl", "devices", "-j"]', t)
        self.assertIn("/sys/class/leds/*capslock/brightness", t)   # otros compositores: la luz del teclado
        self.assertIn("running: raiz.usuarios > 0", t)       # sin nadie que lo pida, no pregunta
        self.assertIn("k.capsLock === true", t)
        self.assertIn("singleton Teclado 1.0 Teclado.qml", lee("shell/servicios/qmldir"))

    def test_bloqueo_y_polkit(self):
        b = lee("shell/modulos/bloqueo/Pantalla_.qml")
        self.assertIn("visible: Teclado.bloqMayus", b)
        self.assertIn("Teclado.pedir(true)", b); self.assertIn("Component.onDestruction: Teclado.pedir(false)", b)
        self.assertNotIn("property bool bloqMayus: false", b)
        p = lee("shell/modulos/polkit/PolkitTarjeta.qml")
        self.assertIn("visible: Teclado.bloqMayus", p); self.assertIn("Component.onCompleted: Teclado.pedir(true)", p); self.assertIn("Component.onDestruction: Teclado.pedir(false)", p)


if __name__ == "__main__":
    unittest.main()
