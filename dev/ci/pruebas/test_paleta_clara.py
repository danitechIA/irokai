"""Paleta clara: tarjetas, buscadores, pistas e interruptores se pintaban con blanco translúcido fijo y con un fondo claro
no se veían. Ahora usan Paleta.velo() (blanco en oscuro, negro en claro) y las capas se oscurecen a partir del fondo."""
import re, unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3] / "shell"


class PaletaClara(unittest.TestCase):
    def test_paleta(self):
        p = (R / "nucleo/Paleta.qml").read_text(encoding="utf-8")
        self.assertIn("readonly property bool claro:", p)
        self.assertIn("function velo(a) { return claro ? Qt.rgba(0, 0, 0,", p)
        self.assertIn("claro ? Qt.darker(fondo, 1.07)", p)

    def test_sin_veladuras_blancas_fijas(self):
        malos = []
        for f in R.rglob("*.qml"):
            # (la pantalla de bloqueo tiene siempre fondo oscuro: ahí el velo es blanco a propósito; la miniatura de un look
            #  dibuja su propio escritorio con los colores del look, no con la paleta de ahora)
            if f.name in ("greeter.qml", "Tarjeta.qml", "Paleta.qml", "Pantalla_.qml", "Boton.qml", "Fondo.qml", "MiniEscritorio.qml"):
                continue
            for m in re.finditer(r"Qt\.rgba\(1, 1, 1, (0\.[0-4]\d*)\)", f.read_text(encoding="utf-8")):
                malos.append(f"{f.relative_to(R)} {m.group(0)}")
        self.assertEqual(malos, [])


    def test_bloqueo_siempre_legible(self):
        b = (R / "modulos/bloqueo/Pantalla_.qml").read_text(encoding="utf-8")
        self.assertNotRegex(b, r"Paleta\.(texto|suave|velo)\b")
        self.assertIn('color: Paleta.claro ? "#16181a" : Paleta.superficie', b)
        self.assertNotRegex(b, r"Boton \{ (?!sobreOscuro: true)")
        self.assertIn("property bool sobreOscuro: false", (R / "componentes/Boton.qml").read_text(encoding="utf-8"))


if __name__ == "__main__":
    unittest.main()
