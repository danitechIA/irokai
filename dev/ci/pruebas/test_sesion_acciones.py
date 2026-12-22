"""Menú de sesión: cada botón hace lo suyo y los que el equipo no puede hacer no salen.

«Hibernar» salía siempre: sin zona de intercambio (lo normal) systemd se niega y el botón no hacía nada. Y la lista estaba escrita
seis veces, con el orden de la preselección aparte.
"""
import re, unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3] / "shell"
P = (R / "modulos/sesion/Sesion_.qml").read_text()
S = (R / "servicios/Sesion.qml").read_text()


class Acciones(unittest.TestCase):
    def test_cada_orden_existe_y_las_teclas_no_se_repiten(self):
        tabla = P[P.index("property var acciones:"):P.index("property var orden:")]
        filas = dict(re.findall(r'^\s+(\w+): \["[^"]+", Idioma\.t\("[^"]+"\), "(\w)"', tabla, re.M))
        orden = P[P.index("property var orden:"):P.index("property var opciones:")]
        usadas = set(re.findall(r'"(\w+)"', orden)) - {"rejilla"}
        self.assertEqual(usadas, set(filas)); self.assertEqual(len(filas), 8)
        self.assertEqual(len(set(filas.values())), 8)
        for id_, orden_ in (("apagar", "Sesion.apagar()"), ("reiniciar", "Sesion.reiniciar()"), ("suspender", "Sesion.suspender()"), ("salir", "Sesion.salir()")):
            self.assertRegex(tabla, rf"{id_}: \[.*{re.escape(orden_)}")

    def test_solo_lo_que_se_puede(self):
        self.assertIn('id === "hibernar" ? Sesion.puedeHibernar', P); self.assertIn('id === "bios" ? Sesion.puedeBios', P)
        self.assertIn("property bool puedeHibernar: false", S)      # hasta saberlo, no se ofrece
        self.assertIn("(yes|challenge)", S)

    def test_hibernar_bloquea(self):
        self.assertRegex(S, r"function hibernar\(\) \{ bloquear\(\)")

    def test_fondos_filtro_sin_nada_tiene_salida(self):
        f = (R / "modulos/fondos/Selector.qml").read_text()
        self.assertIn("Ver todos los fondos", f); self.assertIn('Idioma.t("No hay fondos aquí")', f)


if __name__ == "__main__":
    unittest.main()
