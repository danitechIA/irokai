"""El mismo aviso otra vez es una tarjeta con «×2», no dos; y vaciar la lista quita también los que siguen en pantalla."""
import json, re, shutil, subprocess, unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3]
JS = (R / "shell/servicios/Repetidos.js").read_text(encoding="utf-8").replace(".pragma library", "")
QML = (R / "shell/servicios/Notificaciones.qml").read_text(encoding="utf-8")


def pasar(avisos):
    guion = JS + f"\nlet l = []; for (const e of {json.dumps(avisos)}) l = poner(l, e); console.log(JSON.stringify(l))"
    return json.loads(subprocess.run(["node", "-e", guion], capture_output=True, text=True, check=True, timeout=20).stdout)


def aviso(titulo, hora, app="Batería", cuerpo="Queda un 5 %"): return dict(app=app, titulo=titulo, cuerpo=cuerpo, hora=hora)


@unittest.skipIf(shutil.which("node") is None, "sin node")
class Repetidos(unittest.TestCase):
    def test_se_juntan(self):
        l = pasar([aviso("Baja", 1), aviso("Otra", 2), aviso("Baja", 3), aviso("Baja", 4)])
        self.assertEqual([(x["titulo"], x.get("veces", 1), x["hora"]) for x in l], [("Baja", 3, 4), ("Otra", 1, 2)])

    def test_distintos_no(self):
        self.assertEqual(len(pasar([aviso("Ana", 1, cuerpo="hola"), aviso("Ana", 2, cuerpo="adiós"), aviso("Ana", 3, app="Correo", cuerpo="hola")])), 3)

    def test_al_dia_siguiente_es_nuevo(self): self.assertEqual(len(pasar([aviso("Baja", 0), aviso("Baja", 86400000)])), 2)

    def test_vacios_no(self): self.assertEqual(len(pasar([aviso("", 1, cuerpo=""), aviso("", 2, cuerpo="")])), 2)


class Vaciar(unittest.TestCase):
    def test_quitan_los_de_pantalla(self):
        for f in ("quitar", "quitarApp", "limpiar"):
            self.assertIn("retirar(", re.search(rf"function {f}\(.*", QML).group(0), f)


if __name__ == "__main__": unittest.main()
